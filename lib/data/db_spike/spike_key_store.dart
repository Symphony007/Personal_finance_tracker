import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction over secure key persistence so tests can simulate missing or
/// unreadable keystores without hitting platform channels.
abstract interface class SpikeKeyStore {
  Future<String?> readKey();

  Future<void> writeKey(String hexKey);
}

/// Android Keystore-backed key storage via [FlutterSecureStorage].
///
/// The key material is never logged, printed, or written to plain files.
class SecureSpikeKeyStore implements SpikeKeyStore {
  SecureSpikeKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: AndroidOptions());

  static const String _storageKey = 'koshya_spike_db_key_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readKey() => _storage.read(key: _storageKey);

  @override
  Future<void> writeKey(String hexKey) =>
      _storage.write(key: _storageKey, value: hexKey);
}

/// Generates a cryptographically random 256-bit (32-byte) key encoded as
/// 64 lowercase hexadecimal characters using [Random.secure].
String generateRandomHexKey256({Random? random}) {
  final rng = random ?? Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 32; i++) {
    final byte = rng.nextInt(256);
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

final RegExp _hex256Pattern = RegExp(r'^[0-9a-fA-F]{64}$');

/// Returns true if [value] is exactly 64 hex characters (32 raw key bytes).
bool isValidHex256Key(String value) => _hex256Pattern.hasMatch(value);
