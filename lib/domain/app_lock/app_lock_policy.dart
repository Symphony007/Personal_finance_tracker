import 'package:koshya/domain/app_lock/app_lock_models.dart';

/// Maximum cooldown delay in seconds after repeated wrong PIN attempts
/// (30 minutes). Koshya never auto-erases user data after wrong PINs.
const int kMaxPinCooldownSeconds = 1800;

/// Number of wrong attempts allowed before the first cooldown starts.
const int kFreePinAttemptsBeforeCooldown = 3;

/// Returns `true` when [pin] consists strictly of 6 ASCII digits.
bool isValidSixDigitPin(String pin) {
  if (pin.length != kAppLockPinLength) return false;
  for (var i = 0; i < pin.length; i++) {
    final code = pin.codeUnitAt(i);
    if (code < 0x30 || code > 0x39) return false;
  }
  return true;
}

/// Returns the cooldown delay in seconds after [failedAttempts] consecutive
/// incorrect PIN entries:
/// - 1–3 wrong attempts: `0 s`
/// - 4th wrong attempt: `30 s`
/// - 5th wrong attempt: `1 min` (`60 s`)
/// - 6th wrong attempt: `5 min` (`300 s`)
/// - 7th wrong attempt: `15 min` (`900 s`)
/// - 8th+ wrong attempts: `30 min` (`1800 s`, capped; never auto-erases data)
int computeCooldownSecondsForFailures(int failedAttempts) {
  if (failedAttempts <= kFreePinAttemptsBeforeCooldown) {
    return 0;
  }
  return switch (failedAttempts) {
    4 => 30,
    5 => 60,
    6 => 300,
    7 => 900,
    _ => kMaxPinCooldownSeconds,
  };
}

/// Computes the next persisted attempt state after a failed PIN entry.
AppLockAttemptState recordFailedPinAttempt(
  AppLockAttemptState current,
  DateTime nowUtc,
) {
  final nextCount = current.failedAttempts + 1;
  final delaySeconds = computeCooldownSecondsForFailures(nextCount);
  final lockedUntil = delaySeconds > 0
      ? DateTime.fromMillisecondsSinceEpoch(
          nowUtc.toUtc().millisecondsSinceEpoch + delaySeconds * 1000,
          isUtc: true,
        )
      : null;
  return AppLockAttemptState(
    failedAttempts: nextCount,
    lockedUntilUtc: lockedUntil,
  );
}

/// Computes whole seconds remaining until [attempts.lockedUntilUtc] relative to
/// [nowUtc], clamped within `[0, kMaxPinCooldownSeconds]`.
int remainingCooldownSeconds(AppLockAttemptState attempts, DateTime nowUtc) {
  final until = attempts.lockedUntilUtc;
  if (until == null) return 0;
  final diffMs = until.toUtc().difference(nowUtc.toUtc()).inMilliseconds;
  if (diffMs <= 0) return 0;
  final seconds = (diffMs + 999) ~/ 1000;
  return seconds > kMaxPinCooldownSeconds ? kMaxPinCooldownSeconds : seconds;
}

/// Formats remaining cooldown seconds for display (e.g. `0:28`, `4:59`).
String formatCooldownRemaining(int seconds) {
  final clamped = seconds < 0 ? 0 : seconds;
  final mins = clamped ~/ 60;
  final secs = clamped % 60;
  return '$mins:${secs.toString().padLeft(2, '0')}';
}

/// Returns whether Koshya should re-lock after returning from the background.
bool shouldLockAfterBackground({
  required bool lockEnabled,
  required DateTime? backgroundedAtUtc,
  required DateTime resumedAtUtc,
  int thresholdSeconds = kBackgroundLockThresholdSeconds,
}) {
  if (!lockEnabled || backgroundedAtUtc == null) return false;
  final elapsedMs = resumedAtUtc
      .toUtc()
      .difference(backgroundedAtUtc.toUtc())
      .inMilliseconds;
  // Treat negative elapsed time (clock moved backwards) as expired so the
  // lock gate fails closed.
  if (elapsedMs < 0) return true;
  return elapsedMs >= thresholdSeconds * 1000;
}
