/// Fixed PIN length required by Koshya's app lock.
const int kAppLockPinLength = 6;

/// Background duration in seconds before Koshya automatically re-locks.
const int kBackgroundLockThresholdSeconds = 30;

/// Grace period in seconds after returning from an owned overlay (file picker
/// or biometric prompt) so delayed `resumed` events never lock the app.
const int kAppLockOverlayGraceSeconds = 2;

/// Default Argon2id parameters for local PIN hashing (matches backup KDF floor).
const int kPinArgon2MemoryKib = 19456;
const int kPinArgon2Iterations = 2;
const int kPinArgon2Parallelism = 1;

/// Persisted app lock configuration stored exclusively in secure storage
/// (`flutter_secure_storage`) — never written to SQLite or `.koshya` backups.
class AppLockConfig {
  const AppLockConfig({
    this.enabled = false,
    this.biometricEnabled = false,
    this.saltBase64,
    this.hashBase64,
    this.memoryKib = kPinArgon2MemoryKib,
    this.iterations = kPinArgon2Iterations,
    this.parallelism = kPinArgon2Parallelism,
  });

  static const AppLockConfig disabled = AppLockConfig();

  final bool enabled;
  final bool biometricEnabled;
  final String? saltBase64;
  final String? hashBase64;
  final int memoryKib;
  final int iterations;
  final int parallelism;

  bool get hasPinHash =>
      saltBase64 != null &&
      saltBase64!.isNotEmpty &&
      hashBase64 != null &&
      hashBase64!.isNotEmpty;

  AppLockConfig copyWith({
    bool? enabled,
    bool? biometricEnabled,
    String? Function()? saltBase64,
    String? Function()? hashBase64,
    int? memoryKib,
    int? iterations,
    int? parallelism,
  }) {
    return AppLockConfig(
      enabled: enabled ?? this.enabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      saltBase64: saltBase64 != null ? saltBase64() : this.saltBase64,
      hashBase64: hashBase64 != null ? hashBase64() : this.hashBase64,
      memoryKib: memoryKib ?? this.memoryKib,
      iterations: iterations ?? this.iterations,
      parallelism: parallelism ?? this.parallelism,
    );
  }
}

/// Persisted wrong-PIN delay state stored in secure storage so cooldowns
/// survive restarting the app. Never triggers auto-erase.
class AppLockAttemptState {
  const AppLockAttemptState({this.failedAttempts = 0, this.lockedUntilUtc});

  static const AppLockAttemptState clean = AppLockAttemptState();

  final int failedAttempts;
  final DateTime? lockedUntilUtc;
}

/// Startup snapshot loaded before `runApp()` so locked launches never flash
/// financial screens.
class AppLockStartupSnapshot {
  const AppLockStartupSnapshot({
    this.config = AppLockConfig.disabled,
    this.attempts = AppLockAttemptState.clean,
    this.biometricAvailable = false,
  });

  final AppLockConfig config;
  final AppLockAttemptState attempts;
  final bool biometricAvailable;
}
