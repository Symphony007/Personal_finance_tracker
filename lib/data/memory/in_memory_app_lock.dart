import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock_models.dart';

/// In-memory [AppLockStore] used by `lib/main_preview.dart` and tests.
class InMemoryAppLockStore implements AppLockStore {
  InMemoryAppLockStore({
    AppLockConfig initialConfig = AppLockConfig.disabled,
    AppLockAttemptState initialAttempts = AppLockAttemptState.clean,
  }) : _config = initialConfig,
       _attempts = initialAttempts;

  AppLockConfig _config;
  AppLockAttemptState _attempts;

  @override
  Future<AppLockConfig> loadConfig() async => _config;

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    _config = config;
  }

  @override
  Future<void> clearConfig() async {
    _config = AppLockConfig.disabled;
    _attempts = AppLockAttemptState.clean;
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async => _attempts;

  @override
  Future<void> saveAttempts(AppLockAttemptState attempts) async {
    _attempts = attempts;
  }
}

/// No-op biometric client used in previews and unit tests.
class FakeBiometricAuthClient implements BiometricAuthClient {
  FakeBiometricAuthClient({
    this.supported = false,
    this.outcome = BiometricAuthOutcome.unavailable,
  });

  bool supported;
  BiometricAuthOutcome outcome;
  int authenticateCalls = 0;

  @override
  Future<bool> canUseBiometrics() async => supported;

  @override
  Future<BiometricAuthOutcome> authenticate({required String reason}) async {
    authenticateCalls++;
    return outcome;
  }
}

/// No-op screen privacy client used in previews and unit tests.
class NoopScreenPrivacyClient implements ScreenPrivacyClient {
  const NoopScreenPrivacyClient();

  @override
  Future<void> setHideInRecents(bool enabled) async {}
}
