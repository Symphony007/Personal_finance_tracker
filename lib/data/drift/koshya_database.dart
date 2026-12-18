import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/tables.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';

part 'koshya_database.g.dart';

/// Encrypted Drift database implementing Koshya's v1 schema (HLD section 6).
@DriftDatabase(
  tables: [Accounts, Categories, Transactions, KeywordHints, PendingDetections],
)
class KoshyaDatabase extends _$KoshyaDatabase {
  KoshyaDatabase(
    super.executor, {
    Clock? clock,
    IdGenerator? idGenerator,
    this.databaseFile,
    this.preMigrationBackupHook,
    this.onTimingsRecorded,
  }) : clock = clock ?? const SystemClock(),
       idGenerator = idGenerator ?? RandomUuidGenerator();

  /// Creates an encrypted file-backed database inside a background isolate.
  factory KoshyaDatabase.encryptedFile({
    required File file,
    required String hexKey,
    Clock? clock,
    IdGenerator? idGenerator,
    PreMigrationBackupHook? preMigrationBackupHook,
    void Function({
      required int schemaWorkMs,
      required int foreignKeyCheckMs,
      required bool wasCreated,
    })?
    onTimingsRecorded,
  }) {
    final executor = NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        configureEncryptedSqlite(rawDb, hexKey, cipher: kKoshyaCipherName);
      },
    );
    return KoshyaDatabase(
      executor,
      clock: clock,
      idGenerator: idGenerator,
      databaseFile: file,
      preMigrationBackupHook: preMigrationBackupHook,
      onTimingsRecorded: onTimingsRecorded,
    );
  }

  final Clock clock;
  final IdGenerator idGenerator;
  final File? databaseFile;
  final PreMigrationBackupHook? preMigrationBackupHook;
  final void Function({
    required int schemaWorkMs,
    required int foreignKeyCheckMs,
    required bool wasCreated,
  })?
  onTimingsRecorded;

  int _lastSchemaWorkMs = 0;

  /// Optional test hook invoked immediately before a repository transaction
  /// commits so contract tests can verify full SQL rollback.
  void Function()? beforeCommitHookForTesting;

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      final sw = Stopwatch()..start();
      await m.createAll();
      // HLD D11: default Cash and UPI accounts created in the same creation
      // transaction while categories stay empty.
      await batch((b) {
        b.insertAll(accounts, [
          AccountsCompanion.insert(
            id: idGenerator.nextId(),
            name: 'Cash',
            kind: AccountKind.cash.name,
            openingPaise: 0,
          ),
          AccountsCompanion.insert(
            id: idGenerator.nextId(),
            name: 'UPI',
            kind: AccountKind.upi.name,
            openingPaise: 0,
          ),
        ]);
      });
      sw.stop();
      _lastSchemaWorkMs = sw.elapsedMilliseconds;
    },
    onUpgrade: (Migrator m, int from, int to) async {
      final sw = Stopwatch()..start();
      final file = databaseFile;
      if (file != null && from < to) {
        final hook = preMigrationBackupHook ?? createPreMigrationSafetyCopy;
        await hook(dbFile: file, fromVersion: from, clock: clock);
      }
      sw.stop();
      _lastSchemaWorkMs = sw.elapsedMilliseconds;
      // Future schema migrations (v2+) run inside this transaction.
    },
    beforeOpen: (OpeningDetails details) async {
      final fkSw = Stopwatch()..start();
      await customStatement('PRAGMA foreign_keys = ON;');
      final fkResult = await customSelect('PRAGMA foreign_keys;').getSingle();
      if (fkResult.data.values.first != 1) {
        throw const DatabaseOpenException(
          cause: 'SQLite foreign keys could not be enabled.',
        );
      }
      fkSw.stop();
      onTimingsRecorded?.call(
        schemaWorkMs: _lastSchemaWorkMs,
        foreignKeyCheckMs: fkSw.elapsedMilliseconds,
        wasCreated: details.wasCreated,
      );
    },
  );
}

typedef PreMigrationBackupHook = Future<File> Function({
  required File dbFile,
  required int fromVersion,
  required Clock clock,
});
