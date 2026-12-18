import 'dart:io';
import 'dart:math';

import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_account_repository.dart';
import 'package:koshya/data/drift/drift_category_repository.dart';
import 'package:koshya/data/drift/drift_keyword_hint_repository.dart';
import 'package:koshya/data/drift/drift_transaction_repository.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Opened production/debug encrypted database handle plus telemetry (no key).
class OpenedKoshyaDatabase {
  const OpenedKoshyaDatabase({
    required this.database,
    required this.repositories,
    required this.openElapsedMs,
    required this.activeCipher,
    required this.databasePath,
  });

  final KoshyaDatabase database;
  final KoshyaRepositories repositories;
  final int openElapsedMs;
  final String activeCipher;
  final String databasePath;
}

/// Creates repository wrappers over an already-constructed [KoshyaDatabase].
KoshyaRepositories createDriftRepositories(KoshyaDatabase db) {
  return KoshyaRepositories(
    accounts: DriftAccountRepository(db),
    categories: DriftCategoryRepository(db),
    transactions: DriftTransactionRepository(db),
    keywordHints: DriftKeywordHintRepository(db),
    dispose: db.close,
  );
}

/// Opens (or creates encrypted from first byte) the database at [dbFile],
/// verifying `PRAGMA cipher` and `PRAGMA foreign_keys = ON`.
Future<OpenedKoshyaDatabase> openEncryptedKoshyaDatabaseAtFile({
  required File dbFile,
  required DatabaseKeyStore keyStore,
  Clock? clock,
  IdGenerator? idGenerator,
  Random? random,
}) async {
  final stopwatch = Stopwatch()..start();
  await dbFile.parent.create(recursive: true);

  final hexKey = await resolveOrCreateDatabaseKey(
    dbFile: dbFile,
    keyStore: keyStore,
    random: random,
  );

  KoshyaDatabase? db;
  try {
    db = KoshyaDatabase.encryptedFile(
      file: dbFile,
      hexKey: hexKey,
      clock: clock,
      idGenerator: idGenerator,
    );

    // Forces Drift open, onCreate/onUpgrade, foreign-key check, and MAC check
    // within the measured startup window.
    final cipherRow = await db.customSelect('PRAGMA cipher;').getSingle();
    final activeCipher =
        cipherRow.data.values.first?.toString() ?? kKoshyaCipherName;
    if (activeCipher != kKoshyaCipherName) {
      throw DatabaseOpenException(
        cause: 'Unexpected active cipher: $activeCipher',
      );
    }

    stopwatch.stop();
    final repos = createDriftRepositories(db);
    return OpenedKoshyaDatabase(
      database: db,
      repositories: repos,
      openElapsedMs: stopwatch.elapsedMilliseconds,
      activeCipher: activeCipher,
      databasePath: dbFile.path,
    );
  } catch (error) {
    try {
      await db?.close();
    } catch (_) {}
    if (error is DatabaseOpenException) {
      rethrow;
    }
    throw DatabaseOpenException(cause: error);
  }
}

/// Opens the default encrypted Koshya database (`koshya.sqlite` in release,
/// `koshya_debug.sqlite` in debug/profile).
Future<OpenedKoshyaDatabase> openDefaultKoshyaDatabase({
  required bool isReleaseMode,
  DatabaseKeyStore? keyStore,
  Clock? clock,
  IdGenerator? idGenerator,
  Random? random,
}) async {
  final dir = await getApplicationDocumentsDirectory();
  final fileName = databaseFileNameForBuild(isReleaseMode: isReleaseMode);
  final dbFile = File(p.join(dir.path, fileName));
  return openEncryptedKoshyaDatabaseAtFile(
    dbFile: dbFile,
    keyStore: keyStore ?? SecureDatabaseKeyStore(),
    clock: clock,
    idGenerator: idGenerator,
    random: random,
  );
}
