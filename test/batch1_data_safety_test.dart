import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/platform/secure_app_lock_store.dart';
import 'package:koshya/data/repositories/app_lock_repository.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/app_lock/app_lock.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/app_lock/app_lock_controller.dart';
import 'package:koshya/features/backup/backup_sheets.dart';
import 'package:koshya/features/review/review_screen.dart';
import 'package:koshya/features/transactions/transaction_detail_screen.dart';
import 'package:koshya/main.dart' show AppLockErrorApp;
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sq;

import 'test_helpers.dart';

const MethodChannel _secureStorageChannel = MethodChannel(
  'plugins.it_nomads.com/flutter_secure_storage',
);

class _FakeKeyStore implements DatabaseKeyStore {
  _FakeKeyStore({this.value, this.throwOnRead});

  String? value;
  Object? throwOnRead;
  int readCount = 0;
  int writeCount = 0;

  @override
  Future<String?> readKey() async {
    readCount++;
    if (throwOnRead != null) throw throwOnRead!;
    return value;
  }

  @override
  Future<void> writeKey(String hexKey) async {
    writeCount++;
    value = hexKey;
  }
}

class _ThrowingAppLockStore implements AppLockStore {
  _ThrowingAppLockStore({this.config = AppLockConfig.disabled});

  AppLockConfig config;
  Object? throwOnSaveAttempts;

  @override
  Future<AppLockConfig> loadConfig() async => config;

  @override
  Future<void> saveConfig(AppLockConfig config) async {
    this.config = config;
  }

  @override
  Future<void> clearConfig() async {
    config = AppLockConfig.disabled;
  }

  @override
  Future<AppLockAttemptState> loadAttempts() async => AppLockAttemptState.clean;

  @override
  Future<void> saveAttempts(AppLockAttemptState attempts) async {
    if (throwOnSaveAttempts != null) throw throwOnSaveAttempts!;
  }
}

class _WriteFailingTransactionRepo implements TransactionRepository {
  _WriteFailingTransactionRepo(this._delegate, this._error);

  final TransactionRepository _delegate;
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
  Future<TransactionActionResult> softDelete(String id) async {
    throw _error;
  }

  @override
  Future<TransactionActionResult> markVoided(String id) async {
    throw _error;
  }

  @override
  Future<TransactionActionResult> unmarkVoided(String id) async {
    throw _error;
  }

  @override
  Future<TransactionActionResult> undoDelete(String id) =>
      _delegate.undoDelete(id);

  @override
  Future<Transaction?> getById(String id, {bool includeDeleted = false}) =>
      _delegate.getById(id, includeDeleted: includeDeleted);

  @override
  Stream<List<Transaction>> watchRecent({int limit = 10}) =>
      _delegate.watchRecent(limit: limit);

  @override
  Stream<List<Transaction>> watchTransactions([
    TransactionQueryFilter filter = const TransactionQueryFilter(),
  ]) => _delegate.watchTransactions(filter);

  @override
  Stream<ActivityPage> watchActivity(
    ActivityQuery query, {
    required int limit,
  }) => _delegate.watchActivity(query, limit: limit);
}

class _FakeBackupFilePicker implements BackupFilePicker {
  _FakeBackupFilePicker(this.bytes);

  final Uint8List bytes;

  @override
  Future<Uint8List?> pickEncryptedFile() async => bytes;

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async => true;
}

class _ControlledBackupService implements BackupService {
  _ControlledBackupService({required this.prepared, required this.onApply});

  final PreparedRestore prepared;
  final Future<BackupOperationResult<void>> Function() onApply;
  int applyCalls = 0;

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) async => throw UnimplementedError();

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async => BackupOperationSuccess(prepared);

  @override
  Future<BackupOperationResult<void>> applyRestore(PreparedRestore prepared) {
    applyCalls++;
    return onApply();
  }
}

BackupPayload _minimalPayload(Clock clock) {
  final now = clock.nowUtc();
  final today = clock.today();
  return BackupPayload(
    formatVersion: kCurrentBackupFormatVersion,
    appSchemaVersion: kCurrentBackupSchemaVersion,
    exportedAt: now,
    prefs: const BackupPrefs(profileName: 'Test', onboardingCompleted: true),
    accounts: [
      Account(
        id: 'acc-upi',
        name: 'UPI',
        kind: AccountKind.upi,
        openingBalance: Money.zero,
      ),
    ],
    categories: const [],
    transactions: [
      Transaction(
        id: 'tx-1',
        type: TransactionType.expense,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(250),
        occurredOn: today,
        accountId: 'acc-upi',
        note: 'Backup entry',
        source: TransactionSource.manual,
        createdAt: now,
        updatedAt: now,
      ),
    ],
    keywordHints: const [],
    pendingDetections: const [],
  );
}

PreparedRestore _minimalPreparedRestore(Clock clock) {
  final payload = _minimalPayload(clock);
  return PreparedRestore(
    payload: payload,
    summary: BackupSummary(
      formatVersion: kCurrentBackupFormatVersion,
      exportedAt: payload.exportedAt,
      accountCount: 1,
      categoryCount: 0,
      transactionCount: 1,
      activeTransactionCount: 1,
      deletedTransactionCount: 0,
      voidedTransactionCount: 0,
      keywordHintCount: 0,
      pendingDetectionCount: 0,
      earliestDate: clock.today(),
      latestDate: clock.today(),
    ),
    elapsedMs: 12,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SEC-1: FlutterSecureStorage resetOnError disabled without changing namespace', () {
    test('SecureDatabaseKeyStore and SecureAppLockStore send resetOnError=false and keep defaults', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_secureStorageChannel, (call) async {
            calls.add(call);
            return null;
          });
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(_secureStorageChannel, null);
      });

      final keyStore = SecureDatabaseKeyStore();
      await keyStore.readKey();
      expect(calls, hasLength(1));
      final dbArgs = Map<String, Object?>.from(calls.last.arguments as Map);
      final dbOpts = Map<String, Object?>.from(dbArgs['options'] as Map);
      expect(dbArgs['key'], SecureDatabaseKeyStore.storageKey);
      expect(dbOpts['resetOnError'], 'false');
      expect(dbOpts['storageNamespace'], '');
      expect(dbOpts['preferencesKeyPrefix'], '');
      expect(
        dbOpts['keyCipherAlgorithm'],
        'RSA_ECB_OAEPwithSHA_256andMGF1Padding',
      );
      expect(dbOpts['storageCipherAlgorithm'], 'AES_GCM_NoPadding');

      final lockStore = SecureAppLockStore();
      await lockStore.loadConfig();
      expect(calls, hasLength(2));
      final lockArgs = Map<String, Object?>.from(calls.last.arguments as Map);
      final lockOpts = Map<String, Object?>.from(lockArgs['options'] as Map);
      expect(lockArgs['key'], SecureAppLockStore.configStorageKey);
      expect(lockOpts['resetOnError'], 'false');
      expect(lockOpts['storageNamespace'], '');
      expect(lockOpts['preferencesKeyPrefix'], '');
      expect(
        lockOpts['keyCipherAlgorithm'],
        'RSA_ECB_OAEPwithSHA_256andMGF1Padding',
      );
      expect(lockOpts['storageCipherAlgorithm'], 'AES_GCM_NoPadding');
    });
  });

  group('SEC-2: SecureAppLockStore fails closed on read or parse errors', () {
    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_secureStorageChannel, null);
    });

    test('loadConfig and loadAttempts throw on PlatformException without deleting or writing', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final methods = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_secureStorageChannel, (call) async {
            methods.add(call.method);
            throw PlatformException(code: 'KEYSTORE_ERROR', message: 'boom');
          });

      final store = SecureAppLockStore();
      await expectLater(store.loadConfig(), throwsA(isA<Exception>()));
      await expectLater(store.loadAttempts(), throwsA(isA<Exception>()));
      expect(methods, everyElement('read'));
    });

    test('loadConfig and loadAttempts throw on malformed JSON or invalid enabled payload', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final values = <String, String>{};
      final methods = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_secureStorageChannel, (call) async {
            methods.add(call.method);
            final args = call.arguments as Map;
            return values[args['key'] as String];
          });

      final store = SecureAppLockStore();
      for (final bad in [
        '{not-json',
        '[1,2,3]',
        jsonEncode({'enabled': true}),
        jsonEncode({'enabled': 'yes'}),
      ]) {
        values[SecureAppLockStore.configStorageKey] = bad;
        await expectLater(
          store.loadConfig(),
          throwsA(isA<Exception>()),
          reason: 'Bad config should fail closed: $bad',
        );
      }

      for (final bad in [
        '{not-json',
        '[]',
        jsonEncode({'failed_attempts': 'five'}),
        jsonEncode({'failed_attempts': 1, 'locked_until_utc_ms': 'soon'}),
      ]) {
        values[SecureAppLockStore.attemptsStorageKey] = bad;
        await expectLater(
          store.loadAttempts(),
          throwsA(isA<Exception>()),
          reason: 'Bad attempts should fail closed: $bad',
        );
      }

      expect(methods, everyElement('read'));
    });

    testWidgets(
      'AppLockErrorApp fails closed with Retry and no wipe controls',
      (tester) async {
        var retryCount = 0;
        await tester.pumpWidget(
          AppLockErrorApp(
            message: 'Could not read app lock settings safely.',
            onRetry: () async {
              retryCount++;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('App lock unavailable'), findsOneWidget);
        expect(find.textContaining('left untouched'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.textContaining('Reset'), findsNothing);
        expect(find.textContaining('Delete'), findsNothing);

        await tester.tap(find.text('Retry'));
        await tester.pump();
        expect(retryCount, 1);
      },
    );
  });

  group(
    'REL-1: swapEncryptedDatabaseAtomically checkpoint & reopen safety',
    () {
      test(
        'aborts swap and keeps WAL commits intact when wal_checkpoint is busy',
        () async {
          final tempDir = Directory.systemTemp.createTempSync(
            'koshya_rel1_busy_',
          );
          addTearDown(() => tempDir.deleteSync(recursive: true));
          final dbFile = File(p.join(tempDir.path, 'live.sqlite'));
          final stagingFile = File(p.join(tempDir.path, 'staging.sqlite'));
          final keyStore = _FakeKeyStore(value: generateDatabaseHexKey256());
          final prefsRepo = InMemoryAppPrefsRepository();
          final clock = FixedClock(
            utcNow: DateTime.utc(2026, 12, 25, 10, 0),
            today: LocalDate(2026, 12, 25),
          );

          final opened = await openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: keyStore,
            clock: clock,
          );
          await opened.database.customStatement('PRAGMA journal_mode = WAL;');
          final accounts = await opened.repositories.accounts.ensureDefaults();
          final upi = accounts.first;
          await opened.repositories.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(100),
              occurredOn: clock.today(),
              accountId: upi.id,
              note: 'Marker A',
            ),
          );

          // Hold an active SQLite read snapshot so wal_checkpoint(TRUNCATE)
          // returns busy=1 instead of truncating newer WAL frames.
          final reader = sq.sqlite3.open(dbFile.path);
          configureEncryptedSqlite(
            reader,
            keyStore.value!,
            cipher: kKoshyaCipherName,
          );
          reader.execute('BEGIN;');
          reader.select('SELECT count(*) FROM account;');

          await opened.repositories.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(200),
              occurredOn: clock.today(),
              accountId: upi.id,
              note: 'Marker B in WAL',
            ),
          );

          // Create a separate valid staging DB file to swap in.
          final stagingRaw = sq.sqlite3.open(stagingFile.path);
          configureEncryptedSqlite(
            stagingRaw,
            keyStore.value!,
            cipher: kKoshyaCipherName,
          );
          stagingRaw.execute('CREATE TABLE marker (id INTEGER PRIMARY KEY);');
          stagingRaw.close();

          try {
            final cp = await opened.database
                .customSelect('PRAGMA wal_checkpoint(TRUNCATE);')
                .getSingle();
            expect(cp.data['busy'], 1);

            final swapped = await swapEncryptedDatabaseAtomically(
              currentDb: opened,
              stagingFile: stagingFile,
              keyStore: keyStore,
              prefsRepo: prefsRepo,
              restoredPrefs: const BackupPrefs(
                profileName: 'Replaced',
                onboardingCompleted: true,
              ),
              clock: clock,
            );
            expect(swapped.result, isA<BackupOperationFailure<void>>());
            // Must abort BEFORE disposing currentDb or deleting WAL sidecars.
            expect(swapped.opened, same(opened));
            await opened.database
                .customSelect('SELECT count(*) FROM account;')
                .getSingle();
            expect(await File('${dbFile.path}-wal').exists(), isTrue);
            if (swapped.opened != null && swapped.opened != opened) {
              await swapped.opened!.repositories.dispose();
            }
          } finally {
            reader.execute('ROLLBACK;');
            reader.close();
            await opened.repositories.dispose();
          }

          // Verify BOTH Marker A and Marker B still exist in the live DB + WAL.
          final checkDb = await openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: keyStore,
            clock: clock,
          );
          addTearDown(checkDb.repositories.dispose);
          final notes =
              (await checkDb.repositories.transactions
                      .watchTransactions()
                      .first)
                  .map((t) => t.note)
                  .toSet();
          expect(notes, containsAll(<String>['Marker A', 'Marker B in WAL']));
        },
      );

      test(
        'returns failure instead of throwing uncaught when reopenOld fails',
        () async {
          final tempDir = Directory.systemTemp.createTempSync(
            'koshya_rel1_reopen_',
          );
          addTearDown(() => tempDir.deleteSync(recursive: true));
          final dbFile = File(p.join(tempDir.path, 'live.sqlite'));
          final missingStaging = File(
            p.join(tempDir.path, 'does_not_exist.sqlite'),
          );
          final keyStore = _FakeKeyStore(value: generateDatabaseHexKey256());
          final prefsRepo = InMemoryAppPrefsRepository();
          final clock = FixedClock(
            utcNow: DateTime.utc(2026, 12, 25, 10, 0),
            today: LocalDate(2026, 12, 25),
          );

          final opened = await openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: keyStore,
            clock: clock,
          );
          // Force reopenOld() to fail after staging rename throws.
          keyStore.throwOnRead = StateError('Keystore offline');

          final swapped = await swapEncryptedDatabaseAtomically(
            currentDb: opened,
            stagingFile: missingStaging,
            keyStore: keyStore,
            prefsRepo: prefsRepo,
            restoredPrefs: const BackupPrefs(
              profileName: 'Test',
              onboardingCompleted: true,
            ),
            clock: clock,
          );
          expect(swapped.result, isA<BackupOperationFailure<void>>());
          expect(await dbFile.exists(), isTrue);
        },
      );

      test(
        'BUG-8: cleanup error deleting .pre_restore.bak after successful restore does not roll back',
        () async {
          final tempDir = Directory.systemTemp.createTempSync(
            'koshya_bug8_cleanup_',
          );
          addTearDown(() => tempDir.deleteSync(recursive: true));
          final dbFile = File(p.join(tempDir.path, 'live.sqlite'));
          final stagingFile = File(p.join(tempDir.path, 'staging.sqlite'));
          final keyStore = _FakeKeyStore(value: generateDatabaseHexKey256());
          final prefsRepo = InMemoryAppPrefsRepository();
          final clock = FixedClock(
            utcNow: DateTime.utc(2026, 12, 26, 10, 0),
            today: LocalDate(2026, 12, 26),
          );

          final liveDb = await openEncryptedKoshyaDatabaseAtFile(
            dbFile: dbFile,
            keyStore: keyStore,
            clock: clock,
          );
          final liveAccs = await liveDb.repositories.accounts.ensureDefaults();
          await liveDb.repositories.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(100),
              occurredOn: clock.today(),
              accountId: liveAccs.first.id,
              note: 'OLD DB ROW',
            ),
          );

          final stagingDb = await openEncryptedKoshyaDatabaseAtFile(
            dbFile: stagingFile,
            keyStore: keyStore,
            clock: clock,
          );
          final stagingAccs = await stagingDb.repositories.accounts
              .ensureDefaults();
          await stagingDb.repositories.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(999),
              occurredOn: clock.today(),
              accountId: stagingAccs.first.id,
              note: 'RESTORED ROW',
            ),
          );
          await stagingDb.repositories.dispose();

          var deleteCalls = 0;
          final swapped = await swapEncryptedDatabaseAtomically(
            currentDb: liveDb,
            stagingFile: stagingFile,
            keyStore: keyStore,
            prefsRepo: prefsRepo,
            restoredPrefs: const BackupPrefs(
              profileName: 'Restored',
              onboardingCompleted: true,
            ),
            clock: clock,
            deleteBackupFileForTesting: (_) async {
              deleteCalls++;
              throw const FileSystemException('Simulated cleanup IO lock');
            },
          );
          if (swapped.opened != null) {
            addTearDown(swapped.opened!.repositories.dispose);
          }

          expect(deleteCalls, greaterThan(0));
          expect(swapped.result, isA<BackupOperationSuccess<void>>());
          expect(swapped.opened, isNotNull);
          final notes =
              (await swapped.opened!.repositories.transactions
                      .watchTransactions()
                      .first)
                  .map((t) => t.note)
                  .toSet();
          expect(notes, contains('RESTORED ROW'));
        },
      );
    },
  );

  group('REL-2: recoverFromUnreadableDatabase never overwrites key on error or malformed value', () {
    test(
      'aborts without writing key or moving dbFile when readKey throws',
      () async {
        final tempDir = Directory.systemTemp.createTempSync(
          'koshya_rel2_throw_',
        );
        addTearDown(() => tempDir.deleteSync(recursive: true));
        final dbFile = File(p.join(tempDir.path, 'koshya.sqlite'));
        await dbFile.writeAsBytes(List<int>.filled(64, 0xCC));
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final keyStore = _FakeKeyStore(
          throwOnRead: StateError('Transient Keystore failure'),
        );

        final recovery = await recoverFromUnreadableDatabase(
          dbFile: dbFile,
          prepared: _minimalPreparedRestore(clock),
          keyStore: keyStore,
          prefsRepo: InMemoryAppPrefsRepository(),
          clock: clock,
        );
        if (recovery.opened != null) {
          addTearDown(recovery.opened!.repositories.dispose);
        }
        expect(recovery.opened, isNull);
        expect(recovery.result, isA<BackupOperationFailure<void>>());
        expect(keyStore.writeCount, 0);
        expect(await dbFile.exists(), isTrue);
        expect(await dbFile.readAsBytes(), List<int>.filled(64, 0xCC));
      },
    );

    test('aborts without overwriting key when readKey returns malformed non-null value', () async {
      final tempDir = Directory.systemTemp.createTempSync(
        'koshya_rel2_badkey_',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final dbFile = File(p.join(tempDir.path, 'koshya.sqlite'));
      await dbFile.writeAsBytes(List<int>.filled(64, 0xDD));
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 25, 10, 0),
        today: LocalDate(2026, 12, 25),
      );
      final keyStore = _FakeKeyStore(value: 'corrupted-not-hex');

      final recovery = await recoverFromUnreadableDatabase(
        dbFile: dbFile,
        prepared: _minimalPreparedRestore(clock),
        keyStore: keyStore,
        prefsRepo: InMemoryAppPrefsRepository(),
        clock: clock,
      );
      if (recovery.opened != null) {
        addTearDown(recovery.opened!.repositories.dispose);
      }
      expect(recovery.opened, isNull);
      expect(recovery.result, isA<BackupOperationFailure<void>>());
      expect(keyStore.writeCount, 0);
      expect(await dbFile.exists(), isTrue);
    });

    test('populateAndVerifyStagingDb rejects row-count mismatch and cleans staging', () async {
      final tempDir = Directory.systemTemp.createTempSync('koshya_rel2_count_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final stagingFile = File(p.join(tempDir.path, 'staging.sqlite'));
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 25, 10, 0),
        today: LocalDate(2026, 12, 25),
      );

      final result = await populateAndVerifyStagingDb(
        stagingFile: stagingFile,
        hexKey: generateDatabaseHexKey256(),
        payload: _minimalPayload(clock),
        clock: clock,
        beforeVerifyForTesting: (db) async {
          await db.delete(db.transactions).go();
        },
      );
      expect(result, isA<BackupOperationFailure<void>>());
      final fail = result as BackupOperationFailure<void>;
      expect(fail.kind, BackupErrorKind.integrityCheckFailed);
      expect(fail.message, contains('counts do not match'));
      expect(await stagingFile.exists(), isFalse);
    });
  });

  group('ERR-1: write errors handled gracefully across Detail, Review, Restore, and AppLock', () {
    testWidgets(
      'TransactionDetailScreen catches softDelete and markVoided errors',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final repos = await createInMemoryRepositories(clock: clock);
        addTearDown(repos.dispose);
        final upi = (await repos.accounts.ensureDefaults()).first;
        final saved = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(300),
            occurredOn: clock.today(),
            accountId: upi.id,
            note: 'Coffee',
          ),
        );
        final txId = (saved as SaveTransactionSuccess).transaction.id;
        final failingRepo = _WriteFailingTransactionRepo(
          repos.transactions,
          StateError('SqliteException(13): database or disk is full'),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              accountRepositoryProvider.overrideWithValue(repos.accounts),
              categoryRepositoryProvider.overrideWithValue(repos.categories),
              transactionRepositoryProvider.overrideWithValue(failingRepo),
              keywordHintRepositoryProvider.overrideWithValue(
                repos.keywordHints,
              ),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: TransactionDetailScreen(transactionId: txId),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Storage is full'), findsOneWidget);

        KToast.dismissImmediately();
        await tester.pump();
        await tester.tap(find.text('Mark as failed / reversed'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Storage is full'), findsOneWidget);
        KToast.dismissImmediately();
      },
    );

    testWidgets('ReviewScreen catches saveTransaction error and keeps item', (
      tester,
    ) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 25, 10, 0),
        today: LocalDate(2026, 12, 25),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final failingRepo = _WriteFailingTransactionRepo(
        repos.transactions,
        StateError('SqliteException(13): database or disk is full'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(failingRepo),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
            initialPendingReviewItemsProvider.overrideWithValue(const [
              ReviewPreviewItem(
                id: 1,
                title: 'Tea stall',
                amountPaise: 2000,
                sourceLabel: 'SMS',
                suggestedCategory: 'Food & Dining',
              ),
            ]),
          ],
          child: const MaterialApp(home: Scaffold(body: ReviewScreen())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Tea stall'), findsOneWidget);
      expect(find.textContaining('Storage is full'), findsOneWidget);
      KToast.dismissImmediately();
    });

    testWidgets(
      'showRestoreBackupFlow catches applyRestore error and blocks double tap',
      (tester) async {
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final prepared = _minimalPreparedRestore(clock);
        final headerJson = utf8.encode(
          jsonEncode({
            'format_version': kCurrentBackupFormatVersion,
            'kdf': 'argon2id',
            'kdf_memory_kib': 128,
            'kdf_iterations': 1,
            'kdf_parallelism': 1,
            'salt_b64': base64Encode(List<int>.filled(16, 1)),
            'cipher': 'aes-256-gcm',
            'nonce_b64': base64Encode(List<int>.filled(12, 2)),
          }),
        );
        final lenBytes = ByteData(4)
          ..setUint32(0, headerJson.length, Endian.big);
        final envelope = Uint8List.fromList([
          ...kBackupMagicBytes,
          ...lenBytes.buffer.asUint8List(),
          ...headerJson,
          ...List<int>.filled(32, 3),
        ]);
        final completer = Completer<BackupOperationResult<void>>();
        final backupSvc = _ControlledBackupService(
          prepared: prepared,
          onApply: () => completer.future,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
              clockProvider.overrideWithValue(clock),
              backupFilePickerProvider.overrideWithValue(
                _FakeBackupFilePicker(envelope),
              ),
              backupServiceProvider.overrideWithValue(backupSvc),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => Center(
                    child: KButton(
                      label: 'Open restore',
                      onPressed: () =>
                          unawaited(showRestoreBackupFlow(context, ref)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open restore'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'correct horse battery');
        await tester.tap(find.text('Verify backup'));
        await tester.pumpAndSettle();

        expect(find.text('Replace & restore'), findsOneWidget);
        await tester.tap(find.text('Replace & restore'));
        await tester.pump();
        // Busy state disables the button and prevents a second applyRestore call.
        expect(find.text('Restoring...'), findsOneWidget);
        await tester.tap(find.text('Restoring...'), warnIfMissed: false);
        await tester.pump();
        expect(backupSvc.applyCalls, 1);

        completer.completeError(StateError('disk full'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('Restore failed'), findsOneWidget);
        KToast.dismissImmediately();
      },
    );

    test(
      'AppLockController.verifyPin handles saveAttempts error and fails closed',
      () async {
        final config = await hashAppLockPin(
          pin: '135790',
          biometricEnabled: false,
          memoryKib: 128,
          iterations: 1,
          runInIsolate: false,
        );
        final store = _ThrowingAppLockStore(config: config)
          ..throwOnSaveAttempts = PlatformException(
            code: 'IO',
            message: 'disk full',
          );
        final clock = FixedClock(
          utcNow: DateTime.utc(2026, 12, 25, 10, 0),
          today: LocalDate(2026, 12, 25),
        );
        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            appLockStoreProvider.overrideWithValue(store),
            initialAppLockSnapshotProvider.overrideWithValue(
              AppLockStartupSnapshot(config: config),
            ),
          ],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(appLockControllerProvider.notifier)
          ..configureCryptoForTesting(runInIsolate: false);

        final wrongRes = await ctrl.verifyPin('000000', unlockOnSuccess: true);
        expect(wrongRes, isA<PinCheckFailure>());
        expect(container.read(appLockControllerProvider).isVerifying, isFalse);
        expect(container.read(appLockControllerProvider).isLocked, isTrue);

        final rightRes = await ctrl.verifyPin('135790', unlockOnSuccess: true);
        expect(rightRes, isA<PinCheckFailure>());
        expect(container.read(appLockControllerProvider).isVerifying, isFalse);
        expect(container.read(appLockControllerProvider).isLocked, isTrue);
      },
    );
  });
}
