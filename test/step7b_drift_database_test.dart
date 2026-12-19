import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/dev/database_check_screen.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import 'repository_contract_suite.dart';

class _InMemoryKeyStore implements DatabaseKeyStore {
  String? storedKey;
  int writeCalls = 0;

  @override
  Future<String?> readKey() async => storedKey;

  @override
  Future<void> writeKey(String hexKey) async {
    writeCalls++;
    storedKey = hexKey;
  }
}

class _ThrowingKeyStore implements DatabaseKeyStore {
  int writeCalls = 0;

  @override
  Future<String?> readKey() async {
    throw StateError('Simulated Android Keystore failure');
  }

  @override
  Future<void> writeKey(String hexKey) async {
    writeCalls++;
  }
}

class _FakePlainSqliteDatabase implements Database {
  @override
  ResultSet select(String sql, [List<Object?> parameters = const []]) {
    return ResultSet(const [], null, const []);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory sharedTempDir;
  var dbCounter = 0;
  final dbByBundle = <KoshyaRepositories, KoshyaDatabase>{};

  setUpAll(() {
    sharedTempDir = Directory.systemTemp.createTempSync('koshya_drift_suite_');
  });

  tearDownAll(() {
    if (sharedTempDir.existsSync()) {
      sharedTempDir.deleteSync(recursive: true);
    }
  });

  Future<KoshyaRepositories> createEncryptedDriftBundle({
    Clock? clock,
    IdGenerator? idGenerator,
  }) async {
    dbCounter++;
    final dbFile = File(
      p.join(sharedTempDir.path, 'contract_$dbCounter.sqlite'),
    );
    final keyStore = _InMemoryKeyStore();
    final opened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
      idGenerator: idGenerator,
    );
    dbByBundle[opened.repositories] = opened.database;
    return opened.repositories;
  }

  // 1) Run the exact shared Step 7a contract suite against real encrypted Drift.
  runRepositoryContractTests(
    implementationName: 'Drift+SQLite3MC',
    createRepositories: createEncryptedDriftBundle,
    installBeforeCommitHook: (repos, hook) {
      dbByBundle[repos]!.beforeCommitHookForTesting = hook;
    },
  );

  group('Step 7b Drift encryption, safety, constraints, indexes, & schema', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('koshya_drift_unit_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('release vs debug filenames stay strictly separated', () {
      expect(databaseFileNameForBuild(isReleaseMode: true), 'koshya.sqlite');
      expect(
        databaseFileNameForBuild(isReleaseMode: false),
        'koshya_debug.sqlite',
      );
      expect(
        SecureDatabaseKeyStore.storageKey,
        isNot('koshya_spike_db_key_v1'),
      );
    });

    test('creates encrypted DB with chacha20, PRAGMA foreign_keys=ON, unkeyed open fails, and missing/wrong key leaves file untouched', () async {
      final dbFile = File(p.join(tempDir.path, 'koshya_debug.sqlite'));
      final keyStore = _InMemoryKeyStore();
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 18, 12),
        today: LocalDate(2026, 12, 18),
      );

      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: keyStore,
        clock: clock,
      );
      expect(opened.activeCipher, kKoshyaCipherName);

      final fkRow = await opened.database
          .customSelect('PRAGMA foreign_keys;')
          .getSingle();
      expect(fkRow.data.values.first, 1);

      final accounts = await opened.repositories.accounts.watchAccounts().first;
      expect(accounts, hasLength(2));
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      await opened.repositories.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: const Money.fromPaise(4500),
          occurredOn: LocalDate(2026, 12, 18),
          accountId: upi.id,
          note: 'Chai',
        ),
        newCategory: const NewCategoryInput(name: 'Coffee'),
      );
      await opened.repositories.dispose();

      // First 16 bytes must not be plaintext SQLite magic.
      final bytes = dbFile.readAsBytesSync();
      expect(
        bytes.sublist(0, 16),
        isNot(equals(utf8.encode('SQLite format 3\x00'))),
      );

      // Opening without key must fail.
      final raw = sqlite3.open(dbFile.path);
      try {
        expect(
          () => raw.select('SELECT * FROM sqlite_master;'),
          throwsA(isA<SqliteException>()),
        );
      } finally {
        raw.close();
      }

      // Hard cipher check refuses plain SQLite.
      expect(
        () => configureEncryptedSqlite(
          _FakePlainSqliteDatabase(),
          generateDatabaseHexKey256(),
        ),
        throwsA(
          isA<DatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );

      // Missing key while DB exists -> Cannot open your data + file untouched.
      final missingStore = _InMemoryKeyStore();
      await expectLater(
        () => openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: missingStore,
        ),
        throwsA(
          isA<DatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
      expect(missingStore.writeCalls, 0);
      expect(dbFile.readAsBytesSync(), equals(bytes));

      // Throwing keystore while DB exists -> Cannot open your data + file untouched.
      await expectLater(
        () => openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: _ThrowingKeyStore(),
        ),
        throwsA(
          isA<DatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
      expect(dbFile.readAsBytesSync(), equals(bytes));

      // Wrong key while DB exists -> Cannot open your data + file untouched.
      final wrongStore = _InMemoryKeyStore()
        ..storedKey = generateDatabaseHexKey256();
      await expectLater(
        () => openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: wrongStore,
        ),
        throwsA(
          isA<DatabaseOpenException>().having(
            (e) => e.message,
            'message',
            'Cannot open your data',
          ),
        ),
      );
      expect(dbFile.readAsBytesSync(), equals(bytes));
    });

    test('direct SQL enforces CHECK, UNIQUE, and FOREIGN KEY constraints when bypassing repositories', () async {
      final dbFile = File(p.join(tempDir.path, 'constraints.sqlite'));
      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: _InMemoryKeyStore(),
      );
      addTearDown(opened.repositories.dispose);
      final db = opened.database;
      final accounts = await opened.repositories.accounts.watchAccounts().first;
      final cashId = accounts.firstWhere((a) => a.kind == AccountKind.cash).id;
      final upiId = accounts.firstWhere((a) => a.kind == AccountKind.upi).id;

      Future<void> expectSqlRejected(
        String sql, [
        List<Object?> args = const [],
      ]) async {
        await expectLater(
          () => db.customStatement(sql, args),
          throwsA(isA<Exception>()),
          reason: 'Expected SQLite to reject: $sql',
        );
      }

      // Seed one valid expense category and one valid expense for FK/refund tests.
      await db.customStatement(
        "INSERT INTO category (id, kind, name, name_key, created_at) VALUES ('cat_exp', 'expense', 'Food', 'food', '2026-12-18T00:00:00Z')",
      );
      await db.customStatement(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, category_id, note, source, created_at, updated_at) "
        "VALUES ('tx_base', 'expense', 'confirmed', 5000, '2026-12-18', ?, 'cat_exp', 'meal', 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );

      // amount <= 0
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, source, created_at, updated_at) "
        "VALUES ('bad_amt0', 'expense', 'confirmed', 0, '2026-12-18', ?, 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, source, created_at, updated_at) "
        "VALUES ('bad_amt_neg', 'expense', 'confirmed', -100, '2026-12-18', ?, 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );

      // Transfer to same account
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, to_account_id, source, created_at, updated_at) "
        "VALUES ('bad_tr_same', 'transfer', 'confirmed', 1000, '2026-12-18', ?, ?, 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [cashId, cashId],
      );

      // Transfer with category
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, to_account_id, category_id, source, created_at, updated_at) "
        "VALUES ('bad_tr_cat', 'transfer', 'confirmed', 1000, '2026-12-18', ?, ?, 'cat_exp', 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId, cashId],
      );

      // Refund without refund_of_id
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, source, created_at, updated_at) "
        "VALUES ('bad_ref', 'refund', 'confirmed', 1000, '2026-12-18', ?, 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );

      // Unknown type / unknown status / unknown account kind / unknown category kind
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, source, created_at, updated_at) "
        "VALUES ('bad_type', 'crypto', 'confirmed', 1000, '2026-12-18', ?, 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, source, created_at, updated_at) "
        "VALUES ('bad_status', 'expense', 'pending', 1000, '2026-12-18', ?, 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );

      // Duplicate category name_key within same kind rejected; across kinds allowed
      await expectSqlRejected(
        "INSERT INTO category (id, kind, name, name_key, created_at) VALUES ('cat_dup', 'expense', 'Food ', 'food', '2026-12-18T00:00:00Z')",
      );
      await db.customStatement(
        "INSERT INTO category (id, kind, name, name_key, created_at) VALUES ('cat_inc', 'income', 'Food', 'food', '2026-12-18T00:00:00Z')",
      );

      // Foreign key violation (unknown account_id or category_id)
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, source, created_at, updated_at) "
        "VALUES ('bad_fk_acc', 'expense', 'confirmed', 1000, '2026-12-18', 'no_such_account', 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
      );
      await expectSqlRejected(
        "INSERT INTO transactions (id, type, status, amount_paise, occurred_on, account_id, category_id, source, created_at, updated_at) "
        "VALUES ('bad_fk_cat', 'expense', 'confirmed', 1000, '2026-12-18', ?, 'no_such_cat', 'manual', '2026-12-18T00:00:00Z', '2026-12-18T00:00:00Z')",
        [upiId],
      );
    });

    test(
      'EXPLAIN QUERY PLAN confirms month and category queries use indexes',
      () async {
        final dbFile = File(p.join(tempDir.path, 'explain.sqlite'));
        final opened = await openEncryptedKoshyaDatabaseAtFile(
          dbFile: dbFile,
          keyStore: _InMemoryKeyStore(),
        );
        addTearDown(opened.repositories.dispose);
        final db = opened.database;

        final monthPlan = await db
            .customSelect(
              "EXPLAIN QUERY PLAN SELECT * FROM transactions "
              "WHERE deleted_at IS NULL AND occurred_on BETWEEN '2026-12-01' AND '2026-12-31' "
              "ORDER BY occurred_on DESC, occurred_time DESC, created_at DESC, id DESC",
            )
            .get();
        final monthDetails = monthPlan
            .map((r) => r.read<String>('detail'))
            .join(' | ');
        // ignore: avoid_print
        print('EXPLAIN month query: $monthDetails');
        expect(monthDetails, contains('USING INDEX'));
        expect(monthDetails.contains('SCAN transactions'), isFalse);

        final catPlan = await db
            .customSelect(
              "EXPLAIN QUERY PLAN SELECT * FROM transactions "
              "WHERE deleted_at IS NULL AND category_id = 'cat_1' "
              "ORDER BY occurred_on DESC",
            )
            .get();
        final catDetails = catPlan
            .map((r) => r.read<String>('detail'))
            .join(' | ');
        // ignore: avoid_print
        print('EXPLAIN category query: $catDetails');
        expect(catDetails, contains('USING INDEX'));
        expect(catDetails.contains('SCAN transactions'), isFalse);
      },
    );

    test('pre-migration safety copy helper copies exact file bytes before upgrades', () async {
      final dbFile = File(p.join(tempDir.path, 'koshya.sqlite'));
      final originalBytes = List<int>.generate(64, (i) => i * 3 & 0xff);
      dbFile.writeAsBytesSync(originalBytes);

      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 18, 15, 30, 45),
        today: LocalDate(2026, 12, 18),
      );
      final backupFile = await createPreMigrationSafetyCopy(
        dbFile: dbFile,
        fromVersion: 1,
        clock: clock,
      );
      expect(backupFile.existsSync(), isTrue);
      expect(p.basename(backupFile.path), startsWith('koshya.sqlite.v1.bak.'));
      expect(backupFile.readAsBytesSync(), equals(originalBytes));
      expect(dbFile.readAsBytesSync(), equals(originalBytes));
    });

    test('schemas/drift_schema_v1.json matches live KoshyaDatabase schema definitions', () async {
      final dbFile = File(p.join(tempDir.path, 'schema_check.sqlite'));
      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: _InMemoryKeyStore(),
      );
      addTearDown(opened.repositories.dispose);
      final db = opened.database;

      final dumpFile = File('schemas/drift_schema_v${db.schemaVersion}.json');
      expect(
        dumpFile.existsSync(),
        isTrue,
        reason: 'Missing schema dump for schemaVersion=${db.schemaVersion}',
      );

      final decoded =
          jsonDecode(dumpFile.readAsStringSync()) as Map<String, dynamic>;
      final entities = (decoded['entities'] as List)
          .cast<Map<String, dynamic>>();

      final dumpedTables = <String, List<String>>{};
      final dumpedIndexes = <String>{};
      for (final entity in entities) {
        final type = entity['type'] as String;
        final data = entity['data'] as Map<String, dynamic>;
        if (type == 'table') {
          final tableName = data['name'] as String;
          final cols = (data['columns'] as List)
              .cast<Map<String, dynamic>>()
              .map((c) => '${c['name']}:${c['moor_type']}:${c['nullable']}')
              .toList();
          dumpedTables[tableName] = cols;
        } else if (type == 'index') {
          dumpedIndexes.add(data['name'] as String);
        }
      }

      // Verify live database table names and columns match dumped JSON exactly.
      final liveTablesRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
          )
          .get();
      final liveTableNames = liveTablesRows
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(liveTableNames, equals(dumpedTables.keys.toSet()));

      for (final entry in dumpedTables.entries) {
        final infoRows = await db
            .customSelect('PRAGMA table_info(${entry.key});')
            .get();
        final liveColNames = infoRows
            .map((r) => r.read<String>('name'))
            .toSet();
        final dumpedColNames = entry.value
            .map((spec) => spec.split(':').first)
            .toSet();
        expect(
          liveColNames,
          equals(dumpedColNames),
          reason:
              'Columns on ${entry.key} changed without updating schema dump!',
        );
      }

      final liveIndexRows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_autoindex_%'",
          )
          .get();
      final liveIndexNames = liveIndexRows
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(liveIndexNames, equals(dumpedIndexes));
    });

    test('20,000 transaction performance sanity & debug filename safety guard', () async {
      final prodFile = File(p.join(tempDir.path, kReleaseDatabaseFileName));
      prodFile.writeAsBytesSync(const [1, 2, 3]);
      await expectLater(
        () => deleteDebugDatabaseFiles(prodFile),
        throwsStateError,
      );

      final debugDbFile = File(p.join(tempDir.path, kDebugDatabaseFileName));
      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: debugDbFile,
        keyStore: _InMemoryKeyStore(),
        clock: FixedClock(
          utcNow: DateTime.utc(2026, 12, 18, 12),
          today: LocalDate(2026, 12, 18),
        ),
      );
      addTearDown(opened.repositories.dispose);
      final accounts = await opened.repositories.accounts.watchAccounts().first;

      await expectLater(
        () => insertBulkTestRows(
          db: opened.database,
          databasePath: prodFile.path,
          account: accounts.first,
          count: 10,
        ),
        throwsStateError,
      );

      final insertMs = await insertBulkTestRows(
        db: opened.database,
        databasePath: debugDbFile.path,
        account: accounts.first,
        count: 20000,
      );

      final recentSw = Stopwatch()..start();
      final recent20 = await opened.repositories.transactions
          .watchRecent(limit: 20)
          .first;
      recentSw.stop();
      expect(recent20, hasLength(20));

      final monthSw = Stopwatch()..start();
      final decRows = await opened.repositories.transactions
          .watchTransactions(TransactionQueryFilter(month: YearMonth(2026, 12)))
          .first;
      monthSw.stop();
      expect(decRows, isNotEmpty);

      final activitySw = Stopwatch()..start();
      final activityPage = await opened.repositories.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.spent,
              dateRange: DateRange(
                start: LocalDate(2026, 11, 1),
                end: LocalDate(2026, 12, 31),
              ),
            ),
            limit: 50,
          )
          .first;
      activitySw.stop();
      expect(activityPage.items, hasLength(50));
      expect(activityPage.hasMore, isTrue);

      final activityPlan = await opened.database
          .customSelect(
            'EXPLAIN QUERY PLAN SELECT * FROM transactions '
            'WHERE deleted_at IS NULL '
            'ORDER BY occurred_on DESC, occurred_time DESC NULLS LAST, '
            'created_at DESC, id DESC LIMIT 51',
          )
          .get();
      final activityPlanText = activityPlan
          .map((r) => r.read<String>('detail'))
          .join(' | ');

      // ignore: avoid_print
      print(
        '20,000 rows perf (Windows encrypted sqlite3mc): '
        'insert=${insertMs}ms, '
        'watchRecent(20)=${recentSw.elapsedMilliseconds}ms, '
        'monthQuery(${decRows.length} rows)=${monthSw.elapsedMilliseconds}ms, '
        'watchActivity(50 filtered)=${activitySw.elapsedMilliseconds}ms, '
        'plan="$activityPlanText"',
      );
    });

    testWidgets(
      'DatabaseErrorApp shows Cannot open your data with zero destructive buttons',
      (tester) async {
        await tester.pumpWidget(const DatabaseErrorApp());
        await tester.pumpAndSettle();

        expect(find.text('Cannot open your data'), findsOneWidget);
        expect(find.textContaining('left untouched'), findsOneWidget);
        expect(find.textContaining('Reset'), findsNothing);
        expect(find.textContaining('Wipe'), findsNothing);
        expect(find.textContaining('Delete'), findsNothing);
      },
    );

    testWidgets(
      'DatabaseCheckScreen exercises Add sample expense via Drift TransactionRepository',
      (tester) async {
        final dbFile = File(p.join(tempDir.path, kDebugDatabaseFileName));
        final hexKey = generateDatabaseHexKey256();
        final db = KoshyaDatabase(
          NativeDatabase(
            dbFile,
            setup: (rawDb) => configureEncryptedSqlite(rawDb, hexKey),
          ),
          databaseFile: dbFile,
        );
        final repos = createDriftRepositories(db);
        await tester.runAsync(() => repos.accounts.watchAccounts().first);

        try {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                accountRepositoryProvider.overrideWithValue(repos.accounts),
                categoryRepositoryProvider.overrideWithValue(repos.categories),
                transactionRepositoryProvider.overrideWithValue(
                  repos.transactions,
                ),
                keywordHintRepositoryProvider.overrideWithValue(
                  repos.keywordHints,
                ),
                databaseStatusProvider.overrideWithValue(
                  DatabaseStatusInfo(
                    openElapsedMs: 12,
                    activeCipher: kKoshyaCipherName,
                    databasePath: dbFile.path,
                  ),
                ),
              ],
              child: MaterialApp(
                theme: KoshyaTheme.light,
                home: DatabaseCheckScreen(
                  database: db,
                  onResetDebugDatabase: () async {},
                ),
              ),
            ),
          );

          Future<void> pumpUntilFound(Finder finder) async {
            for (var i = 0; i < 20; i++) {
              await tester.pump();
              if (finder.evaluate().isNotEmpty) return;
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 20)),
              );
            }
          }

          await pumpUntilFound(
            find.text('Counts: 0 transactions · 0 categories · 2 accounts'),
          );

          expect(find.text('File: koshya_debug.sqlite'), findsOneWidget);
          expect(
            find.text('Counts: 0 transactions · 0 categories · 2 accounts'),
            findsOneWidget,
          );

          await tester.tap(find.text('Add sample expense'));
          await pumpUntilFound(find.text('Masala chai & snack #1'));
          await pumpUntilFound(
            find.text('Counts: 1 transactions · 1 categories · 2 accounts'),
          );

          expect(find.text('Masala chai & snack #1'), findsOneWidget);
          expect(
            find.text('Counts: 1 transactions · 1 categories · 2 accounts'),
            findsOneWidget,
          );
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 1));
          await tester.runAsync(repos.dispose);
        }
      },
    );

    test('boundary check: main_preview, repositories, and debug guards remain isolated', () {
      final preview = File('lib/main_preview.dart').readAsStringSync();
      expect(preview.contains('lib/data/drift'), isFalse);
      expect(preview.contains('package:koshya/data/drift'), isFalse);
      expect(preview.contains('package:drift'), isFalse);
      final devImports = RegExp(r'''package:koshya/dev/([^\s;'"]+)''')
          .allMatches(preview)
          .map((m) => m.group(1)!)
          .toList();
      for (final rel in devImports) {
        expect(
          rel.startsWith('shared/'),
          isTrue,
          reason:
              'main_preview.dart may only import pure tools in lib/dev/shared/',
        );
      }

      final mainSrc = File('lib/main.dart').readAsStringSync();
      expect(mainSrc.contains('kDebugMode ? _buildDebugTools'), isTrue);
      expect(mainSrc.contains('DatabaseCheckScreen'), isTrue);
      expect(kDebugMode, isTrue);

      final txRepoSrc = File('lib/data/drift/drift_transaction_repository.dart')
          .readAsStringSync();
      expect(txRepoSrc.toLowerCase().contains('harddelete'), isFalse);
    });
  });
}
