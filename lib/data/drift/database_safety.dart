import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:koshya/domain/clock.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/common.dart';

/// Explicit SQLite3 Multiple Ciphers scheme used for Koshya's database.
const String kKoshyaCipherName = 'chacha20';

/// Release and debug database filenames (strictly separated).
const String kReleaseDatabaseFileName = 'koshya.sqlite';
const String kDebugDatabaseFileName = 'koshya_debug.sqlite';

/// Returns the filename for the current build mode (`release` vs `debug/profile`).
String databaseFileNameForBuild({required bool isReleaseMode}) =>
    isReleaseMode ? kReleaseDatabaseFileName : kDebugDatabaseFileName;

/// Surfaced whenever an encrypted database cannot be opened safely.
class DatabaseOpenException implements Exception {
  const DatabaseOpenException({
    this.message = 'Cannot open your data',
    this.cause,
  });

  final String message;
  final Object? cause;

  @override
  String toString() => 'DatabaseOpenException($message)';
}

/// Keystore abstraction over Android Keystore so tests can inject missing,
/// wrong, or throwing keystores deterministically.
abstract interface class DatabaseKeyStore {
  Future<String?> readKey();

  Future<void> writeKey(String hexKey);
}

/// Production Android Keystore-backed key storage via [FlutterSecureStorage].
///
/// Key material is never logged, printed, or written to plain files.
class SecureDatabaseKeyStore implements DatabaseKeyStore {
  SecureDatabaseKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
          );

  /// Production key name (distinct from the Step 5a spike key).
  static const String storageKey = 'koshya_db_master_key_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readKey() => _storage.read(key: storageKey);

  @override
  Future<void> writeKey(String hexKey) =>
      _storage.write(key: storageKey, value: hexKey);
}

/// Generates a 256-bit random key encoded as 64 lowercase hex characters using
/// [Random.secure].
String generateDatabaseHexKey256({Random? random}) {
  final rng = random ?? Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 32; i++) {
    buffer.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

final RegExp _hex256Pattern = RegExp(r'^[0-9a-fA-F]{64}$');

bool isValidDatabaseHex256Key(String value) => _hex256Pattern.hasMatch(value);

/// Hard runtime cipher check + explicit cipher & raw-key configuration.
///
/// Refuses to proceed if `PRAGMA cipher;` returns empty (plain SQLite).
String configureEncryptedSqlite(
  CommonDatabase rawDb,
  String hexKey, {
  String cipher = kKoshyaCipherName,
}) {
  if (cipher != kKoshyaCipherName) {
    throw DatabaseOpenException(cause: 'Unsupported cipher "$cipher".');
  }
  final initialRows = rawDb.select('PRAGMA cipher;');
  if (initialRows.isEmpty) {
    throw const DatabaseOpenException(
      cause: 'SQLite library lacks PRAGMA cipher support (plain SQLite).',
    );
  }
  final defaultCipher = initialRows.first.values.first?.toString() ?? '';
  if (defaultCipher.isEmpty) {
    throw const DatabaseOpenException(cause: 'PRAGMA cipher returned empty.');
  }

  rawDb.execute("PRAGMA cipher = '$cipher';");
  final activeRows = rawDb.select('PRAGMA cipher;');
  final activeCipher = activeRows.isEmpty
      ? null
      : activeRows.first.values.first?.toString();
  if (activeCipher != cipher) {
    throw DatabaseOpenException(
      cause: 'Expected cipher $cipher but got $activeCipher.',
    );
  }
  if (!isValidDatabaseHex256Key(hexKey)) {
    throw const DatabaseOpenException(cause: 'Invalid 256-bit hex key.');
  }

  rawDb.execute("PRAGMA key = \"x'$hexKey'\";");
  rawDb.config.doubleQuotedStringLiterals = false;

  // Enforce foreign keys and immediately verify header/MAC validity.
  rawDb.execute('PRAGMA foreign_keys = ON;');
  rawDb.select('SELECT count(*) FROM sqlite_master;');
  return defaultCipher;
}

/// Resolves an existing key from [keyStore] or safely creates one ONLY when
/// [dbFile] does not yet exist on disk.
///
/// If [dbFile] already exists and the key is missing or unreadable, this throws
/// [DatabaseOpenException] (`Cannot open your data`) without generating a new
/// key or modifying [dbFile].
Future<String> resolveOrCreateDatabaseKey({
  required File dbFile,
  required DatabaseKeyStore keyStore,
  Random? random,
}) async {
  final fileExists = await dbFile.exists();
  String? storedKey;
  try {
    storedKey = await keyStore.readKey();
  } catch (error) {
    throw DatabaseOpenException(cause: error);
  }

  if (storedKey == null) {
    if (fileExists) {
      throw const DatabaseOpenException(
        cause:
            'Database file exists on disk, but the encryption key is missing.',
      );
    }
    final newKey = generateDatabaseHexKey256(random: random);
    try {
      await keyStore.writeKey(newKey);
    } catch (error) {
      throw DatabaseOpenException(cause: error);
    }
    return newKey;
  }

  if (!isValidDatabaseHex256Key(storedKey)) {
    throw const DatabaseOpenException(cause: 'Stored key is malformed.');
  }
  return storedKey;
}

/// Creates a pre-migration safety copy of [dbFile] (HLD section 6) into
/// [backupDirectory] (defaults to `dbFile.parent`) using atomic `.tmp` rename,
/// keeping at most [maxCopiesToKeep] newest copies for `fromVersion`.
///
/// Returns the created backup [File]. Throws [FileSystemException] if [dbFile]
/// does not exist.
Future<File> createPreMigrationSafetyCopy({
  required File dbFile,
  required int fromVersion,
  required Clock clock,
  Directory? backupDirectory,
  int maxCopiesToKeep = 3,
}) async {
  if (!await dbFile.exists()) {
    throw FileSystemException(
      'Cannot create safety copy: source database does not exist',
      dbFile.path,
    );
  }

  final targetDir = backupDirectory ?? dbFile.parent;
  await targetDir.create(recursive: true);

  final stamp = clock
      .nowUtc()
      .toIso8601String()
      .replaceAll(':', '')
      .replaceAll('.', '');
  final base = p.basename(dbFile.path);
  final prefix = '$base.v$fromVersion.bak.';
  final backupPath = p.join(targetDir.path, '$prefix$stamp');
  final tmpFile = File('$backupPath.tmp');
  if (await tmpFile.exists()) {
    await tmpFile.delete();
  }

  await dbFile.copy(tmpFile.path);
  final created = await tmpFile.rename(backupPath);

  if (maxCopiesToKeep > 0) {
    final existing =
        targetDir
            .listSync()
            .whereType<File>()
            .where((f) => p.basename(f.path).startsWith(prefix))
            .toList()
          ..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));
    for (var i = maxCopiesToKeep; i < existing.length; i++) {
      try {
        await existing[i].delete();
      } catch (_) {}
    }
  }
  return created;
}
