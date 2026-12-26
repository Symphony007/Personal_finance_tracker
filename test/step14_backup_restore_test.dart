import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/local/file_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_backup_service.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/app_prefs.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/more/more_screen.dart';
import 'package:koshya/features/onboarding/onboarding_screens.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

class _InMemoryKeyStore implements DatabaseKeyStore {
  String? value;

  @override
  Future<String?> readKey() async => value;

  @override
  Future<void> writeKey(String hexKey) async => value = hexKey;
}

Future<void> _seedRichDatabase(OpenedKoshyaDatabase opened) async {
  final repos = opened.repositories;
  final accounts = await repos.accounts.ensureDefaults();
  final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
  final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

  final octFood = await repos.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(1200),
      occurredOn: LocalDate(2026, 10, 12),
      occurredTime: LocalTime(19, 30),
      accountId: upi.id,
      note: 'Dinner at restaurant',
    ),
    newCategory: const NewCategoryInput(name: 'Food & Dining'),
  ) as SaveTransactionSuccess;

  await repos.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.refund,
      amount: Money.fromRupees(250, 50),
      occurredOn: LocalDate(2026, 11, 4),
      accountId: upi.id,
      refundOfId: octFood.transaction.id,
      note: 'Partial refund',
    ),
  );

  await repos.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(55000),
      occurredOn: LocalDate(2026, 11, 1),
      accountId: upi.id,
      note: 'Salary credit',
    ),
    newCategory: const NewCategoryInput(name: 'Salary'),
  );

  await repos.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.transfer,
      amount: Money.fromRupees(3000),
      occurredOn: LocalDate(2026, 11, 2),
      accountId: upi.id,
      toAccountId: cash.id,
      note: 'ATM withdrawal',
    ),
  );

  final voided = await repos.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(400),
      occurredOn: LocalDate(2026, 11, 5),
      accountId: upi.id,
      note: 'Failed UPI payment',
    ),
  ) as SaveTransactionSuccess;
  await repos.transactions.markVoided(voided.transaction.id);

  final deleted = await repos.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(199),
      occurredOn: LocalDate(2026, 11, 6),
      accountId: cash.id,
      note: 'Deleted entry',
    ),
  ) as SaveTransactionSuccess;
  await repos.transactions.softDelete(deleted.transaction.id);

  await opened.database
      .into(opened.database.pendingDetections)
      .insert(
        PendingDetectionsCompanion.insert(
          id: 'pend-1',
          amountPaise: 50000,
          direction: PendingDetectionDirection.debit.name,
          occurredOn: '2026-11-10',
          counterparty: 'Store',
          reference: 'REF-1',
          state: PendingDetectionState.pending.name,
        ),
      );
}

void main() {
  test('Full encrypted round trip preserves every row, link, soft-delete, voided, hints, prefs, and totals without exporting DB key', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final dir = Directory.systemTemp.createTempSync('koshya_backup_rt_');
    addTearDown(() => dir.deleteSync(recursive: true));

    final keyStore = _InMemoryKeyStore();
    final prefsRepo = FileAppPrefsRepository(
      directoryProvider: () async => dir,
    );
    await prefsRepo.applyRestoredPrefs(
      profileName: 'Deep',
      onboardingCompleted: true,
    );

    final srcDbFile = File(p.join(dir.path, 'koshya_src.sqlite'));
    var opened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: srcDbFile,
      keyStore: keyStore,
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );
    await _seedRichDatabase(opened);

    final beforeTxs = await opened.repositories.transactions
        .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
        .first;
    final beforeNov = computeMonthlySummary(
      transactions: beforeTxs,
      month: YearMonth(2026, 11),
      today: clock.today(),
    );
    final beforeHints = await opened.database
        .select(opened.database.keywordHints)
        .get();

    final service = DriftBackupService(
      databaseProvider: () => opened.database,
      databasePath: srcDbFile.path,
      keyStore: keyStore,
      prefsRepo: prefsRepo,
      clock: clock,
      onSwapDatabase: ({required stagingFile, required restoredPrefs}) async {
        final swapped = await swapEncryptedDatabaseAtomically(
          currentDb: opened,
          stagingFile: stagingFile,
          keyStore: keyStore,
          prefsRepo: prefsRepo,
          restoredPrefs: restoredPrefs,
          clock: clock,
        );
        opened = swapped.opened!;
        return swapped.result;
      },
    );

    // Export rejects < 8 char passphrase.
    final shortRes = await service.createEncryptedBackup(passphrase: '1234567');
    expect(shortRes, isA<BackupOperationFailure<ExportBackupArtifact>>());

    // Real Argon2id + AES-256-GCM export off the UI thread.
    final exportRes = await service.createEncryptedBackup(
      passphrase: 'correct horse battery staple',
    );
    expect(exportRes, isA<BackupOperationSuccess<ExportBackupArtifact>>());
    final artifact =
        (exportRes as BackupOperationSuccess<ExportBackupArtifact>).value;
    expect(artifact.fileName, 'Koshya-2026-11-14.koshya');
    // ignore: avoid_print
    print(
      'Argon2id (19 MiB, t=2, p=1) encrypt elapsed: ${artifact.elapsedMs} ms, '
      'size: ${artifact.bytes.length} bytes',
    );

    // Verify DB key is NOT anywhere in decrypted JSON plaintext.
    final rawDec = await decryptBackupBytes(
      fileBytes: artifact.bytes,
      passphrase: 'correct horse battery staple',
    );
    final jsonStr = utf8.decode(
      (rawDec as BackupOperationSuccess<Uint8List>).value,
    );
    expect(jsonStr.contains(keyStore.value!), isFalse);
    expect(jsonStr.contains('db_key'), isFalse);

    // Wipe prefs & add dummy data to prove restore REPLACES everything.
    await prefsRepo.saveProfileName('OverwriteMe');
    final accountsBeforeWipe = await opened.repositories.accounts
        .ensureDefaults();
    await opened.repositories.transactions.saveTransaction(
      TransactionDraft(
        type: TransactionType.expense,
        amount: Money.fromRupees(99999),
        occurredOn: LocalDate(2026, 11, 13),
        accountId: accountsBeforeWipe.first.id,
        note: 'Should vanish after restore',
      ),
    );

    final preparedRes = await service.prepareRestore(
      fileBytes: artifact.bytes,
      passphrase: 'correct horse battery staple',
    );
    expect(preparedRes, isA<BackupOperationSuccess<PreparedRestore>>());
    final prepared =
        (preparedRes as BackupOperationSuccess<PreparedRestore>).value;
    expect(prepared.summary.transactionCount, 6);
    expect(prepared.summary.deletedTransactionCount, 1);
    expect(prepared.summary.voidedTransactionCount, 1);
    expect(prepared.summary.earliestDate, LocalDate(2026, 10, 12));
    expect(prepared.summary.latestDate, LocalDate(2026, 11, 6));

    final restoreRes = await service.applyRestore(prepared);
    expect(restoreRes, isA<BackupOperationSuccess<void>>());

    final afterTxs = await opened.repositories.transactions
        .watchTransactions(const TransactionQueryFilter(includeDeleted: true))
        .first;
    final afterNov = computeMonthlySummary(
      transactions: afterTxs,
      month: YearMonth(2026, 11),
      today: clock.today(),
    );
    final afterHints = await opened.database
        .select(opened.database.keywordHints)
        .get();
    final afterPending = await opened.database
        .select(opened.database.pendingDetections)
        .get();
    final afterPrefs = await prefsRepo.load();

    expect(afterTxs.length, beforeTxs.length);
    expect(afterTxs.where((t) => t.isDeleted).length, 1);
    expect(afterTxs.where((t) => t.isVoided).length, 1);
    expect(
      afterTxs.any((t) => t.note == 'Should vanish after restore'),
      isFalse,
    );
    expect(afterNov.spentPaise, beforeNov.spentPaise);
    expect(afterNov.receivedPaise, beforeNov.receivedPaise);
    expect(afterNov.netPaise, beforeNov.netPaise);
    expect(afterNov.refundsPaise, beforeNov.refundsPaise);
    expect(afterHints.length, beforeHints.length);
    expect(afterPending.length, 1);
    expect(afterPrefs.profileName, 'Deep');
    expect(afterPrefs.onboardingCompleted, isTrue);

    await opened.repositories.dispose();
  });

  test('Wrong passphrase, tampered bytes, tampered header, and unsupported version all fail safely', () async {
    final plaintext = Uint8List.fromList(utf8.encode('{"hello":"world"}'));
    final enc = await encryptBackupBytes(
      plaintextBytes: plaintext,
      passphrase: 'strong-passphrase-1',
      memoryKib: 1024,
      iterations: 1,
      runInIsolate: false,
    );
    final bytes = (enc as BackupOperationSuccess<Uint8List>).value;

    // 1. Wrong passphrase
    final wrong = await decryptBackupBytes(
      fileBytes: bytes,
      passphrase: 'wrong-passphrase-1',
      runInIsolate: false,
    );
    expect(wrong, isA<BackupOperationFailure<Uint8List>>());
    expect(
      (wrong as BackupOperationFailure<Uint8List>).kind,
      BackupErrorKind.authenticationFailed,
    );

    // 2. Tampered ciphertext byte
    final badCipher = Uint8List.fromList(bytes);
    badCipher[badCipher.length - 1] ^= 0xFF;
    final decBadCipher = await decryptBackupBytes(
      fileBytes: badCipher,
      passphrase: 'strong-passphrase-1',
      runInIsolate: false,
    );
    expect(decBadCipher, isA<BackupOperationFailure<Uint8List>>());

    // 3. Tampered authenticated header byte (change kdf_iterations digit)
    final headerLen = ByteData.sublistView(bytes, 8, 12).getUint32(0);
    final headerStr = utf8.decode(bytes.sublist(12, 12 + headerLen));
    final tamperedHeaderBytes = Uint8List.fromList(
      utf8.encode(
        headerStr.replaceFirst('"kdf_iterations":1', '"kdf_iterations":2'),
      ),
    );
    final badHeaderFile = Uint8List(
      12 + tamperedHeaderBytes.length + (bytes.length - 12 - headerLen),
    );
    badHeaderFile.setRange(0, 8, bytes.sublist(0, 8));
    ByteData.sublistView(
      badHeaderFile,
      8,
      12,
    ).setUint32(0, tamperedHeaderBytes.length, Endian.big);
    badHeaderFile.setRange(
      12,
      12 + tamperedHeaderBytes.length,
      tamperedHeaderBytes,
    );
    badHeaderFile.setRange(
      12 + tamperedHeaderBytes.length,
      badHeaderFile.length,
      bytes.sublist(12 + headerLen),
    );
    final decBadHeader = await decryptBackupBytes(
      fileBytes: badHeaderFile,
      passphrase: 'strong-passphrase-1',
      runInIsolate: false,
    );
    expect(decBadHeader, isA<BackupOperationFailure<Uint8List>>());

    // 4. Unsupported newer format_version in header fails fast before KDF
    final v2Header = utf8.encode(
      headerStr.replaceFirst('"format_version":1', '"format_version":2'),
    );
    final v2File = Uint8List(12 + v2Header.length + 32);
    v2File.setRange(0, 8, bytes.sublist(0, 8));
    ByteData.sublistView(
      v2File,
      8,
      12,
    ).setUint32(0, v2Header.length, Endian.big);
    v2File.setRange(12, 12 + v2Header.length, v2Header);
    final envV2 = parseBackupEnvelope(v2File);
    expect(
      (envV2 as BackupOperationFailure).kind,
      BackupErrorKind.unsupportedVersion,
    );
  });

  test('Interrupted restore leaves existing DB intact and startup recovery restores .pre_restore.bak', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final dir = Directory.systemTemp.createTempSync('koshya_backup_int_');
    addTearDown(() => dir.deleteSync(recursive: true));

    final keyStore = _InMemoryKeyStore();
    final prefsRepo = InMemoryAppPrefsRepository();
    final dbFile = File(p.join(dir.path, 'live.sqlite'));
    final opened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
    );
    final accs = await opened.repositories.accounts.ensureDefaults();
    await opened.repositories.transactions.saveTransaction(
      TransactionDraft(
        type: TransactionType.expense,
        amount: Money.fromRupees(555),
        occurredOn: LocalDate(2026, 11, 1),
        accountId: accs.first.id,
        note: 'Original intact row',
      ),
    );

    final service = DriftBackupService(
      databaseProvider: () => opened.database,
      databasePath: dbFile.path,
      keyStore: keyStore,
      prefsRepo: prefsRepo,
      clock: clock,
      memoryKib: 1024,
      iterations: 1,
      runCryptoInIsolate: false,
      afterStagingVerifiedForTesting: (_) async {
        throw const FileSystemException('Simulated crash before swap');
      },
      onSwapDatabase: ({required stagingFile, required restoredPrefs}) async {
        fail('Swap must not run when interrupted before swap');
      },
    );

    final exp = await service.createEncryptedBackup(
      passphrase: 'passphrase-123',
    );
    final art = (exp as BackupOperationSuccess<ExportBackupArtifact>).value;
    final prep = (await service.prepareRestore(
      fileBytes: art.bytes,
      passphrase: 'passphrase-123',
    ) as BackupOperationSuccess<PreparedRestore>).value;

    final failRes = await service.applyRestore(prep);
    expect(failRes, isA<BackupOperationFailure<void>>());

    final intact = await opened.repositories.transactions
        .watchTransactions()
        .first;
    expect(intact.single.note, 'Original intact row');
    expect(File('${dbFile.path}.restore.staging').existsSync(), isFalse);
    await opened.repositories.dispose();

    // Simulate kill right after live.sqlite -> live.sqlite.pre_restore.bak
    final bak = File('${dbFile.path}.pre_restore.bak');
    await dbFile.rename(bak.path);
    expect(dbFile.existsSync(), isFalse);

    final recovered = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
    );
    expect(dbFile.existsSync(), isTrue);
    expect(bak.existsSync(), isFalse);
    final rowsAfterRecover = await recovered.repositories.transactions
        .watchTransactions()
        .first;
    expect(rowsAfterRecover.single.note, 'Original intact row');
    await recovered.repositories.dispose();
  });

  test(
    '5,000-record encrypted backup round trip preserves counts and totals',
    () async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final txs = <Transaction>[];
      var expectedTotalPaise = 0;
      for (var i = 0; i < 5000; i++) {
        final date = LocalDate(2026, (i % 11) + 1, (i % 28) + 1);
        final paise = 1000 + (i % 9000);
        expectedTotalPaise += paise;
        final ts = DateTime.utc(date.year, date.month, date.day, 12, 0);
        txs.add(
          Transaction(
            id: 'tx-$i',
            type: TransactionType.expense,
            status: TransactionStatus.confirmed,
            amount: Money.fromPaise(paise),
            occurredOn: date,
            accountId: 'acc-upi',
            categoryId: 'cat-1',
            note: 'Bulk $i',
            source: TransactionSource.manual,
            createdAt: ts,
            updatedAt: ts,
          ),
        );
      }

      final payload = BackupPayload(
        formatVersion: kCurrentBackupFormatVersion,
        appSchemaVersion: kCurrentBackupSchemaVersion,
        exportedAt: clock.nowUtc(),
        prefs: const BackupPrefs(
          profileName: 'Bulk',
          onboardingCompleted: true,
        ),
        accounts: [
          Account(
            id: 'acc-upi',
            name: 'UPI',
            kind: AccountKind.upi,
            openingBalance: Money.zero,
          ),
        ],
        categories: [
          Category(
            id: 'cat-1',
            kind: CategoryKind.expense,
            name: 'Food',
            nameKey: 'food',
            createdAt: clock.nowUtc(),
          ),
        ],
        transactions: txs,
        keywordHints: const [],
        pendingDetections: const [],
      );

      final encoded = encodeBackupPayload(payload);
      final enc = await encryptBackupBytes(
        plaintextBytes: encoded,
        passphrase: 'bulk-passphrase-2026',
      );
      final encOk = enc as BackupOperationSuccess<Uint8List>;
      final dec = await decryptBackupBytes(
        fileBytes: encOk.value,
        passphrase: 'bulk-passphrase-2026',
      );
      final decOk = dec as BackupOperationSuccess<Uint8List>;
      final val = parseAndValidateBackupPayload(decOk.value);
      final valOk =
          val
              as BackupOperationSuccess<
                ({BackupPayload payload, BackupSummary summary})
              >;
      final sum = valOk.value.payload.transactions.fold<int>(
        0,
        (s, t) => s + t.amount.paise,
      );
      expect(valOk.value.summary.transactionCount, 5000);
      expect(sum, expectedTotalPaise);
      // ignore: avoid_print
      print(
        '5,000-row backup: encrypt=${encOk.elapsedMs}ms, '
        'decrypt=${decOk.elapsedMs}ms, bytes=${encOk.value.length}',
      );
    },
  );

  testWidgets(
    'More displays last backup date & Restore backup; Onboarding offers Restore backup',
    (tester) async {
      final backupDate = DateTime.utc(2026, 12, 20, 10, 0);
      final prefsRepo = InMemoryAppPrefsRepository(
        initial: AppPrefs(onboardingCompleted: true, lastBackupAt: backupDate),
      );
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            appPrefsRepositoryProvider.overrideWithValue(prefsRepo),
            initialLastBackupAtProvider.overrideWithValue(backupDate),
            backupServiceProvider.overrideWithValue(
              const InMemoryBackupService(),
            ),
            backupFilePickerProvider.overrideWithValue(
              InMemoryBackupFilePicker(),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: MoreScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Export my data'), findsOneWidget);
      expect(find.text('Restore backup'), findsOneWidget);
      expect(find.textContaining('20 Dec 2026'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Restore from backup'), findsOneWidget);
    },
  );

  testWidgets(
    'BUG-7: Backup restored toast appears after ProviderScope key swap',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 10, 0),
        today: LocalDate(2026, 12, 26),
      );
      final payloadBytes = encodeBackupPayload(
        BackupPayload(
          formatVersion: 1,
          appSchemaVersion: 1,
          exportedAt: clock.nowUtc(),
          prefs: const BackupPrefs(
            profileName: 'Aarav',
            onboardingCompleted: true,
          ),
          accounts: const [
            Account(
              id: 'a1',
              name: 'Cash',
              kind: AccountKind.cash,
              openingBalance: Money.zero,
            ),
          ],
          categories: const [],
          transactions: const [],
          keywordHints: const [],
          pendingDetections: const [],
        ),
      );
      final enc = (await tester.runAsync(
        () => encryptBackupBytes(
          plaintextBytes: payloadBytes,
          passphrase: 'backup-pw-123',
          memoryKib: 1024,
          iterations: 1,
          runInIsolate: false,
        ),
      ) as BackupOperationSuccess<Uint8List>).value;

      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_FakeSwapHost(backupBytes: enc, clock: clock));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('More').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Restore backup'));
      await tester.tap(find.text('Restore backup'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'backup-pw-123');
      await tester.tap(find.text('Verify backup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace & restore'));
      await tester.pumpAndSettle();

      expect(find.text('Backup restored'), findsOneWidget);
    },
  );
}

class _FakeSwapHost extends StatefulWidget {
  const _FakeSwapHost({required this.backupBytes, required this.clock});

  final Uint8List backupBytes;
  final Clock clock;

  @override
  State<_FakeSwapHost> createState() => _FakeSwapHostState();
}

class _FakeSwapHostState extends State<_FakeSwapHost> {
  int _gen = 0;
  bool _pendingRestoredToast = false;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: ValueKey(_gen),
      overrides: [
        kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
        clockProvider.overrideWithValue(widget.clock),
        backupServiceProvider.overrideWithValue(
          _SwappingBackupService(
            onApply: () {
              setState(() {
                _gen++;
                _pendingRestoredToast = true;
              });
            },
          ),
        ),
        backupFilePickerProvider.overrideWithValue(
          _FixedBytesPicker(widget.backupBytes),
        ),
      ],
      child: KoshyaApp(
        initialLocation: _gen == 0 ? null : '/home',
        initialToastMessage: _pendingRestoredToast ? 'Backup restored' : null,
        onInitialToastShown: _pendingRestoredToast
            ? () {
                if (mounted && _pendingRestoredToast) {
                  setState(() => _pendingRestoredToast = false);
                }
              }
            : null,
      ),
    );
  }
}

class _FixedBytesPicker implements BackupFilePicker {
  _FixedBytesPicker(this.bytes);

  final Uint8List bytes;

  @override
  Future<bool> saveEncryptedFile({
    required String fileName,
    required Uint8List bytes,
  }) async => true;

  @override
  Future<Uint8List?> pickEncryptedFile() async => bytes;
}

class _SwappingBackupService implements BackupService {
  _SwappingBackupService({required this.onApply});

  final VoidCallback onApply;

  @override
  Future<BackupOperationResult<ExportBackupArtifact>> createEncryptedBackup({
    required String passphrase,
  }) => throw UnimplementedError();

  @override
  Future<BackupOperationResult<PreparedRestore>> prepareRestore({
    required Uint8List fileBytes,
    required String passphrase,
  }) async {
    return BackupOperationSuccess(
      PreparedRestore(
        payload: BackupPayload(
          formatVersion: 1,
          appSchemaVersion: 1,
          exportedAt: DateTime.utc(2026, 12, 26, 10, 0),
          prefs: const BackupPrefs(
            profileName: 'Aarav',
            onboardingCompleted: true,
          ),
          accounts: const [],
          categories: const [],
          transactions: const [],
          keywordHints: const [],
          pendingDetections: const [],
        ),
        summary: BackupSummary(
          formatVersion: 1,
          exportedAt: DateTime.utc(2026, 12, 26, 10, 0),
          accountCount: 1,
          categoryCount: 0,
          transactionCount: 0,
          activeTransactionCount: 0,
          deletedTransactionCount: 0,
          voidedTransactionCount: 0,
          keywordHintCount: 0,
          pendingDetectionCount: 0,
          earliestDate: null,
          latestDate: null,
        ),
        elapsedMs: 10,
      ),
    );
  }

  @override
  Future<BackupOperationResult<void>> applyRestore(
    PreparedRestore prepared,
  ) async {
    onApply();
    return const BackupOperationSuccess<void>(null);
  }
}
