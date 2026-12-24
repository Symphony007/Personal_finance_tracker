import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_health_checker.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/integrity/database_health.dart';
import 'package:koshya/domain/integrity/database_health_checks.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/main.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sq;

import 'test_helpers.dart';

class _InMemoryKeyStore implements DatabaseKeyStore {
  _InMemoryKeyStore([this._key]);

  String? _key;

  @override
  Future<String?> readKey() async => _key;

  @override
  Future<void> writeKey(String hexKey) async {
    _key = hexKey;
  }
}

class _ThrowingTransactionRepo implements TransactionRepository {
  _ThrowingTransactionRepo(this._error);

  final Object _error;

  @override
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  }) async {
    throw _error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SimulatedV2Database extends KoshyaDatabase {
  _SimulatedV2Database({
    required File file,
    required String hexKey,
    required Clock clock,
    this.shouldFailUpgrade = false,
  }) : super(
         NativeDatabase.createInBackground(
           file,
           setup: (rawDb) => configureEncryptedSqlite(
             rawDb,
             hexKey,
             cipher: kKoshyaCipherName,
           ),
         ),
         clock: clock,
         databaseFile: file,
       );

  final bool shouldFailUpgrade;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: super.migration.onCreate,
    onUpgrade: (Migrator m, int from, int to) async {
      final file = databaseFile;
      if (file != null && from < to) {
        await createPreMigrationSafetyCopy(
          dbFile: file,
          fromVersion: from,
          clock: clock,
        );
      }
      if (shouldFailUpgrade) {
        throw StateError('Simulated migration crash');
      }
      await customStatement(
        'CREATE TABLE migration_marker (id INTEGER PRIMARY KEY);',
      );
      await customStatement('INSERT INTO migration_marker (id) VALUES (42);');
    },
    beforeOpen: super.migration.beforeOpen,
  );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Part B: D13 cloud backup and device transfer exclusions', () {
    test(
      'manifest and XML rules exclude all domains from backup and transfer',
      () {
        final manifest = File('android/app/src/main/AndroidManifest.xml')
            .readAsStringSync();
        expect(manifest, contains('android:allowBackup="false"'));
        expect(
          manifest,
          contains('android:fullBackupContent="@xml/backup_rules"'),
        );
        expect(
          manifest,
          contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
        );

        final extraction = File(
          'android/app/src/main/res/xml/data_extraction_rules.xml',
        ).readAsStringSync();
        expect(extraction, contains('<cloud-backup>'));
        expect(extraction, contains('<device-transfer>'));
        expect(extraction, contains('domain="database"'));
        expect(extraction, contains('domain="file"'));
        expect(extraction, contains('domain="sharedpref"'));

        final backupRules = File(
          'android/app/src/main/res/xml/backup_rules.xml',
        ).readAsStringSync();
        expect(backupRules, contains('<full-backup-content>'));
        expect(backupRules, contains('domain="database"'));
      },
    );
  });

  group('Part C: read-only database health check', () {
    test(
      'healthy encrypted Drift DB passes all checks without changing data',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'koshya_health_ok_',
        );
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final dbFile = File(p.join(tempDir.path, 'koshya_test.sqlite'));
        final keyStore = _InMemoryKeyStore(generateDatabaseHexKey256());
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 24, 12, 0),
          today: LocalDate(2026, 12, 24),
        );
        final opened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: keyStore,
          clock: clock,
        );
        addTearDown(opened.repositories.dispose);

        final accounts = await opened.repositories.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
        final savedExp = await opened.repositories.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(500),
            occurredOn: LocalDate(2026, 12, 20),
            accountId: upi.id,
            note: 'Groceries',
          ),
          newCategory: const NewCategoryInput(name: 'Groceries'),
        );
        final expTx = (savedExp as SaveTransactionSuccess).transaction;
        await opened.repositories.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(150),
            occurredOn: LocalDate(2026, 12, 21),
            accountId: upi.id,
            refundOfId: expTx.id,
            note: 'Partial refund',
          ),
        );
        await opened.repositories.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(200),
            occurredOn: LocalDate(2026, 12, 22),
            accountId: upi.id,
            toAccountId: cash.id,
          ),
        );

        final report = await DriftDatabaseHealthChecker(opened.database)
            .runReadOnlyCheck();
        expect(report.isHealthy, isTrue, reason: report.checks.toString());
        expect(report.activeCipher, kKoshyaCipherName);
        expect(report.transactionCount, 3);
        expect(report.accountCount, 2);
        expect(report.categoryCount, 1);
      },
    );

    test('logical health check flags bad amounts, bad transfers, over-refunds, and orphans without mutating', () {
      final now = DateTime.utc(2026, 12, 24);
      final accounts = [
        Account(
          id: 'a1',
          name: 'UPI',
          kind: AccountKind.upi,
          openingBalance: Money.zero,
        ),
      ];
      final categories = [
        Category(
          id: 'c1',
          kind: CategoryKind.income,
          name: 'Salary',
          nameKey: 'salary',
          createdAt: now,
        ),
      ];
      final txs = [
        Transaction(
          id: 't-zero',
          type: TransactionType.expense,
          status: TransactionStatus.confirmed,
          amount: Money.zero,
          occurredOn: LocalDate(2026, 12, 10),
          accountId: 'a1',
          categoryId: 'c1', // wrong kind
          createdAt: now,
          updatedAt: now,
        ),
        Transaction(
          id: 't-bad-tr',
          type: TransactionType.transfer,
          status: TransactionStatus.confirmed,
          amount: Money.fromRupees(100),
          occurredOn: LocalDate(2026, 12, 11),
          accountId: 'a1',
          toAccountId: 'a1', // same account
          categoryId: 'missing-cat', // transfer w/ cat & orphan
          createdAt: now,
          updatedAt: now,
        ),
        Transaction(
          id: 't-exp',
          type: TransactionType.expense,
          status: TransactionStatus.confirmed,
          amount: Money.fromRupees(100),
          occurredOn: LocalDate(2026, 12, 12),
          accountId: 'missing-acc',
          createdAt: now,
          updatedAt: now,
        ),
        Transaction(
          id: 't-ref',
          type: TransactionType.refund,
          status: TransactionStatus.confirmed,
          amount: Money.fromRupees(150), // exceeds parent
          occurredOn: LocalDate(2026, 12, 12),
          accountId: 'a1',
          refundOfId: 't-exp',
          createdAt: now,
          updatedAt: now,
        ),
      ];
      final checks = runLogicalDatabaseHealthChecks(
        accounts: accounts,
        categories: categories,
        transactions: txs,
        keywordHints: const [
          KeywordHint(token: 'foo', categoryId: 'ghost', hits: 1),
        ],
      );
      expect(
        checks.firstWhere((c) => c.name == 'Amounts above zero').status,
        HealthCheckStatus.issue,
      );
      expect(
        checks.firstWhere((c) => c.name == 'Valid transfers').status,
        HealthCheckStatus.issue,
      );
      expect(
        checks.firstWhere((c) => c.name == 'Refunds within original').status,
        HealthCheckStatus.issue,
      );
      expect(
        checks.firstWhere((c) => c.name == 'No orphaned records').status,
        HealthCheckStatus.issue,
      );
      expect(txs.length, 4); // never mutates
    });
  });

  group(
    'Part C: atomicity (simulated kill mid-write), recovery, and v1 migration',
    () {
      test('interrupted save, edit, merge, category delete, and restore leave DB fully old or recovered', () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'koshya_atomicity_',
        );
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final dbFile = File(p.join(tempDir.path, 'koshya_test.sqlite'));
        final keyStore = _InMemoryKeyStore(generateDatabaseHexKey256());
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 24, 12, 0),
          today: LocalDate(2026, 12, 24),
        );
        final prefsRepo = InMemoryAppPrefsRepository();
        final opened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: keyStore,
          clock: clock,
        );

        final accounts = await opened.repositories.accounts.ensureDefaults();
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
        final saveOk = await opened.repositories.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(300),
            occurredOn: LocalDate(2026, 12, 10),
            accountId: upi.id,
            note: 'Original',
          ),
          newCategory: const NewCategoryInput(name: 'Cat A'),
        );
        final origTx = (saveOk as SaveTransactionSuccess).transaction;
        final catA = origTx.categoryId!;
        final catBOk = await opened.repositories.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(100),
            occurredOn: LocalDate(2026, 12, 11),
            accountId: upi.id,
            note: 'Second',
          ),
          newCategory: const NewCategoryInput(name: 'Cat B'),
        );
        final catB = (catBOk as SaveTransactionSuccess).transaction.categoryId!;

        // Inject simulated crash right before commit on every write type.
        opened.database.beforeCommitHookForTesting = () {
          throw StateError('Simulated power loss before commit');
        };

        // 1. Save (with brand-new category) rolls back completely.
        await expectLater(
          opened.repositories.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(999),
              occurredOn: LocalDate(2026, 12, 12),
              accountId: upi.id,
              note: 'Should vanish',
            ),
            newCategory: const NewCategoryInput(name: 'Cat C'),
          ),
          throwsStateError,
        );
        // 2. Edit rolls back completely.
        await expectLater(
          opened.repositories.transactions.saveTransaction(
            TransactionDraft(
              id: origTx.id,
              type: TransactionType.expense,
              amount: Money.fromRupees(999),
              occurredOn: origTx.occurredOn,
              accountId: upi.id,
              categoryId: catB,
              note: 'Corrupted edit',
            ),
          ),
          throwsStateError,
        );
        // 3. Merge rolls back completely.
        await expectLater(
          opened.repositories.categories.mergeCategories(
            sourceId: catA,
            targetId: catB,
          ),
          throwsStateError,
        );
        // 4. Category delete rolls back completely.
        await expectLater(
          opened.repositories.categories.deleteCategory(
            id: catA,
            moveToCategoryId: null,
          ),
          throwsStateError,
        );

        opened.database.beforeCommitHookForTesting = null;
        final txsAfter = await opened.repositories.transactions
            .watchTransactions(
              const TransactionQueryFilter(includeDeleted: true),
            )
            .first;
        final catsAfter = await opened.repositories.categories
            .watchCategories(includeArchived: true)
            .first;
        expect(txsAfter.length, 2);
        expect(catsAfter.map((c) => c.id).toSet(), {catA, catB});
        final reloaded = txsAfter.firstWhere((t) => t.id == origTx.id);
        expect(reloaded.amount, Money.fromRupees(300));
        expect(reloaded.note, 'Original');
        expect(reloaded.categoryId, catA);

        // 5. Simulated interrupted restore right before swap leaves live DB intact.
        final service = DriftBackupService(
          databaseProvider: () => opened.database,
          databasePath: dbFile.path,
          keyStore: keyStore,
          prefsRepo: prefsRepo,
          clock: clock,
          runCryptoInIsolate: false,
          memoryKib: 128,
          iterations: 1,
          onSwapDatabase:
              ({required stagingFile, required restoredPrefs}) async {
                throw StateError('Simulated kill before swap');
              },
        );
        final exp = await service.createEncryptedBackup(
          passphrase: 'correct horse battery staple',
        );
        final artifact =
            (exp as BackupOperationSuccess<ExportBackupArtifact>).value;
        final prep = await service.prepareRestore(
          fileBytes: artifact.bytes,
          passphrase: 'correct horse battery staple',
        );
        final prepared =
            (prep as BackupOperationSuccess<PreparedRestore>).value;
        final failedSwap = await service.applyRestore(prepared);
        expect(failedSwap, isA<BackupOperationFailure<void>>());
        expect(
          (await opened.repositories.transactions
                  .watchTransactions(
                    const TransactionQueryFilter(includeDeleted: true),
                  )
                  .first)
              .length,
          2,
        );

        // Also verify startup recovery when killed right after rename to .bak.
        await opened.repositories.dispose();
        final bakFile = File('${dbFile.path}.pre_restore.bak');
        await dbFile.rename(bakFile.path);
        expect(await dbFile.exists(), isFalse);
        await recoverInterruptedRestoreIfNeeded(dbFile);
        expect(await dbFile.exists(), isTrue);

        // 6. Missing key, wrong key, and corrupt file never create empty DB or delete.
        await expectLater(
          openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: _InMemoryKeyStore(null),
            clock: clock,
          ),
          throwsA(isA<DatabaseOpenException>()),
        );
        await expectLater(
          openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: _InMemoryKeyStore(generateDatabaseHexKey256()),
            clock: clock,
          ),
          throwsA(isA<DatabaseOpenException>()),
        );

        // Corrupt bytes + recoverFromUnreadableDatabase preserves unreadable copy.
        final originalBytes = await dbFile.readAsBytes();
        await dbFile.writeAsBytes(List<int>.filled(64, 0xAA));
        await expectLater(
          openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: keyStore,
            clock: clock,
          ),
          throwsA(isA<DatabaseOpenException>()),
        );
        expect(await dbFile.readAsBytes(), List<int>.filled(64, 0xAA));

        final missingKeyStore = _InMemoryKeyStore(null);
        final recovery = await recoverFromUnreadableDatabase(
          dbFile: dbFile,
          prepared: prepared,
          keyStore: missingKeyStore,
          prefsRepo: prefsRepo,
          clock: clock,
        );
        expect(recovery.result, isA<BackupOperationSuccess<void>>());
        expect(recovery.opened, isNotNull);
        addTearDown(recovery.opened!.repositories.dispose);
        expect(
          (await recovery.opened!.repositories.transactions
                  .watchTransactions(
                    const TransactionQueryFilter(includeDeleted: true),
                  )
                  .first)
              .length,
          2,
        );
        final preservedBaks = tempDir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('.unreadable.bak.'))
            .toList();
        expect(preservedBaks, isNotEmpty);
        expect(originalBytes, isNotEmpty);
      });

      test('schema v1 fixture migrates to v2 with safety copy and rolls back on upgrade error', () async {
        final tempDir = Directory.systemTemp.createTempSync('koshya_migrate_');
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final dbFile = File(p.join(tempDir.path, 'koshya_v1.sqlite'));
        final hexKey = generateDatabaseHexKey256();
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 24, 15, 0),
          today: LocalDate(2026, 12, 24),
        );
        final fixtureSql = File('test/fixtures/schema_v1.sql')
            .readAsStringSync();

        // Build encrypted v1 fixture file using raw sqlite3mc.
        final raw = sq.sqlite3.open(dbFile.path);
        configureEncryptedSqlite(raw, hexKey, cipher: kKoshyaCipherName);
        raw.execute(fixtureSql);
        final ver = raw.select('PRAGMA user_version;').first.values.first;
        expect(ver, 1);
        raw.close();

        // First test failing upgrade -> safety copy exists & v1 data stays intact.
        final failDb = _SimulatedV2Database(
          file: dbFile,
          hexKey: hexKey,
          clock: clock,
          shouldFailUpgrade: true,
        );
        await expectLater(
          failDb.customSelect('SELECT COUNT(*) FROM transactions;').getSingle(),
          throwsA(anything),
        );
        await failDb.close();

        final safetyCopies = tempDir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('.v1.bak.'))
            .toList();
        expect(safetyCopies, isNotEmpty);

        // Verify safety copy opens with original key and preserves v1 rows.
        final rawBak = sq.sqlite3.open(safetyCopies.first.path);
        configureEncryptedSqlite(rawBak, hexKey, cipher: kKoshyaCipherName);
        expect(
          rawBak
              .select('SELECT COUNT(*) FROM transactions;')
              .first
              .values
              .first,
          2,
        );
        rawBak.close();

        // Now run succeeding v1 -> v2 upgrade and confirm v1 data survives intact.
        final okDb = _SimulatedV2Database(
          file: dbFile,
          hexKey: hexKey,
          clock: clock,
          shouldFailUpgrade: false,
        );
        final txCount = await okDb
            .customSelect('SELECT COUNT(*) FROM transactions;')
            .getSingle();
        expect(txCount.data.values.first, 2);
        final marker = await okDb
            .customSelect('SELECT id FROM migration_marker;')
            .getSingle();
        expect(marker.data.values.first, 42);
        await okDb.close();
      });
    },
  );

  group(
    'Part C: failed write / low storage UI and recovery/health screens',
    () {
      test('describeStorageWriteError maps SQLITE_FULL and AddTransactionLogic keeps entry', () async {
        expect(
          describeStorageWriteError(
            'SqliteException(13): database or disk is full',
          ),
          contains('Storage is full'),
        );

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 24, 10, 0),
          today: LocalDate(2026, 12, 24),
        );
        final logic = AddTransactionLogic(
          transactionRepository: _ThrowingTransactionRepo(
            'SqliteException(13): database or disk is full',
          ),
          clock: clock,
          initialAccounts: [
            Account(
              id: 'a1',
              name: 'UPI',
              kind: AccountKind.upi,
              openingBalance: Money.zero,
            ),
          ],
        );
        logic.pressKey(AmountKeypadKey.digit(4));
        logic.pressKey(AmountKeypadKey.digit(5));
        logic.pressKey(AmountKeypadKey.digit(0));
        logic.setNote('Auto ride');

        final res = await logic.save();
        expect(res, isA<SaveTransactionFailure>());
        expect(logic.state.amountInput, '450');
        expect(logic.state.note, 'Auto ride');
        expect(logic.state.errorMessage, contains('Storage is full'));
        logic.dispose();
      });

      testWidgets(
        'Database health screen renders cleanly at 200% and error screen offers Restore backup',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repos = await createInMemoryRepositories();
          addTearDown(repos.dispose);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 640),
                textScaler: TextScaler.linear(2.0),
              ),
              child: ProviderScope(
                overrides: [
                  kEffectsProvider.overrideWith(
                    StaticAmbientEffectsController.new,
                  ),
                  accountRepositoryProvider.overrideWithValue(repos.accounts),
                  categoryRepositoryProvider.overrideWithValue(
                    repos.categories,
                  ),
                  transactionRepositoryProvider.overrideWithValue(
                    repos.transactions,
                  ),
                  keywordHintRepositoryProvider.overrideWithValue(
                    repos.keywordHints,
                  ),
                ],
                child: const KoshyaApp(
                  initialLocation: '/more/database-health',
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Database health'), findsOneWidget);
          expect(find.text('All checks passed'), findsOneWidget);
          expect(
            find.textContaining('never repairs or deletes'),
            findsOneWidget,
          );

          await tester.pumpWidget(
            DatabaseErrorApp(
              databasePath: 'nonexistent.sqlite',
              prefsRepo: InMemoryAppPrefsRepository(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Cannot open your data'), findsOneWidget);
          expect(find.text('Restore backup'), findsOneWidget);
        },
      );
    },
  );
}
