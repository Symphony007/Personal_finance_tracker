import 'package:koshya/domain/app_lock/app_lock_models.dart';

/// Persistence boundary for app lock configuration and wrong-PIN delay state.
///
/// Production uses `flutter_secure_storage` (Android Keystore); previews and
/// tests use an in-memory store.
abstract interface class AppLockStore {
  Future<AppLockConfig> loadConfig();
  Future<void> saveConfig(AppLockConfig config);
  Future<void> clearConfig();
  Future<AppLockAttemptState> loadAttempts();
  Future<void> saveAttempts(AppLockAttemptState attempts);
}

/// Result returned by a biometric unlock prompt.
enum BiometricAuthOutcome { success, canceled, unavailable, failed }

/// Platform boundary for fingerprint / face unlock (`local_auth` on Android).
abstract interface class BiometricAuthClient {
  Future<bool> canUseBiometrics();
  Future<BiometricAuthOutcome> authenticate({required String reason});
}

/// Platform boundary for Android's `FLAG_SECURE` ("Hide in recent apps").
abstract interface class ScreenPrivacyClient {
  Future<void> setHideInRecents(bool enabled);
}
