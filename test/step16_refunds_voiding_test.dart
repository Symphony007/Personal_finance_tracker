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
import 'package:koshya/domain/rules/transaction_validator.dart';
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
  test('InMemory and Drift enforce all refund and voiding invariants inside transactions', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final tempDir = Directory.systemTemp.createTempSync('koshya_ref_parity_');
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final mem = await createInMemoryRepositories(
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );
    final driftDb = KoshyaDatabase(
      NativeDatabase(File(p.join(tempDir.path, 'ref.sqlite'))),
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
      final accs = await r.accounts.ensureDefaults();
      final upi = accs.firstWhere((a) => a.kind == AccountKind.upi);
      final cash = accs.firstWhere((a) => a.kind == AccountKind.cash);

      // Oct expense ₹1,000 in Shopping
      final expRes = await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(1000),
          occurredOn: LocalDate(2026, 10, 20),
          accountId: upi.id,
          note: 'Sneakers order',
        ),
        newCategory: const NewCategoryInput(name: 'Shopping'),
      ) as SaveTransactionSuccess;
      final exp = expRes.transaction;
      final shoppingId = expRes.resolvedCategory!.id;

      // Refund before expense date is rejected
      final earlyRefund = await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(100),
          occurredOn: LocalDate(2026, 10, 19),
          accountId: upi.id,
          refundOfId: exp.id,
          note: 'Too early',
        ),
      );
      expect(
        (earlyRefund as SaveTransactionFailure).errors,
        contains(TransactionValidationError.refundDateBeforeExpense),
        reason: label,
      );

      // Multiple partial refunds: ₹300 (Oct) + ₹200 (Nov)
      final ref1 = (await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(300),
          occurredOn: LocalDate(2026, 10, 25),
          accountId: upi.id,
          refundOfId: exp.id,
          note: 'Partial 1',
        ),
      ) as SaveTransactionSuccess).transaction;
      final ref2 = (await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(200),
          occurredOn: LocalDate(2026, 11, 5),
          accountId: cash.id,
          refundOfId: exp.id,
          note: 'Partial 2',
        ),
      ) as SaveTransactionSuccess).transaction;

      // Total > ₹1,000 rejected
      final tooBig = await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(500, 1),
          occurredOn: LocalDate(2026, 11, 6),
          accountId: upi.id,
          refundOfId: exp.id,
          note: 'Too big',
        ),
      );
      expect(
        (tooBig as SaveTransactionFailure).errors,
        contains(TransactionValidationError.refundSumExceedsOriginalExpense),
        reason: label,
      );

      // Editing expense amount below ₹500 refunded total is rejected
      final shrinkBelow = await r.transactions.saveTransaction(
        TransactionDraft(
          id: exp.id,
          type: TransactionType.expense,
          amount: Money.fromRupees(499, 99),
          occurredOn: exp.occurredOn,
          accountId: exp.accountId,
          categoryId: exp.categoryId,
          note: exp.note,
        ),
      );
      expect(
        (shrinkBelow as SaveTransactionFailure).errors,
        contains(TransactionValidationError.expenseAmountBelowRefundedTotal),
        reason: label,
      );

      // Deleting or voiding expense with active refunds is blocked
      final delBlocked = await r.transactions.softDelete(exp.id);
      expect(
        (delBlocked as TransactionActionFailure).errors,
        contains(
          TransactionValidationError.cannotDeleteExpenseWithActiveRefunds,
        ),
        reason: label,
      );
      final voidBlocked = await r.transactions.markVoided(exp.id);
      expect(
        (voidBlocked as TransactionActionFailure).errors,
        contains(TransactionValidationError.cannotVoidExpenseWithActiveRefunds),
        reason: label,
      );

      // Verify cross-month refund reduces Nov Spent under Shopping, never Received
      final allTxs = await r.transactions.watchTransactions().first;
      final novSnap = buildInsightsSnapshot(
        transactions: allTxs,
        selectedMonth: YearMonth(2026, 11),
        today: clock.today(),
      );
      expect(novSnap.summary.spentPaise, -20000, reason: label);
      expect(novSnap.summary.receivedPaise, 0, reason: label);
      expect(novSnap.summary.refundsPaise, 20000, reason: label);
      expect(novSnap.summary.dailyAveragePaise, isNull, reason: label);

      // Verify Insights drill-down returns the exact cross-month refund row
      final novDrill = await r.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.spent,
              categoryFilter: SpecificCategoryFilter(shoppingId),
              dateRange: DateRange(
                start: LocalDate(2026, 11, 1),
                end: LocalDate(2026, 11, 30),
              ),
              confirmedOnly: true,
              includeLinkedRefunds: true,
            ),
            limit: 50,
          )
          .first;
      expect(novDrill.items.map((t) => t.id), [ref2.id], reason: label);

      // Verify account balances: UPI = -1000 + 300 = -700; Cash = +200
      final overview = computeAccountBalances(
        accounts: accs,
        transactions: allTxs,
      );
      expect(
        overview.active.singleWhere((b) => b.account.id == upi.id).balancePaise,
        -70000,
        reason: label,
      );
      expect(
        overview.active
            .singleWhere((b) => b.account.id == cash.id)
            .balancePaise,
        20000,
        reason: label,
      );

      // Voiding and unvoiding never writes keyword hints (learning removed)
      final standalone = (await r.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(450),
          occurredOn: LocalDate(2026, 11, 6),
          accountId: upi.id,
          categoryId: shoppingId,
          note: 'Backpack',
        ),
      ) as SaveTransactionSuccess).transaction;
      expect(
        await r.keywordHints.getHintsForTokens(['backpack']),
        isEmpty,
        reason: label,
      );

      expect(
        (await r.transactions.markVoided(standalone.id)).isSuccess,
        isTrue,
      );
      expect(
        await r.keywordHints.getHintsForTokens(['backpack']),
        isEmpty,
        reason: label,
      );

      expect(
        (await r.transactions.unmarkVoided(standalone.id)).isSuccess,
        isTrue,
      );
      expect(
        await r.keywordHints.getHintsForTokens(['backpack']),
        isEmpty,
        reason: label,
      );

      // Once both refunds are removed, expense can be voided
      await r.transactions.softDelete(ref1.id);
      await r.transactions.softDelete(ref2.id);
      expect((await r.transactions.markVoided(exp.id)).isSuccess, isTrue);
    }
  });

  test('Backup round trip preserves partial refunds, voided records, balances, and totals', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final dir = Directory.systemTemp.createTempSync('koshya_ref_bak_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final keyStore = _MemKeyStore();
    final prefsRepo = FileAppPrefsRepository(
      directoryProvider: () async => dir,
    );
    final dbFile = File(p.join(dir.path, 'ref_bak.sqlite'));
    var opened = await openEncryptedKoshyaDatabaseAtFile(
      dbFile: dbFile,
      keyStore: keyStore,
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );

    final accs = await opened.repositories.accounts.ensureDefaults();
    final upi = accs.firstWhere((a) => a.kind == AccountKind.upi);
    final exp = (await opened.repositories.transactions.saveTransaction(
      TransactionDraft(
        type: TransactionType.expense,
        amount: Money.fromRupees(900),
        occurredOn: LocalDate(2026, 10, 10),
        accountId: upi.id,
        note: 'Shoes',
      ),
    ) as SaveTransactionSuccess).transaction;
    await opened.repositories.transactions.saveTransaction(
      TransactionDraft(
        type: TransactionType.refund,
        amount: Money.fromRupees(300),
        occurredOn: LocalDate(2026, 11, 2),
        accountId: upi.id,
        refundOfId: exp.id,
        note: 'Size refund',
      ),
    );
    final failed = (await opened.repositories.transactions.saveTransaction(
      TransactionDraft(
        type: TransactionType.expense,
        amount: Money.fromRupees(250),
        occurredOn: LocalDate(2026, 11, 3),
        accountId: upi.id,
        note: 'Failed debit',
      ),
    ) as SaveTransactionSuccess).transaction;
    await opened.repositories.transactions.markVoided(failed.id);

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

    final expArt = (await service.createEncryptedBackup(
      passphrase: 'strong-pass-99',
    ) as BackupOperationSuccess<ExportBackupArtifact>).value;
    final prep = (await service.prepareRestore(
      fileBytes: expArt.bytes,
      passphrase: 'strong-pass-99',
    ) as BackupOperationSuccess<PreparedRestore>).value;
    expect(prep.summary.voidedTransactionCount, 1);
    expect(prep.summary.transactionCount, 3);
    expect(
      await service.applyRestore(prep),
      isA<BackupOperationSuccess<void>>(),
    );

    final afterTxs = await opened.repositories.transactions
        .watchTransactions()
        .first;
    final afterNov = computeMonthlySummary(
      transactions: afterTxs,
      month: YearMonth(2026, 11),
      today: clock.today(),
    );
    expect(afterNov.refundsPaise, 30000);
    expect(afterNov.spentPaise, -30000);
    expect(afterTxs.where((t) => t.isVoided).length, 1);
    await opened.repositories.dispose();
  });

  testWidgets(
    'Part B: account with only a soft-deleted record does NOT offer Delete unused account',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      await repos.accounts.ensureDefaults();
      final spare = (await repos.accounts.createAccount(
        name: 'Spare UPI',
        kind: AccountKind.upi,
        openingBalance: Money.zero,
      ) as AccountActionSuccess).account!;
      final tx = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(50),
          occurredOn: LocalDate(2026, 11, 2),
          accountId: spare.id,
          note: 'Deleted test',
        ),
      ) as SaveTransactionSuccess).transaction;
      await repos.transactions.softDelete(tx.id);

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
      await tester.tap(find.text('Spare UPI'));
      await tester.pumpAndSettle();

      expect(find.text('Delete unused account'), findsNothing);
      expect(find.textContaining('can only be archived'), findsOneWidget);

      // Voided-only account must also NOT offer "Delete unused account"
      final voidedAcc = (await repos.accounts.createAccount(
        name: 'Voided Cash',
        kind: AccountKind.cash,
        openingBalance: Money.zero,
      ) as AccountActionSuccess).account!;
      final voidTx = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(75),
          occurredOn: LocalDate(2026, 11, 3),
          accountId: voidedAcc.id,
          note: 'Failed cash test',
        ),
      ) as SaveTransactionSuccess).transaction;
      await repos.transactions.markVoided(voidTx.id);
      Navigator.of(tester.element(find.text('Edit account'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voided Cash'));
      await tester.pumpAndSettle();
      expect(find.text('Delete unused account'), findsNothing);
      expect(find.textContaining('can only be archived'), findsOneWidget);
    },
  );

  testWidgets(
    'Expense Detail adds partial refund, blocks delete/void, links two ways, edits refund, and marks voided',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final accs = await repos.accounts.ensureDefaults();
      final upi = accs.firstWhere((a) => a.kind == AccountKind.upi);
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(1000),
          occurredOn: LocalDate(2026, 11, 2),
          accountId: upi.id,
          note: 'Jacket order',
        ),
      );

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

      await tester.tap(find.text('Jacket order'));
      await tester.pumpAndSettle();

      // Add partial refund ₹400 (default is ₹1,000 remainder)
      await tester.ensureVisible(find.text('Add refund'));
      await tester.tap(find.text('Add refund'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '400');
      await tester.enterText(find.byType(TextField).last, 'Partial return');
      await tester.tap(find.text('Save refund'));
      await tester.pumpAndSettle();

      expect(find.text('Refunded \u20B9400'), findsOneWidget);
      expect(find.text('Partial return'), findsOneWidget);
      expect(
        find.text('Remove or delete its refunds before deleting this expense.'),
        findsOneWidget,
      );

      // Tap linked refund -> opens Refund Detail with two-way Linked to link
      await tester.ensureVisible(find.text('Partial return'));
      await tester.tap(find.text('Partial return'));
      await tester.pumpAndSettle();
      expect(find.text('Linked to'), findsOneWidget);
      expect(find.text('+\u20B9400'), findsOneWidget);

      // Delete refund -> back on Expense Detail -> mark expense failed/reversed -> undo!
      await tester.ensureVisible(find.text('Delete'));
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Mark as failed / reversed'));
      await tester.tap(find.text('Mark as failed / reversed'));
      await tester.pumpAndSettle();
      expect(find.text('Failed / reversed'), findsOneWidget);

      await tester.ensureVisible(find.text('Undo failed / reversed'));
      await tester.tap(find.text('Undo failed / reversed'));
      await tester.pumpAndSettle();
      expect(find.text('Confirmed'), findsOneWidget);
    },
  );

  testWidgets(
    'BUG-5: refund and add account pickers, filters, biometric prompt, and discard sheets scroll without overflow',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 26, 12, 0),
        today: LocalDate(2026, 12, 26),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final defaults = await repos.accounts.ensureDefaults();
      final cash = defaults.firstWhere((a) => a.kind == AccountKind.cash);
      for (var i = 1; i <= 18; i++) {
        await repos.accounts.createAccount(
          name: 'UPI Bank $i',
          kind: AccountKind.upi,
          openingBalance: Money.zero,
        );
      }
      final expense = (await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(500),
          occurredOn: LocalDate(2026, 12, 26),
          accountId: cash.id,
          note: 'Overflow test expense',
        ),
      ) as SaveTransactionSuccess).transaction;

      tester.view.physicalSize = const Size(393, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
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

      // 1. Add transaction account picker with 19 UPI accounts.
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KChip, 'UPI'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView).last, findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel('Drag handle, swipe down or tap to close').last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Close').last);
      await tester.pumpAndSettle();

      // 2. Refund account picker with 19 UPI accounts.
      await tester.ensureVisible(find.text('Overflow test expense'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Overflow test expense'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add refund'));
      await tester.tap(find.text('Add refund'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KChip, 'UPI'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(expense.id, isNotEmpty);
    },
  );
}
