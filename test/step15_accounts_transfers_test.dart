import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_backup_service.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/local/file_app_prefs_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/backup_service.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/backup/backup.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/account_balances.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

class _MemKeyStore implements DatabaseKeyStore {
  String? key;

  @override
  Future<String?> readKey() async => key;

  @override
  Future<void> writeKey(String hexKey) async => key = hexKey;
}

void main() {
  test('computeAccountBalances applies exact formula, excludes voided/deleted, and formats negative balances honestly', () {
    final cash = Account(
      id: 'a-cash',
      name: 'Cash',
      kind: AccountKind.cash,
      openingBalance: Money.fromRupees(500),
    );
    final upi = Account(
      id: 'a-upi',
      name: 'UPI',
      kind: AccountKind.upi,
      openingBalance: Money.fromRupees(-100), // overdraft opening
    );
    final archived = Account(
      id: 'a-old',
      name: 'Old Bank',
      kind: AccountKind.upi,
      openingBalance: Money.fromRupees(1000),
      archivedAt: DateTime.utc(2026, 1, 1),
    );
    final ts = DateTime.utc(2026, 11, 5, 12, 0);
    final txs = <Transaction>[
      // Income into UPI: +2000 -> 1900
      Transaction(
        id: 't1',
        type: TransactionType.income,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(2000),
        occurredOn: LocalDate(2026, 11, 1),
        accountId: upi.id,
        note: 'Pay',
        source: TransactionSource.manual,
        createdAt: ts,
        updatedAt: ts,
      ),
      // Expense from Cash: -700 -> -200
      Transaction(
        id: 't2',
        type: TransactionType.expense,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(700),
        occurredOn: LocalDate(2026, 11, 2),
        accountId: cash.id,
        note: 'Groceries',
        source: TransactionSource.manual,
        createdAt: ts,
        updatedAt: ts,
      ),
      // Refund to Cash: +150 -> -50
      Transaction(
        id: 't3',
        type: TransactionType.refund,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(150),
        occurredOn: LocalDate(2026, 11, 3),
        accountId: cash.id,
        refundOfId: 't2',
        note: 'Partial return',
        source: TransactionSource.manual,
        createdAt: ts,
        updatedAt: ts,
      ),
      // Transfer UPI -> Cash: 300 (UPI: 1600, Cash: +250)
      Transaction(
        id: 't4',
        type: TransactionType.transfer,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(300),
        occurredOn: LocalDate(2026, 11, 4),
        accountId: upi.id,
        toAccountId: cash.id,
        note: 'ATM',
        source: TransactionSource.manual,
        createdAt: ts,
        updatedAt: ts,
      ),
      // Voided expense on Cash -> excluded from balance, counted for delete guard
      Transaction(
        id: 't5',
        type: TransactionType.expense,
        status: TransactionStatus.voided,
        amount: Money.fromRupees(999),
        occurredOn: LocalDate(2026, 11, 4),
        accountId: cash.id,
        note: 'Voided',
        source: TransactionSource.manual,
        createdAt: ts,
        updatedAt: ts,
      ),
      // Soft-deleted expense on Archived -> excluded from balance
      Transaction(
        id: 't6',
        type: TransactionType.expense,
        status: TransactionStatus.confirmed,
        amount: Money.fromRupees(500),
        occurredOn: LocalDate(2026, 11, 4),
        accountId: archived.id,
        note: 'Deleted',
        source: TransactionSource.manual,
        createdAt: ts,
        updatedAt: ts,
        deletedAt: ts,
      ),
    ];

    final overview = computeAccountBalances(
      accounts: [cash, upi, archived],
      transactions: txs,
    );
    final cashBal = overview.active.firstWhere((b) => b.account.id == cash.id);
    final upiBal = overview.active.firstWhere((b) => b.account.id == upi.id);
    final oldBal = overview.archived.single;

    expect(cashBal.balancePaise, 25000);
    expect(upiBal.balancePaise, 160000);
    expect(oldBal.balancePaise, 100000);
    expect(overview.totalActiveBalancePaise, 185000);
    expect(oldBal.canDelete, isFalse);

    // Verify negative balance parsing & formatting
    final neg = parseOpeningBalanceInput('\u2212500.50');
    expect((neg as MoneyParseSuccess).value.paise, -50050);
    expect(neg.value.format(), '\u2212\u20B9500.50');
    expect(
      (parseOpeningBalanceInput('') as MoneyParseSuccess).value,
      Money.zero,
    );
    expect(parseOpeningBalanceInput('abc'), isA<MoneyParseFailure>());
  });

  test('InMemory and Drift account repos enforce identical lifecycle rules and transfer isolation', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final tempDir = Directory.systemTemp.createTempSync('koshya_acc_parity_');
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final mem = await createInMemoryRepositories(
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );
    final driftDb = KoshyaDatabase(
      NativeDatabase(File(p.join(tempDir.path, 'acc.sqlite'))),
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );
    final drift = createDriftRepositories(driftDb);
    addTearDown(() async {
      await mem.dispose();
      await drift.dispose();
    });

    for (final pair in [('mem', mem), ('drift', drift)]) {
      final label = pair.$1;
      final r = pair.$2;
      final defaults = await r.accounts.ensureDefaults();
      final cash = defaults.firstWhere((a) => a.kind == AccountKind.cash);
      final upi = defaults.firstWhere((a) => a.kind == AccountKind.upi);

      // Duplicate name rejected (case-insensitive)
      final dup = await r.accounts.createAccount(
        name: ' cash ',
        kind: AccountKind.cash,
        openingBalance: Money.zero,
      );
      expect(
        (dup as AccountActionFailure).kind,
        AccountErrorKind.duplicateName,
        reason: label,
      );

      // Create extra UPI account & unused account
      final hdfc = (await r.accounts.createAccount(
        name: 'HDFC UPI',
        kind: AccountKind.upi,
        openingBalance: Money.fromRupees(5000),
      ) as AccountActionSuccess).account!;
      final unused = (await r.accounts.createAccount(
        name: 'Spare Cash',
        kind: AccountKind.cash,
        openingBalance: Money.zero,
      ) as AccountActionSuccess).account!;

      // Rename + update opening balance
      final updated = (await r.accounts.updateAccount(
        id: hdfc.id,
        name: 'HDFC Savings',
        openingBalance: Money.fromRupees(6000),
      ) as AccountActionSuccess).account!;
      expect(updated.name, 'HDFC Savings', reason: label);
      expect(updated.openingBalance, Money.fromRupees(6000), reason: label);

      // Unused account can be deleted
      final delUnused = await r.accounts.deleteAccountIfUnused(unused.id);
      expect(delUnused.isSuccess, isTrue, reason: label);

      // Transfer HDFC -> Cash (excluded from Spent/Received/Net/hints!)
      final transferSave = await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.transfer,
          amount: Money.fromRupees(1200),
          occurredOn: LocalDate(2026, 11, 5),
          accountId: hdfc.id,
          toAccountId: cash.id,
          note: 'ATM cash withdrawal',
        ),
      );
      expect(transferSave.isSuccess, isTrue, reason: label);

      final txs = await r.transactions.watchTransactions().first;
      final novSummary = computeMonthlySummary(
        transactions: txs,
        month: YearMonth(2026, 11),
        today: clock.today(),
      );
      expect(novSummary.spentPaise, 0, reason: label);
      expect(novSummary.receivedPaise, 0, reason: label);
      expect(novSummary.netPaise, 0, reason: label);
      expect(novSummary.categories, isEmpty, reason: label);

      // Transfer appears in Activity Transfers filter
      final trfPage = await r.transactions
          .watchActivity(
            const ActivityQuery(kind: ActivityKindFilter.transfer),
            limit: 50,
          )
          .first;
      expect(trfPage.items.length, 1, reason: label);

      // Used account (destination of transfer) cannot be deleted
      final delUsed = await r.accounts.deleteAccountIfUnused(cash.id);
      expect(
        (delUsed as AccountActionFailure).kind,
        AccountErrorKind.cannotDeleteWithRecords,
        reason: label,
      );

      // Cannot archive the last active account
      await r.accounts.archiveAccount(hdfc.id);
      await r.accounts.archiveAccount(upi.id);
      final archLast = await r.accounts.archiveAccount(cash.id);
      expect(
        (archLast as AccountActionFailure).kind,
        AccountErrorKind.cannotArchiveLastActive,
        reason: label,
      );

      // Balances remain exact even after archiving HDFC
      final allAccounts = await r.accounts
          .watchAccounts(includeArchived: true)
          .first;
      final overview = computeAccountBalances(
        accounts: allAccounts,
        transactions: txs,
      );
      expect(
        overview.active
            .singleWhere((b) => b.account.id == cash.id)
            .balancePaise,
        120000,
        reason: label,
      );
      expect(
        overview.archived
            .singleWhere((b) => b.account.id == hdfc.id)
            .balancePaise,
        480000,
        reason: label,
      );

      // AddTransactionLogic transfer validation forbids same source & dest
      final logic = AddTransactionLogic(
        transactionRepository: r.transactions,
        clock: clock,
        initialAccounts: allAccounts,
        initialKind: AddTransactionKind.transfer,
      );
      logic.pressKey(AmountKeypadKey.digit(5));
      logic.pressKey(AmountKeypadKey.digit(0));
      logic.selectAccount(cash.id);
      logic.selectToAccount(cash.id);
      expect(logic.state.canSave, isFalse, reason: label);
    }
  });

  test('Backup and restore round-trips multiple accounts, negative opening balances, archived accounts, and transfers', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final dir = Directory.systemTemp.createTempSync('koshya_acc_bak_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final keyStore = _MemKeyStore();
    final prefsRepo = FileAppPrefsRepository(
      directoryProvider: () async => dir,
    );
    final dbFile = File(p.join(dir.path, 'acc_bak.sqlite'));
    var opened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );

    final defaults = await opened.repositories.accounts.ensureDefaults();
    final cash = defaults.firstWhere((a) => a.kind == AccountKind.cash);
    final savings = (await opened.repositories.accounts.createAccount(
      name: 'ICICI UPI',
      kind: AccountKind.upi,
      openingBalance: Money.fromRupees(-250, 50),
    ) as AccountActionSuccess).account!;
    await opened.repositories.transactions.saveTransaction(
      TransactionDraft(
        type: TransactionType.transfer,
        amount: Money.fromRupees(800),
        occurredOn: LocalDate(2026, 11, 3),
        accountId: savings.id,
        toAccountId: cash.id,
        note: 'Top up wallet',
      ),
    );
    await opened.repositories.accounts.archiveAccount(savings.id);

    final beforeAcc = await opened.repositories.accounts
        .watchAccounts(includeArchived: true)
        .first;
    final beforeTx = await opened.repositories.transactions
        .watchTransactions()
        .first;
    final beforeOverview = computeAccountBalances(
      accounts: beforeAcc,
      transactions: beforeTx,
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

    final exp = (await service.createEncryptedBackup(
      passphrase: 'backup-pw-123',
    ) as BackupOperationSuccess<ExportBackupArtifact>).value;
    final prep = (await service.prepareRestore(
      fileBytes: exp.bytes,
      passphrase: 'backup-pw-123',
    ) as BackupOperationSuccess<PreparedRestore>).value;
    expect(
      (await service.applyRestore(prep)),
      isA<BackupOperationSuccess<void>>(),
    );

    final afterAcc = await opened.repositories.accounts
        .watchAccounts(includeArchived: true)
        .first;
    final afterTx = await opened.repositories.transactions
        .watchTransactions()
        .first;
    final afterOverview = computeAccountBalances(
      accounts: afterAcc,
      transactions: afterTx,
    );

    expect(
      afterOverview.totalActiveBalancePaise,
      beforeOverview.totalActiveBalancePaise,
    );
    expect(afterOverview.archived.single.balancePaise, -105050);
    expect(afterOverview.active.length, beforeOverview.active.length);
    await opened.repositories.dispose();
  });

  testWidgets(
    'Home Transfer button saves transfer without affecting Spent/Received/Net and shows in Activity Transfers',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      await repos.accounts.ensureDefaults();

      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Home "Transfer" quick action pill
      await tester.tap(find.text('Transfer'));
      await tester.pumpAndSettle();

      // Category row is hidden on Transfer!
      expect(find.text('CATEGORY'), findsNothing);
      expect(find.bySemanticsLabel('Swap accounts'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('five'));
      await tester.tap(find.bySemanticsLabel('zero'));
      await tester.tap(find.bySemanticsLabel('zero'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Transfer saved; Home Spent stays ₹0!
      final txs = (await tester.runAsync(
        () => repos.transactions.watchTransactions().first,
      ))!;
      expect(txs.single.type, TransactionType.transfer);
      expect(txs.single.amount, Money.fromRupees(500));
      expect(txs.single.categoryId, isNull);
      expect(find.text('Added \u20B9500 · Transfer'), findsOneWidget);

      // Go to Activity -> Transfers filter -> open Detail -> Edit button visible!
      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('Activity'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfers'));
      await tester.pumpAndSettle();
      expect(find.text('\u20B9500'), findsOneWidget);

      await tester.tap(find.text('\u20B9500'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.text('Category'), findsNothing);
    },
  );

  testWidgets(
    'More > Accounts lists balances, adds HDFC UPI, and Add sheet shows UPI picker when >1 UPI account exists',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      await repos.accounts.ensureDefaults();

      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('More'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Add account').first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(KSegmentedControl<AccountKind>),
          matching: find.text('UPI'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'HDFC UPI');
      await tester.enterText(find.byType(TextField).last, '2500');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('HDFC UPI'), findsOneWidget);
      expect(find.text('\u20B92,500'), findsWidgets);

      // Open Add transaction sheet -> tapping UPI chip opens picker with both UPI accounts
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KChip, 'UPI'));
      await tester.pumpAndSettle();
      expect(find.text('Choose UPI account'), findsOneWidget);
      expect(find.text('HDFC UPI'), findsWidgets);
    },
  );

  test(
    'BUG-2: editing transactions with archived accounts preserves accounts when streams emit',
    () async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 12, 0),
        today: LocalDate(2026, 12, 26),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final defaults = await repos.accounts.ensureDefaults();
      final cash = defaults.firstWhere((a) => a.kind == AccountKind.cash);
      final upi = defaults.firstWhere((a) => a.kind == AccountKind.upi);
      final oldBank = (await repos.accounts.createAccount(
        name: 'Old Bank',
        kind: AccountKind.upi,
        openingBalance: Money.zero,
      ) as AccountActionSuccess).account!;
      final oldWallet = (await repos.accounts.createAccount(
        name: 'Old Wallet',
        kind: AccountKind.cash,
        openingBalance: Money.zero,
      ) as AccountActionSuccess).account!;

      final expense = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(500),
          occurredOn: LocalDate(2026, 12, 20),
          accountId: oldBank.id,
          note: 'Bill',
        ),
      ) as SaveTransactionSuccess).transaction;
      final transfer = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.transfer,
          amount: Money.fromRupees(200),
          occurredOn: LocalDate(2026, 12, 21),
          accountId: oldBank.id,
          toAccountId: oldWallet.id,
          note: 'Move',
        ),
      ) as SaveTransactionSuccess).transaction;

      await repos.accounts.archiveAccount(oldBank.id);
      await repos.accounts.archiveAccount(oldWallet.id);

      final activeAccounts = [cash, upi];
      final expenseLogic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: clock,
        initialAccounts: activeAccounts,
        editingTransaction: expense,
      );
      expenseLogic.applyContextDefaults(
        accounts: activeAccounts,
        mostRecentTransaction: null,
      );
      expect(expenseLogic.state.selectedAccountId, oldBank.id);

      final transferLogic = AddTransactionLogic(
        transactionRepository: repos.transactions,
        clock: clock,
        initialAccounts: activeAccounts,
        editingTransaction: transfer,
      );
      transferLogic.applyContextDefaults(
        accounts: activeAccounts,
        mostRecentTransaction: null,
      );
      expect(transferLogic.state.selectedAccountId, oldBank.id);
      expect(transferLogic.state.toAccountId, oldWallet.id);

      // Saving a note-only edit must keep archived accounts unchanged.
      expenseLogic.setNote('Bill updated');
      final savedExp = await expenseLogic.save() as SaveTransactionSuccess;
      expect(savedExp.transaction.accountId, oldBank.id);

      transferLogic.setNote('Move updated');
      final savedTr = await transferLogic.save() as SaveTransactionSuccess;
      expect(savedTr.transaction.accountId, oldBank.id);
      expect(savedTr.transaction.toAccountId, oldWallet.id);
    },
  );
}
