import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock_models.dart';

/// Android Keystore-backed [AppLockStore] using `flutter_secure_storage`.
///
/// Uses keys strictly separate from the database master key
/// (`koshya_db_master_key_v1`) and never writes raw PIN digits anywhere.
class SecureAppLockStore implements AppLockStore {
  SecureAppLockStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String configStorageKey = 'koshya_app_lock_config_v1';
  static const String attemptsStorageKey = 'koshya_app_lock_attempts_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<AppLockConfig> loadConfig() async {
    try {
      final raw = await _storage.read(key: configStorageKey);
      if (raw == null || raw.isEmpty) return AppLockConfig.disabled;
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return AppLockConfig.disabled;
      final enabled = map['enabled'] == true;
      final bio = map['biometric_enabled'] == true;
      final salt = map['salt_b64'];
      final hash = map['hash_b64'];
      final mem = map['kdf_memory_kib'];
      final iters = map['kdf_iterations'];
      final par = map['kdf_parallelism'];
      if (!enabled ||
          salt is! String ||
          hash is! String ||
          mem is! int ||
          iters is! int ||
          par is! int) {
        return AppLockConfig.disabled;
      }
      return AppLockConfig(
        enabled: true,
        biometricEnabled: bio,
        saltBase64: salt,
        hashBase64: hash,
        memoryKib: mem,
        iterations: iters,
        parallelism: par,
      );
    } catch (_) {
      return AppLockConfig.disabled;
    }
  }

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    final json = jsonEncode(<String, Object?>{
      'version': 1,
      'enabled': config.enabled,
      'biometric_enabled': config.biometricEnabled,
      'salt_b64': config.saltBase64,
      'hash_b64': config.hashBase64,
      'kdf_memory_kib': config.memoryKib,
      'kdf_iterations': config.iterations,
      'kdf_parallelism': config.parallelism,
    });
    await _storage.write(key: configStorageKey, value: json);
  }

  @override
  Future<void> clearConfig() async {
    await _storage.delete(key: configStorageKey);
    await _storage.delete(key: attemptsStorageKey);
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async {
    try {
      final raw = await _storage.read(key: attemptsStorageKey);
      if (raw == null || raw.isEmpty) return AppLockAttemptState.clean;
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return AppLockAttemptState.clean;
      final count = map['failed_attempts'];
      final lockedMs = map['locked_until_utc_ms'];
      return AppLockAttemptState(
        failedAttempts: count is int && count > 0 ? count : 0,
        lockedUntilUtc: lockedMs is int
            ? DateTime.fromMillisecondsSinceEpoch(lockedMs, isUtc: true)
            : null,
      );
    } catch (_) {
      return AppLockAttemptState.clean;
    }
  }

  @override
  Future<void> saveAttempts(AppLockAttemptState attempts) async {
    final json = jsonEncode(<String, Object?>{
      'failed_attempts': attempts.failedAttempts,
      'locked_until_utc_ms': attempts.lockedUntilUtc
          ?.toUtc()
          .millisecondsSinceEpoch,
    });
    await _storage.write(key: attemptsStorageKey, value: json);
  }
}
