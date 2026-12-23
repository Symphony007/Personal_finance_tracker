import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:koshya/domain/backup/backup_models.dart';

/// 8-byte ASCII magic identifying Koshya encrypted backup format v1.
const List<int> kBackupMagicBytes = <int>[
  0x4B, 0x53, 0x48, 0x59, 0x42, 0x4B, 0x30, 0x31, // "KSHYBK01"
];

const int _kMagicLen = 8;
const int _kHeaderLenFieldBytes = 4;
const int _kMaxHeaderBytes = 4096;
const int _kSaltLength = 16;
const int _kNonceLength = 12;
const int _kMacLength = 16;
const int _kMaxKdfMemoryKib = 262144; // 256 MiB safety cap against DoS headers
const int _kMaxKdfIterations = 20;
const int _kMaxKdfParallelism = 8;

/// Encrypts [plaintextBytes] into Koshya's authenticated binary envelope:
/// `magic(8) || headerLenBE(4) || headerJson || ciphertext || gcmTag(16)`.
///
/// The entire prefix (`magic || headerLenBE || headerJson`) is bound as
/// AES-256-GCM AAD so any header tampering fails decryption authentication.
Future<BackupOperationResult<Uint8List>> encryptBackupBytes({
  required Uint8List plaintextBytes,
  required String passphrase,
  int memoryKib = kDefaultArgon2MemoryKib,
  int iterations = kDefaultArgon2Iterations,
  int parallelism = kDefaultArgon2Parallelism,
  bool runInIsolate = true,
}) async {
  if (passphrase.length < kMinBackupPassphraseLength) {
    return const BackupOperationFailure(
      BackupErrorKind.passphraseTooShort,
      'Passphrase must be at least 8 characters.',
    );
  }

  final sw = Stopwatch()..start();
  final random = Random.secure();
  final salt = Uint8List.fromList(
    List<int>.generate(_kSaltLength, (_) => random.nextInt(256)),
  );
  final nonce = Uint8List.fromList(
    List<int>.generate(_kNonceLength, (_) => random.nextInt(256)),
  );

  final request = _EncryptRequest(
    plaintext: plaintextBytes,
    passphrase: passphrase,
    memoryKib: memoryKib,
    iterations: iterations,
    parallelism: parallelism,
    salt: salt,
    nonce: nonce,
  );
  final bytes = runInIsolate
      ? await Isolate.run(() => _encryptSyncEntry(request))
      : await _encryptSyncEntry(request);
  sw.stop();
  return BackupOperationSuccess(bytes, elapsedMs: sw.elapsedMilliseconds);
}

/// Parses the envelope header without decrypting (so unsupported versions or
/// corrupted magic bytes fail fast before running Argon2id).
BackupOperationResult<({BackupHeader header, Uint8List aad, Uint8List body})>
parseBackupEnvelope(Uint8List fileBytes) {
  if (fileBytes.length < _kMagicLen + _kHeaderLenFieldBytes + _kMacLength) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidEnvelope,
      'This file is not a valid Koshya backup.',
    );
  }
  for (var i = 0; i < _kMagicLen; i++) {
    if (fileBytes[i] != kBackupMagicBytes[i]) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidEnvelope,
        'This file is not a valid Koshya backup.',
      );
    }
  }

  final view = ByteData.sublistView(
    fileBytes,
    _kMagicLen,
    _kMagicLen + _kHeaderLenFieldBytes,
  );
  final headerLen = view.getUint32(0, Endian.big);
  final headerEnd = _kMagicLen + _kHeaderLenFieldBytes + headerLen;
  if (headerLen <= 0 ||
      headerLen > _kMaxHeaderBytes ||
      fileBytes.length < headerEnd + _kMacLength) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidEnvelope,
      'This backup header is damaged.',
    );
  }

  final Map<String, dynamic> decoded;
  try {
    final parsed = jsonDecode(
      utf8.decode(
        fileBytes.sublist(_kMagicLen + _kHeaderLenFieldBytes, headerEnd),
      ),
    );
    if (parsed is! Map<String, dynamic>) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidEnvelope,
        'This backup header is damaged.',
      );
    }
    decoded = parsed;
  } catch (_) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidEnvelope,
      'This backup header is damaged.',
    );
  }

  final formatVersion = decoded['format_version'];
  if (formatVersion is! int) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidEnvelope,
      'This backup header is missing its format version.',
    );
  }
  if (formatVersion != kCurrentBackupFormatVersion) {
    return BackupOperationFailure(
      BackupErrorKind.unsupportedVersion,
      'This backup uses format version $formatVersion, which this app cannot open.',
    );
  }

  final kdf = decoded['kdf'];
  final mem = decoded['kdf_memory_kib'];
  final iters = decoded['kdf_iterations'];
  final par = decoded['kdf_parallelism'];
  final saltB64 = decoded['salt_b64'];
  final cipher = decoded['cipher'];
  final nonceB64 = decoded['nonce_b64'];

  if (kdf != 'argon2id' ||
      cipher != 'aes-256-gcm' ||
      mem is! int ||
      iters is! int ||
      par is! int ||
      saltB64 is! String ||
      nonceB64 is! String) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidKdfParams,
      'This backup uses unsupported encryption settings.',
    );
  }

  if (mem < 64 ||
      mem > _kMaxKdfMemoryKib ||
      iters < 1 ||
      iters > _kMaxKdfIterations ||
      par < 1 ||
      par > _kMaxKdfParallelism) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidKdfParams,
      'This backup has invalid encryption parameters.',
    );
  }

  try {
    final salt = base64Decode(saltB64);
    final nonce = base64Decode(nonceB64);
    if (salt.length != _kSaltLength || nonce.length != _kNonceLength) {
      return const BackupOperationFailure(
        BackupErrorKind.invalidEnvelope,
        'This backup header is damaged.',
      );
    }
  } catch (_) {
    return const BackupOperationFailure(
      BackupErrorKind.invalidEnvelope,
      'This backup header is damaged.',
    );
  }

  return BackupOperationSuccess((
    header: BackupHeader(
      formatVersion: formatVersion,
      kdf: kdf as String,
      kdfMemoryKib: mem,
      kdfIterations: iters,
      kdfParallelism: par,
      saltBase64: saltB64,
      cipher: cipher as String,
      nonceBase64: nonceB64,
    ),
    aad: Uint8List.sublistView(fileBytes, 0, headerEnd),
    body: Uint8List.sublistView(fileBytes, headerEnd),
  ));
}

/// Decrypts [fileBytes] off the UI thread, authenticating the header AAD and
/// ciphertext tag before returning plaintext bytes.
Future<BackupOperationResult<Uint8List>> decryptBackupBytes({
  required Uint8List fileBytes,
  required String passphrase,
  bool runInIsolate = true,
}) async {
  if (passphrase.isEmpty) {
    return const BackupOperationFailure(
      BackupErrorKind.authenticationFailed,
      'Enter your backup passphrase.',
    );
  }

  final parsed = parseBackupEnvelope(fileBytes);
  if (parsed
      is BackupOperationFailure<
        ({BackupHeader header, Uint8List aad, Uint8List body})
      >) {
    return BackupOperationFailure(parsed.kind, parsed.message);
  }
  final env =
      (parsed
              as BackupOperationSuccess<
                ({BackupHeader header, Uint8List aad, Uint8List body})
              >)
          .value;

  final sw = Stopwatch()..start();
  final req = _DecryptRequest(
    header: env.header,
    aad: Uint8List.fromList(env.aad),
    body: Uint8List.fromList(env.body),
    passphrase: passphrase,
  );
  final result = runInIsolate
      ? await Isolate.run(() => _decryptSyncEntry(req))
      : await _decryptSyncEntry(req);
  sw.stop();
  if (result == null) {
    return const BackupOperationFailure(
      BackupErrorKind.authenticationFailed,
      'Wrong passphrase or damaged backup file.',
    );
  }
  return BackupOperationSuccess(result, elapsedMs: sw.elapsedMilliseconds);
}

class _EncryptRequest {
  const _EncryptRequest({
    required this.plaintext,
    required this.passphrase,
    required this.memoryKib,
    required this.iterations,
    required this.parallelism,
    required this.salt,
    required this.nonce,
  });

  final Uint8List plaintext;
  final String passphrase;
  final int memoryKib;
  final int iterations;
  final int parallelism;
  final Uint8List salt;
  final Uint8List nonce;
}

class _DecryptRequest {
  const _DecryptRequest({
    required this.header,
    required this.aad,
    required this.body,
    required this.passphrase,
  });

  final BackupHeader header;
  final Uint8List aad;
  final Uint8List body;
  final String passphrase;
}

Future<Uint8List> _encryptSyncEntry(_EncryptRequest req) async {
  final headerMap = <String, Object>{
    'format_version': kCurrentBackupFormatVersion,
    'kdf': 'argon2id',
    'kdf_memory_kib': req.memoryKib,
    'kdf_iterations': req.iterations,
    'kdf_parallelism': req.parallelism,
    'salt_b64': base64Encode(req.salt),
    'cipher': 'aes-256-gcm',
    'nonce_b64': base64Encode(req.nonce),
  };
  final headerBytes = utf8.encode(jsonEncode(headerMap));
  final aadLength = _kMagicLen + _kHeaderLenFieldBytes + headerBytes.length;
  final aad = Uint8List(aadLength);
  aad.setRange(0, _kMagicLen, kBackupMagicBytes);
  ByteData.sublistView(
    aad,
    _kMagicLen,
    _kMagicLen + _kHeaderLenFieldBytes,
  ).setUint32(0, headerBytes.length, Endian.big);
  aad.setRange(_kMagicLen + _kHeaderLenFieldBytes, aadLength, headerBytes);

  final kdf = Argon2id(
    parallelism: req.parallelism,
    memory: req.memoryKib,
    iterations: req.iterations,
    hashLength: 32,
  );
  final key = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(req.passphrase)),
    nonce: req.salt,
  );
  try {
    final cipher = AesGcm.with256bits();
    final secretBox = await cipher.encrypt(
      req.plaintext,
      secretKey: key,
      nonce: req.nonce,
      aad: aad,
    );
    final totalLen =
        aad.length + secretBox.cipherText.length + secretBox.mac.bytes.length;
    final out = Uint8List(totalLen);
    var offset = 0;
    out.setRange(offset, offset + aad.length, aad);
    offset += aad.length;
    out.setRange(
      offset,
      offset + secretBox.cipherText.length,
      secretBox.cipherText,
    );
    offset += secretBox.cipherText.length;
    out.setRange(
      offset,
      offset + secretBox.mac.bytes.length,
      secretBox.mac.bytes,
    );
    return out;
  } finally {
    key.destroy();
  }
}

Future<Uint8List?> _decryptSyncEntry(_DecryptRequest req) async {
  final kdf = Argon2id(
    parallelism: req.header.kdfParallelism,
    memory: req.header.kdfMemoryKib,
    iterations: req.header.kdfIterations,
    hashLength: 32,
  );
  final salt = base64Decode(req.header.saltBase64);
  final nonce = base64Decode(req.header.nonceBase64);
  final key = await kdf.deriveKey(
    secretKey: SecretKey(utf8.encode(req.passphrase)),
    nonce: salt,
  );
  try {
    final cipherLen = req.body.length - _kMacLength;
    if (cipherLen < 0) return null;
    final secretBox = SecretBox(
      Uint8List.sublistView(req.body, 0, cipherLen),
      nonce: nonce,
      mac: Mac(Uint8List.sublistView(req.body, cipherLen)),
    );
    final cipher = AesGcm.with256bits();
    final clear = await cipher.decrypt(secretBox, secretKey: key, aad: req.aad);
    return Uint8List.fromList(clear);
  } on SecretBoxAuthenticationError {
    return null;
  } catch (_) {
    return null;
  } finally {
    key.destroy();
  }
}
