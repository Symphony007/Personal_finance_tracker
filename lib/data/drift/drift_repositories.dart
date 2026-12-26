import 'dart:io';
import 'dart:math';

import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_account_repository.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_category_repository.dart';
import 'package:koshya/data/drift/drift_keyword_hint_repository.dart';
import 'package:koshya/data/drift/drift_transaction_repository.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Detailed timing breakdown for opening the encrypted database (no secrets).
class DatabaseOpenTimings {
  const DatabaseOpenTimings({
    required this.totalOpenMs,
    required this.pathResolveMs,
    required this.keystoreReadMs,
    required this.isolateAndSetupMs,
    required this.schemaWorkMs,
    required this.foreignKeyCheckMs,
    required this.cipherCheckMs,
    required this.wasCreated,
  });

  final int totalOpenMs;
  final int pathResolveMs;
  final int keystoreReadMs;
  final int isolateAndSetupMs;
  final int schemaWorkMs;
  final int foreignKeyCheckMs;
  final int cipherCheckMs;
  final bool wasCreated;

  String formatSummary() =>
      'total=${totalOpenMs}ms (path=${pathResolveMs}ms, '
      'keystore=${keystoreReadMs}ms, isolate+setup=${isolateAndSetupMs}ms, '
      'schema=${schemaWorkMs}ms, fkCheck=${foreignKeyCheckMs}ms, '
      'cipherQuery=${cipherCheckMs}ms, wasCreated=$wasCreated)';
}

/// Opened production/debug encrypted database handle plus telemetry (no key).
class OpenedKoshyaDatabase {
  const OpenedKoshyaDatabase({
    required this.database,
    required this.repositories,
    required this.openElapsedMs,
    required this.activeCipher,
    required this.databasePath,
    this.timings,
  });

  final KoshyaDatabase database;
  final KoshyaRepositories repositories;
  final int openElapsedMs;
  final String activeCipher;
  final String databasePath;
  final DatabaseOpenTimings? timings;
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
  int pathResolveMs = 0,
  bool recoverInterruptedRestore = true,
}) async {
  final stopwatch = Stopwatch()..start();
  await dbFile.parent.create(recursive: true);
  if (recoverInterruptedRestore) {
    await recoverInterruptedRestoreIfNeeded(dbFile);
  }

  final keystoreSw = Stopwatch()..start();
  final hexKey = await resolveOrCreateDatabaseKey(
    dbFile: dbFile,
    keyStore: keyStore,
    random: random,
  );
  keystoreSw.stop();

  var recordedSchemaMs = 0;
  var recordedFkMs = 0;
  var recordedWasCreated = false;

  KoshyaDatabase? db;
  try {
    var beforeOpenFinishedMs = 0;
    final isolateSw = Stopwatch()..start();
    db = KoshyaDatabase.encryptedFile(
      file: dbFile,
      hexKey: hexKey,
      clock: clock,
      idGenerator: idGenerator,
      onTimingsRecorded:
          ({
            required int schemaWorkMs,
            required int foreignKeyCheckMs,
            required bool wasCreated,
          }) {
            recordedSchemaMs = schemaWorkMs;
            recordedFkMs = foreignKeyCheckMs;
            recordedWasCreated = wasCreated;
            beforeOpenFinishedMs = isolateSw.elapsedMilliseconds;
          },
    );

    final cipherQuerySw = Stopwatch()..start();
    // Forces Drift open, onCreate/onUpgrade, foreign-key check, and MAC check
    // within the measured startup window.
    final cipherRow = await db.customSelect('PRAGMA cipher;').getSingle();
    cipherQuerySw.stop();
    isolateSw.stop();

    final activeCipher =
        cipherRow.data.values.first?.toString() ?? kKoshyaCipherName;
    if (activeCipher != kKoshyaCipherName) {
      throw DatabaseOpenException(
        cause: 'Unexpected active cipher: $activeCipher',
      );
    }

    stopwatch.stop();
    final isolateAndSetupMs =
        (beforeOpenFinishedMs - recordedSchemaMs - recordedFkMs).clamp(
          0,
          beforeOpenFinishedMs,
        );
    final timings = DatabaseOpenTimings(
      totalOpenMs: pathResolveMs + stopwatch.elapsedMilliseconds,
      pathResolveMs: pathResolveMs,
      keystoreReadMs: keystoreSw.elapsedMilliseconds,
      isolateAndSetupMs: isolateAndSetupMs,
      schemaWorkMs: recordedSchemaMs,
      foreignKeyCheckMs: recordedFkMs,
      cipherCheckMs: cipherQuerySw.elapsedMilliseconds,
      wasCreated: recordedWasCreated,
    );
    final repos = createDriftRepositories(db);
    return OpenedKoshyaDatabase(
      database: db,
      repositories: repos,
      openElapsedMs: timings.totalOpenMs,
      activeCipher: activeCipher,
      databasePath: dbFile.path,
      timings: timings,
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
  final pathSw = Stopwatch()..start();
  final dir = await getApplicationDocumentsDirectory();
  pathSw.stop();
  final fileName = databaseFileNameForBuild(isReleaseMode: isReleaseMode);
  final dbFile = File(p.join(dir.path, fileName));
  return openEncryptedKoshyaDatabaseAtFile(
    dbFile: dbFile,
    keyStore: keyStore ?? SecureDatabaseKeyStore(),
    clock: clock,
    idGenerator: idGenerator,
    random: random,
    pathResolveMs: pathSw.elapsedMilliseconds,
  );
}
