import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_app_lock.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/storage_error.dart';

final Stopwatch _processMonotonicWatch = Stopwatch()..start();

int _defaultMonotonicMs() => _processMonotonicWatch.elapsedMilliseconds;

/// Monotonic millisecond clock used for background lock timing, overlay grace,
/// and in-session PIN cooldown so wall-clock changes cannot bypass them.
final monotonicClockProvider = Provider<int Function()>(
  (ref) => _defaultMonotonicMs,
);

/// Persistence boundary for app lock settings & persistent delay state.
final appLockStoreProvider = Provider<AppLockStore>(
  (ref) => InMemoryAppLockStore(),
);

/// Platform biometric prompt client (`local_auth` in `lib/main.dart`).
final biometricAuthClientProvider = Provider<BiometricAuthClient>(
  (ref) => FakeBiometricAuthClient(),
);

/// Platform `FLAG_SECURE` screen privacy client (Android `MainActivity`).
final screenPrivacyClientProvider = Provider<ScreenPrivacyClient>(
  (ref) => const NoopScreenPrivacyClient(),
);

/// Startup snapshot loaded before `runApp()` so locked cold starts never flash
/// financial screens.
final initialAppLockSnapshotProvider = Provider<AppLockStartupSnapshot>(
  (ref) => const AppLockStartupSnapshot(),
);

/// When `true` (e.g. immediately after an atomic backup restore swap while
/// already unlocked), the controller keeps the lock enabled without abruptly
/// slamming the lock screen shut mid-toast.
final initialAppLockUnlockedAfterSwapProvider = Provider<bool>((ref) => false);

/// Pre-loaded device-local `"Hide in recent apps"` flag.
final initialHideInRecentsProvider = Provider<bool>((ref) => false);

/// Device-local `"Hide in recent apps"` toggle persisted in `koshya_prefs.json`
/// (excluded from `.koshya` backups).
class HideInRecentsController extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialHideInRecentsProvider);

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    await ref.read(screenPrivacyClientProvider).setHideInRecents(enabled);
    await ref.read(appPrefsRepositoryProvider).saveHideInRecents(enabled);
  }
}

final hideInRecentsProvider = NotifierProvider<HideInRecentsController, bool>(
  HideInRecentsController.new,
);

/// Immutable view state for Koshya's app lock.
class AppLockState {
  const AppLockState({
    required this.config,
    required this.attempts,
    required this.isLocked,
    required this.biometricAvailable,
    this.isVerifying = false,
  });

  final AppLockConfig config;
  final AppLockAttemptState attempts;
  final bool isLocked;
  final bool biometricAvailable;
  final bool isVerifying;

  bool get isEnabled => config.enabled && config.hasPinHash;
  bool get isBiometricEnabled => isEnabled && config.biometricEnabled;

  AppLockState copyWith({
    AppLockConfig? config,
    AppLockAttemptState? attempts,
    bool? isLocked,
    bool? biometricAvailable,
    bool? isVerifying,
  }) {
    return AppLockState(
      config: config ?? this.config,
      attempts: attempts ?? this.attempts,
      isLocked: isLocked ?? this.isLocked,
      biometricAvailable: biometricAvailable ?? this.biometricAvailable,
      isVerifying: isVerifying ?? this.isVerifying,
    );
  }
}

/// Outcome returned by PIN verification / unlock attempts.
sealed class PinCheckResult {
  const PinCheckResult();
}

final class PinCheckSuccess extends PinCheckResult {
  const PinCheckSuccess();
}

final class PinCheckFailure extends PinCheckResult {
  const PinCheckFailure({
    required this.message,
    required this.cooldownSeconds,
    required this.failedAttempts,
  });

  final String message;
  final int cooldownSeconds;
  final int failedAttempts;
}

/// App lock controller managing cold-start lock, 30-second background lock,
/// external overlay suppression (file picker / biometric dialog), salted
/// Argon2id PIN hashing, and persistent increasing wrong-PIN cooldowns.
/// Maximum time `runWithLockSuspended` may suppress auto-lock (protects against
/// abandoned SAF file picker or hung biometric prompts).
const Duration kMaxLockSuspensionDuration = Duration(minutes: 5);

/// Maximum suspension time allowed specifically for biometric prompts.
const Duration kMaxBiometricSuspensionDuration = Duration(seconds: 60);

class AppLockController extends Notifier<AppLockState> {
  int? _backgroundedAtMs;
  int _suspendedDepth = 0;
  int? _suspendedStartedAtMs;
  int _suspendedMaxMs = kMaxLockSuspensionDuration.inMilliseconds;
  int? _lastSuspendedExitMs;
  int? _cooldownAnchorMs;
  int _cooldownRemainingAtAnchorSec = 0;
  bool _runCryptoInIsolate = true;

  /// Configurable for deterministic unit tests (runs Argon2id inline with
  /// small parameters in tests; defaults to isolate + full parameters).
  int _kdfMemoryKib = kPinArgon2MemoryKib;
  int _kdfIterations = kPinArgon2Iterations;
  int _kdfParallelism = kPinArgon2Parallelism;

  @override
  AppLockState build() {
    final snapshot = ref.watch(initialAppLockSnapshotProvider);
    final unlockedAfterSwap = ref.watch(
      initialAppLockUnlockedAfterSwapProvider,
    );
    final enabled = snapshot.config.enabled && snapshot.config.hasPinHash;
    final initialWait = remainingCooldownSeconds(
      snapshot.attempts,
      ref.read(clockProvider).nowUtc(),
    );
    if (initialWait > 0) {
      _cooldownAnchorMs = ref.read(monotonicClockProvider)();
      _cooldownRemainingAtAnchorSec = initialWait;
    } else {
      _cooldownAnchorMs = null;
      _cooldownRemainingAtAnchorSec = 0;
    }
    return AppLockState(
      config: snapshot.config,
      attempts: snapshot.attempts,
      isLocked: enabled && !unlockedAfterSwap,
      biometricAvailable: snapshot.biometricAvailable,
    );
  }

  /// Overrides KDF cost / isolate usage in fast unit tests.
  void configureCryptoForTesting({
    bool runInIsolate = false,
    int memoryKib = 128,
    int iterations = 1,
    int parallelism = 1,
  }) {
    _runCryptoInIsolate = runInIsolate;
    _kdfMemoryKib = memoryKib;
    _kdfIterations = iterations;
    _kdfParallelism = parallelism;
  }

  /// Runs [action] (such as Android SAF file picker or biometric prompt)
  /// without counting time away as backgrounding Koshya.
  Future<T> runWithLockSuspended<T>(
    Future<T> Function() action, {
    Duration maxDuration = kMaxLockSuspensionDuration,
  }) async {
    final nowMs = ref.read(monotonicClockProvider)();
    if (_suspendedDepth == 0) {
      _suspendedStartedAtMs = nowMs;
      _suspendedMaxMs = maxDuration.inMilliseconds;
    } else if (maxDuration.inMilliseconds < _suspendedMaxMs) {
      _suspendedMaxMs = maxDuration.inMilliseconds;
    }
    _suspendedDepth++;
    _backgroundedAtMs = null;
    try {
      return await action();
    } finally {
      _suspendedDepth = (_suspendedDepth - 1).clamp(0, 100);
      final exitMs = ref.read(monotonicClockProvider)();
      final started = _suspendedStartedAtMs;
      if (_suspendedDepth == 0) {
        _suspendedStartedAtMs = null;
        if (state.isEnabled &&
            started != null &&
            (exitMs - started < 0 || exitMs - started >= _suspendedMaxMs)) {
          _lastSuspendedExitMs = null;
          state = state.copyWith(isLocked: true);
        } else {
          _lastSuspendedExitMs = exitMs;
        }
      }
      _backgroundedAtMs = null;
    }
  }

  /// Called when the app moves to `paused` or `hidden`.
  void onAppBackgrounded() {
    if (!state.isEnabled) return;
    if (_suspendedDepth > 0) {
      final started = _suspendedStartedAtMs;
      final nowMs = ref.read(monotonicClockProvider)();
      if (started == null || nowMs - started < _suspendedMaxMs) return;
    }
    _backgroundedAtMs ??= ref.read(monotonicClockProvider)();
  }

  /// Called when the app returns to `resumed`. Locks only after `>= 30 s` in
  /// the background (measured monotonically) and never right after returning
  /// from the app's own file picker or biometric dialog, unless the suspension
  /// itself exceeded its maximum timeout.
  void onAppResumed() {
    final nowMs = ref.read(monotonicClockProvider)();
    if (_suspendedDepth > 0) {
      final started = _suspendedStartedAtMs;
      if (state.isEnabled &&
          started != null &&
          (nowMs - started < 0 || nowMs - started >= _suspendedMaxMs)) {
        _backgroundedAtMs = null;
        state = state.copyWith(isLocked: true);
      } else {
        _backgroundedAtMs = null;
      }
      return;
    }
    final lastExit = _lastSuspendedExitMs;
    if (lastExit != null) {
      final sinceExit = nowMs - lastExit;
      if (sinceExit >= 0 && sinceExit < kAppLockOverlayGraceSeconds * 1000) {
        _backgroundedAtMs = null;
        return;
      }
    }
    final bgAt = _backgroundedAtMs;
    _backgroundedAtMs = null;
    if (state.isEnabled && bgAt != null) {
      final elapsedMs = nowMs - bgAt;
      if (elapsedMs < 0 ||
          elapsedMs >= kBackgroundLockThresholdSeconds * 1000) {
        state = state.copyWith(isLocked: true);
      }
    }
  }

  /// Refreshes whether biometrics are currently available on the device.
  Future<void> refreshBiometricAvailability() async {
    final available = await ref
        .read(biometricAuthClientProvider)
        .canUseBiometrics();
    if (state.biometricAvailable != available) {
      state = state.copyWith(biometricAvailable: available);
    }
  }

  /// Enables app lock with a new 6-digit PIN (never stored in plaintext).
  Future<void> enableLock({
    required String pin,
    required bool biometricEnabled,
  }) async {
    if (!isValidSixDigitPin(pin)) {
      throw ArgumentError('PIN must be exactly 6 digits.');
    }
    final config = await hashAppLockPin(
      pin: pin,
      biometricEnabled: biometricEnabled,
      memoryKib: _kdfMemoryKib,
      iterations: _kdfIterations,
      parallelism: _kdfParallelism,
      runInIsolate: _runCryptoInIsolate,
    );
    await ref.read(appLockStoreProvider).saveConfig(config);
    await ref
        .read(appLockStoreProvider)
        .saveAttempts(AppLockAttemptState.clean);
    _clearCooldownAnchor();
    state = state.copyWith(
      config: config,
      attempts: AppLockAttemptState.clean,
      isLocked: false,
    );
  }

  /// Returns whole seconds left in any active wrong-PIN cooldown, using the
  /// monotonic anchor when available so in-session wall-clock jumps cannot
  /// bypass the delay.
  int currentCooldownSeconds() {
    final wallSecs = remainingCooldownSeconds(
      state.attempts,
      ref.read(clockProvider).nowUtc(),
    );
    final anchorMs = _cooldownAnchorMs;
    if (anchorMs == null || _cooldownRemainingAtAnchorSec <= 0) {
      return wallSecs;
    }
    final elapsedMs = ref.read(monotonicClockProvider)() - anchorMs;
    if (elapsedMs < 0) return _cooldownRemainingAtAnchorSec;
    final elapsedSec = elapsedMs ~/ 1000;
    final monoSecs = (_cooldownRemainingAtAnchorSec - elapsedSec).clamp(
      0,
      kMaxPinCooldownSeconds,
    );
    return monoSecs > wallSecs ? monoSecs : wallSecs;
  }

  void _clearCooldownAnchor() {
    _cooldownAnchorMs = null;
    _cooldownRemainingAtAnchorSec = 0;
  }

  void _setCooldownAnchor(int seconds) {
    if (seconds <= 0) {
      _clearCooldownAnchor();
      return;
    }
    _cooldownAnchorMs = ref.read(monotonicClockProvider)();
    _cooldownRemainingAtAnchorSec = seconds;
  }

  /// Verifies [pin] against the stored salted Argon2id hash, enforcing and
  /// persisting increasing cooldowns across restarts on wrong entries.
  /// If [unlockOnSuccess] is `true`, also unlocks the app gate.
  Future<PinCheckResult> verifyPin(
    String pin, {
    bool unlockOnSuccess = false,
  }) async {
    if (state.isVerifying) {
      return PinCheckFailure(
        message: 'Checking PIN...',
        cooldownSeconds: 0,
        failedAttempts: state.attempts.failedAttempts,
      );
    }
    final waitSecs = currentCooldownSeconds();
    if (waitSecs > 0) {
      return PinCheckFailure(
        message:
            'Too many wrong attempts. Try again in ${formatCooldownRemaining(waitSecs)}.',
        cooldownSeconds: waitSecs,
        failedAttempts: state.attempts.failedAttempts,
      );
    }
    if (!isValidSixDigitPin(pin)) {
      return PinCheckFailure(
        message: 'Enter all 6 digits.',
        cooldownSeconds: 0,
        failedAttempts: state.attempts.failedAttempts,
      );
    }

    state = state.copyWith(isVerifying: true);
    final bool ok;
    try {
      ok = await verifyAppLockPin(
        pin: pin,
        config: state.config,
        runInIsolate: _runCryptoInIsolate,
      );
    } catch (error) {
      state = state.copyWith(isVerifying: false);
      return PinCheckFailure(
        message: describeStorageWriteError(
          error,
          fallback: 'Could not verify PIN right now. Please try again.',
        ),
        cooldownSeconds: 0,
        failedAttempts: state.attempts.failedAttempts,
      );
    }
    if (ok) {
      try {
        await ref
            .read(appLockStoreProvider)
            .saveAttempts(AppLockAttemptState.clean);
      } catch (error) {
        // Fail closed: do not unlock without clearing cooldown state safely.
        state = state.copyWith(isVerifying: false);
        return PinCheckFailure(
          message: describeStorageWriteError(
            error,
            fallback: 'Could not update app lock state. Please try again.',
          ),
          cooldownSeconds: 0,
          failedAttempts: state.attempts.failedAttempts,
        );
      }
      _clearCooldownAnchor();
      state = state.copyWith(
        attempts: AppLockAttemptState.clean,
        isLocked: unlockOnSuccess ? false : state.isLocked,
        isVerifying: false,
      );
      return const PinCheckSuccess();
    }

    final nextAttempts = recordFailedPinAttempt(
      state.attempts,
      ref.read(clockProvider).nowUtc(),
    );
    try {
      await ref.read(appLockStoreProvider).saveAttempts(nextAttempts);
    } catch (error) {
      state = state.copyWith(isVerifying: false);
      return PinCheckFailure(
        message: describeStorageWriteError(
          error,
          fallback: 'Could not save app lock state. Please try again.',
        ),
        cooldownSeconds: 0,
        failedAttempts: state.attempts.failedAttempts,
      );
    }
    final cooldown = remainingCooldownSeconds(
      nextAttempts,
      ref.read(clockProvider).nowUtc(),
    );
    _setCooldownAnchor(cooldown);
    state = state.copyWith(attempts: nextAttempts, isVerifying: false);

    final String message;
    if (cooldown > 0) {
      message =
          'Incorrect PIN. Try again in ${formatCooldownRemaining(cooldown)}.';
    } else {
      final left = kFreePinAttemptsBeforeCooldown - nextAttempts.failedAttempts;
      message = left == 0
          ? 'Incorrect PIN. Next wrong attempt starts a short delay.'
          : 'Incorrect PIN. $left ${left == 1 ? 'try' : 'tries'} before a delay.';
    }
    return PinCheckFailure(
      message: message,
      cooldownSeconds: cooldown,
      failedAttempts: nextAttempts.failedAttempts,
    );
  }

  /// Triggers biometric unlock while suspending the 30-second background timer.
  Future<BiometricAuthOutcome> unlockWithBiometrics() async {
    if (!state.isBiometricEnabled) {
      return BiometricAuthOutcome.unavailable;
    }
    final outcome = await runWithLockSuspended(
      () => ref
          .read(biometricAuthClientProvider)
          .authenticate(reason: 'Unlock Koshya'),
      maxDuration: kMaxBiometricSuspensionDuration,
    );
    if (outcome == BiometricAuthOutcome.success) {
      try {
        await ref
            .read(appLockStoreProvider)
            .saveAttempts(AppLockAttemptState.clean);
      } catch (_) {
        return BiometricAuthOutcome.failed;
      }
      _clearCooldownAnchor();
      state = state.copyWith(
        attempts: AppLockAttemptState.clean,
        isLocked: false,
      );
    }
    return outcome;
  }

  /// Changes the stored PIN after verifying [currentPin].
  Future<PinCheckResult> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final verified = await verifyPin(currentPin);
    if (verified is PinCheckFailure) return verified;
    await enableLock(
      pin: newPin,
      biometricEnabled: state.config.biometricEnabled,
    );
    return const PinCheckSuccess();
  }

  /// Toggles biometric unlock (prompts biometric check before enabling).
  Future<BiometricAuthOutcome> setBiometricEnabled(bool enabled) async {
    if (!state.isEnabled) return BiometricAuthOutcome.unavailable;
    if (enabled) {
      final canUse = await ref
          .read(biometricAuthClientProvider)
          .canUseBiometrics();
      if (!canUse) {
        state = state.copyWith(biometricAvailable: false);
        return BiometricAuthOutcome.unavailable;
      }
      final outcome = await runWithLockSuspended(
        () => ref
            .read(biometricAuthClientProvider)
            .authenticate(reason: 'Confirm biometric unlock for Koshya'),
        maxDuration: kMaxBiometricSuspensionDuration,
      );
      if (outcome != BiometricAuthOutcome.success) return outcome;
      state = state.copyWith(biometricAvailable: true);
    }
    final nextConfig = state.config.copyWith(biometricEnabled: enabled);
    await ref.read(appLockStoreProvider).saveConfig(nextConfig);
    state = state.copyWith(config: nextConfig);
    return BiometricAuthOutcome.success;
  }

  /// Disables app lock after verifying [currentPin] and clears the stored hash.
  Future<PinCheckResult> disableLock({required String currentPin}) async {
    final verified = await verifyPin(currentPin);
    if (verified is PinCheckFailure) return verified;
    await ref.read(appLockStoreProvider).clearConfig();
    _backgroundedAtMs = null;
    _clearCooldownAnchor();
    state = state.copyWith(
      config: AppLockConfig.disabled,
      attempts: AppLockAttemptState.clean,
      isLocked: false,
    );
    return const PinCheckSuccess();
  }
}

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);
