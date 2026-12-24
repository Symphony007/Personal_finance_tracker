import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:koshya/domain/app_lock/app_lock_models.dart';

const int _kPinSaltLength = 16;
const int _kPinHashLength = 32;

/// Hashes a 6-digit [pin] using salted **Argon2id** off the UI thread.
///
/// The raw PIN is never returned, persisted, or logged.
Future<AppLockConfig> hashAppLockPin({
  required String pin,
  required bool biometricEnabled,
  int memoryKib = kPinArgon2MemoryKib,
  int iterations = kPinArgon2Iterations,
  int parallelism = kPinArgon2Parallelism,
  bool runInIsolate = true,
}) async {
  final rng = Random.secure();
  final salt = Uint8List.fromList(
    List<int>.generate(_kPinSaltLength, (_) => rng.nextInt(256)),
  );
  final req = _PinHashRequest(
    pin: pin,
    salt: salt,
    memoryKib: memoryKib,
    iterations: iterations,
    parallelism: parallelism,
  );
  final digest = runInIsolate
      ? await Isolate.run(() => _derivePinHash(req))
      : await _derivePinHash(req);
  return AppLockConfig(
    enabled: true,
    biometricEnabled: biometricEnabled,
    saltBase64: base64Encode(salt),
    hashBase64: base64Encode(digest),
    memoryKib: memoryKib,
    iterations: iterations,
    parallelism: parallelism,
  );
}

/// Verifies [pin] against [config]'s stored salted Argon2id hash using a
/// constant-time byte comparison off the UI thread.
Future<bool> verifyAppLockPin({
  required String pin,
  required AppLockConfig config,
  bool runInIsolate = true,
}) async {
  if (!config.enabled || !config.hasPinHash) return false;
  final Uint8List salt;
  final Uint8List expected;
  try {
    salt = base64Decode(config.saltBase64!);
    expected = base64Decode(config.hashBase64!);
  } catch (_) {
    return false;
  }
  final req = _PinHashRequest(
    pin: pin,
    salt: salt,
    memoryKib: config.memoryKib,
    iterations: config.iterations,
    parallelism: config.parallelism,
  );
  final actual = runInIsolate
      ? await Isolate.run(() => _derivePinHash(req))
      : await _derivePinHash(req);
  return _constantTimeEquals(actual, expected);
}

class _PinHashRequest {
  const _PinHashRequest({
    required this.pin,
    required this.salt,
    required this.memoryKib,
    required this.iterations,
    required this.parallelism,
  });

  final String pin;
  final Uint8List salt;
  final int memoryKib;
  final int iterations;
  final int parallelism;
}

Future<Uint8List> _derivePinHash(_PinHashRequest req) async {
  final kdf = Argon2id(
    parallelism: req.parallelism,
    memory: req.memoryKib,
    iterations: req.iterations,
    hashLength: _kPinHashLength,
  );
  final key = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(req.pin)),
    nonce: req.salt,
  );
  try {
    return Uint8List.fromList(await key.extractBytes());
  } finally {
    key.destroy();
  }
}

bool _constantTimeEquals(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
