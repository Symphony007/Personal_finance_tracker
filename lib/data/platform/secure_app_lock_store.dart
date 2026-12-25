import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/domain/app_lock/app_lock_models.dart';

/// Thrown when stored app lock configuration or cooldown state cannot be read
/// or parsed safely. Callers must fail closed without deleting or overwriting
/// secure storage keys.
class AppLockStorageException implements Exception {
  const AppLockStorageException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => 'AppLockStorageException($message)';
}

/// Android Keystore-backed [AppLockStore] using `flutter_secure_storage`.
///
/// Uses keys strictly separate from the database master key
/// (`koshya_db_master_key_v1`) and never writes raw PIN digits anywhere.
/// Keeps the default storage namespace so existing installs remain readable,
/// while disabling `resetOnError` so transient errors never wipe keys.
class SecureAppLockStore implements AppLockStore {
  SecureAppLockStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
          );

  static const String configStorageKey = 'koshya_app_lock_config_v1';
  static const String attemptsStorageKey = 'koshya_app_lock_attempts_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<AppLockConfig> loadConfig() async {
    final String? raw;
    try {
      raw = await _storage.read(key: configStorageKey);
    } catch (error) {
      throw AppLockStorageException(
        'Could not read app lock settings safely.',
        cause: error,
      );
    }
    if (raw == null || raw.isEmpty) return AppLockConfig.disabled;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (error) {
      throw AppLockStorageException(
        'Stored app lock settings could not be parsed.',
        cause: error,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const AppLockStorageException(
        'Stored app lock settings have an invalid format.',
      );
    }

    final enabled = decoded['enabled'];
    if (enabled is! bool) {
      throw const AppLockStorageException(
        'Stored app lock settings are missing the enabled flag.',
      );
    }
    if (!enabled) return AppLockConfig.disabled;

    final bio = decoded['biometric_enabled'];
    final salt = decoded['salt_b64'];
    final hash = decoded['hash_b64'];
    final mem = decoded['kdf_memory_kib'];
    final iters = decoded['kdf_iterations'];
    final par = decoded['kdf_parallelism'];
    if (salt is! String ||
        salt.isEmpty ||
        hash is! String ||
        hash.isEmpty ||
        mem is! int ||
        mem <= 0 ||
        iters is! int ||
        iters <= 0 ||
        par is! int ||
        par <= 0 ||
        (bio != null && bio is! bool)) {
      throw const AppLockStorageException(
        'Stored app lock settings are incomplete or corrupted.',
      );
    }
    return AppLockConfig(
      enabled: true,
      biometricEnabled: bio == true,
      saltBase64: salt,
      hashBase64: hash,
      memoryKib: mem,
      iterations: iters,
      parallelism: par,
    );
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
    final String? raw;
    try {
      raw = await _storage.read(key: attemptsStorageKey);
    } catch (error) {
      throw AppLockStorageException(
        'Could not read app lock cooldown state safely.',
        cause: error,
      );
    }
    if (raw == null || raw.isEmpty) return AppLockAttemptState.clean;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (error) {
      throw AppLockStorageException(
        'Stored app lock cooldown state could not be parsed.',
        cause: error,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const AppLockStorageException(
        'Stored app lock cooldown state has an invalid format.',
      );
    }

    final count = decoded['failed_attempts'];
    final lockedMs = decoded['locked_until_utc_ms'];
    if ((count != null && (count is! int || count < 0)) ||
        (lockedMs != null && lockedMs is! int)) {
      throw const AppLockStorageException(
        'Stored app lock cooldown state is corrupted.',
      );
    }
    return AppLockAttemptState(
      failedAttempts: count is int ? count : 0,
      lockedUntilUtc: lockedMs is int
          ? DateTime.fromMillisecondsSinceEpoch(lockedMs, isUtc: true)
          : null,
    );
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
