import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:koshya/data/db_spike/spike_database.dart';
import 'package:koshya/data/db_spike/spike_database_service.dart';
import 'package:koshya/data/db_spike/spike_key_store.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart';

const String _spikeDbFileName = 'koshya_spike_v1.sqlite';

/// Verifies that [rawDb] actually supports encryption (`PRAGMA cipher`),
/// sets [cipher] explicitly, applies the raw 256-bit [hexKey] using SQLCipher
/// hex-blob syntax (`"x'...'"`), and verifies header readability.
///
/// Returns the default cipher name originally reported by the library before
/// explicit configuration. Throws [SpikeDatabaseOpenException] if encryption
/// support is missing (plain SQLite) or key verification fails.
String configureEncryptedSqlite(
  CommonDatabase rawDb,
  String hexKey, {
  String cipher = kSpikeCipherName,
}) {
  // Hard runtime check (not assert-only) so a build that silently links plain
  // SQLite refuses to open or create an unencrypted database.
  final initialRows = rawDb.select('PRAGMA cipher;');
  if (initialRows.isEmpty) {
    throw const SpikeDatabaseOpenException(
      cause: 'SQLite library does not support PRAGMA cipher (plain SQLite).',
    );
  }
  final defaultCipher = initialRows.first.values.first?.toString() ?? '';
  if (defaultCipher.isEmpty) {
    throw const SpikeDatabaseOpenException(
      cause: 'PRAGMA cipher returned an empty value.',
    );
  }

  rawDb.execute("PRAGMA cipher = '$cipher';");
  final activeRows = rawDb.select('PRAGMA cipher;');
  final activeCipher = activeRows.isEmpty
      ? null
      : activeRows.first.values.first?.toString();
  if (activeCipher != cipher) {
    throw SpikeDatabaseOpenException(
      cause: 'Failed to select cipher "$cipher" (got "$activeCipher").',
    );
  }

  if (!isValidHex256Key(hexKey)) {
    throw const SpikeDatabaseOpenException(
      cause: 'Encryption key must be 64 hex characters (256 bits).',
    );
  }

  rawDb.execute("PRAGMA key = \"x'$hexKey'\";");
  rawDb.config.doubleQuotedStringLiterals = false;

  // Trigger immediate header/HMAC verification so wrong keys fail now rather
  // than deferring until the first query.
  rawDb.select('SELECT count(*) FROM sqlite_master;');
  return defaultCipher;
}

/// Opens (or creates encrypted from byte 0) [dbFile] using the key in [keyStore].
///
/// If [dbFile] already exists on disk and the key is missing or unreadable, this
/// throws [SpikeDatabaseOpenException] ('Cannot open your data') without
/// generating a new key or modifying [dbFile].
Future<SpikeOpenResult> openEncryptedSpikeDatabaseAtFile({
  required File dbFile,
  required SpikeKeyStore keyStore,
  Random? random,
}) async {
  final stopwatch = Stopwatch()..start();
  final fileExists = await dbFile.exists();

  String? storedKey;
  try {
    storedKey = await keyStore.readKey();
  } catch (error) {
    throw SpikeDatabaseOpenException(cause: error);
  }

  late final String hexKey;
  if (storedKey == null) {
    if (fileExists) {
      throw const SpikeDatabaseOpenException(
        cause: 'Encrypted database exists on disk, but the key is missing.',
      );
    }
    hexKey = generateRandomHexKey256(random: random);
    try {
      await keyStore.writeKey(hexKey);
    } catch (error) {
      throw SpikeDatabaseOpenException(cause: error);
    }
  } else {
    if (!isValidHex256Key(storedKey)) {
      throw const SpikeDatabaseOpenException(cause: 'Stored key is malformed.');
    }
    hexKey = storedKey;
  }

  SpikeDatabase? db;
  try {
    await dbFile.parent.create(recursive: true);
    final executor = NativeDatabase.createInBackground(
      dbFile,
      setup: (rawDb) {
        configureEncryptedSqlite(rawDb, hexKey, cipher: kSpikeCipherName);
      },
    );
    db = SpikeDatabase(executor);
    // Forces Drift initialization (creates tables on first launch or validates
    // schema/readability on existing DB) inside the open timer.
    await db.readAllEntries();
    final cipherResult = await db.customSelect('PRAGMA cipher;').getSingle();
    final activeCipher =
        cipherResult.data.values.first?.toString() ?? kSpikeCipherName;
    stopwatch.stop();
    return SpikeOpenResult(
      database: db,
      openElapsedMs: stopwatch.elapsedMilliseconds,
      defaultCipherDetected: activeCipher,
      activeCipher: activeCipher,
      keyFormatDescription: 'Raw 256-bit key via x\'<64-hex>\' (no KDF)',
      databasePath: dbFile.path,
    );
  } catch (error) {
    try {
      await db?.close();
    } catch (_) {}
    if (error is SpikeDatabaseOpenException) {
      rethrow;
    }
    throw SpikeDatabaseOpenException(cause: error);
  }
}

/// Opens the spike database inside the app's documents directory on Android/IO.
Future<SpikeOpenResult> openDefaultEncryptedSpikeDatabase({
  SpikeKeyStore? keyStore,
  Random? random,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final dbFile = File(p.join(dir.path, _spikeDbFileName));
  return openEncryptedSpikeDatabaseAtFile(
    dbFile: dbFile,
    keyStore: keyStore ?? SecureSpikeKeyStore(),
    random: random,
  );
}
