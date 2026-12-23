import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import 'test_helpers.dart';

int _netSumOfActivityRows(List<Transaction> rows) {
  var total = 0;
  for (final tx in rows) {
    if (tx.type == TransactionType.expense ||
        tx.type == TransactionType.income) {
      total += tx.amount.paise;
    } else if (tx.type == TransactionType.refund) {
      total -= tx.amount.paise;
    }
  }
  return total;
}

Future<Map<String, String>> _seedParityData(KoshyaRepositories r) async {
  final accs = await r.accounts.ensureDefaults();
  final upi = accs.firstWhere((a) => a.kind == AccountKind.upi);
  final cash = accs.firstWhere((a) => a.kind == AccountKind.cash);

  // October 2026 baseline (same-day comparison window 1..14)
  final octFood = await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(1000),
      occurredOn: LocalDate(2026, 10, 5),
      accountId: upi.id,
      note: 'Oct Dinner',
    ),
    newCategory: const NewCategoryInput(name: 'Food'),
  ) as SaveTransactionSuccess;
  final foodId = octFood.resolvedCategory!.id;

  // Late Oct expense (day 25) MUST be excluded from same-day window 1..14
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(9000),
      occurredOn: LocalDate(2026, 10, 25),
      accountId: upi.id,
      categoryId: foodId,
      note: 'Late Oct Feast',
    ),
  );

  // November 2026 Food: 1500 - 300 (cross-month linked refund w/ null cat) = 1200
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(1500),
      occurredOn: LocalDate(2026, 11, 2),
      accountId: upi.id,
      categoryId: foodId,
      note: 'Nov Lunch',
    ),
  );
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.refund,
      amount: Money.fromRupees(300),
      occurredOn: LocalDate(2026, 11, 6),
      accountId: upi.id,
      refundOfId: octFood.transaction.id,
      note: 'Oct Dinner partial refund',
    ),
  );

  // Small spends (< ₹50): ₹20 + ₹49.99 = ₹69.99 (2 rows)
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(20),
      occurredOn: LocalDate(2026, 11, 3),
      accountId: cash.id,
      note: 'Chai',
    ),
  );
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(49, 99),
      occurredOn: LocalDate(2026, 11, 4),
      accountId: cash.id,
      note: 'Auto snack',
    ),
  );

  // Exact ₹50.00 boundary MUST NOT count as small spend
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(50),
      occurredOn: LocalDate(2026, 11, 4),
      accountId: cash.id,
      note: 'Bus ticket',
    ),
  );

  // Voided < ₹50 MUST NOT count in totals or small spends
  final voidedSmall = await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(15),
      occurredOn: LocalDate(2026, 11, 5),
      accountId: upi.id,
      note: 'Failed candy',
    ),
  ) as SaveTransactionSuccess;
  await r.transactions.markVoided(voidedSmall.transaction.id);

  // Soft-deleted expense MUST NOT count anywhere
  final deletedSmall = await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.expense,
      amount: Money.fromRupees(12),
      occurredOn: LocalDate(2026, 11, 5),
      accountId: upi.id,
      note: 'Deleted gum',
    ),
  ) as SaveTransactionSuccess;
  await r.transactions.softDelete(deletedSmall.transaction.id);

  // Income: Salary + uncategorised "Needs category" income
  final salary = await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(50000),
      occurredOn: LocalDate(2026, 11, 1),
      accountId: upi.id,
      note: 'November Salary',
    ),
    newCategory: const NewCategoryInput(name: 'Salary'),
  ) as SaveTransactionSuccess;
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.income,
      amount: Money.fromRupees(1500),
      occurredOn: LocalDate(2026, 11, 8),
      accountId: upi.id,
      note: 'Gift cash',
    ),
  );

  // Transfer MUST be excluded everywhere
  await r.transactions.saveTransaction(
    TransactionDraft(
      type: TransactionType.transfer,
      amount: Money.fromRupees(2500),
      occurredOn: LocalDate(2026, 11, 7),
      accountId: upi.id,
      toAccountId: cash.id,
      note: 'ATM withdrawal',
    ),
  );

  return {'foodId': foodId, 'salaryId': salary.resolvedCategory!.id};
}

void main() {
  test('Every Insights number equals the sum of its filtered Activity records in BOTH InMemory and Drift', () async {
    final clock = FixedClock(
      utcNow: DateTime.utc(2026, 11, 14, 12, 0),
      today: LocalDate(2026, 11, 14),
    );
    final tempDir = Directory.systemTemp.createTempSync(
      'koshya_insights_parity_',
    );
    addTearDown(() => tempDir.deleteSync(recursive: true));

    final mem = await createInMemoryRepositories(
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );
    final driftDb = KoshyaDatabase(
      NativeDatabase(File(p.join(tempDir.path, 'insights.sqlite'))),
      clock: clock,
      idGenerator: RandomUuidGenerator(),
    );
    final drift = createDriftRepositories(driftDb);
    addTearDown(() async {
      await mem.dispose();
      await drift.dispose();
    });

    final memIds = await _seedParityData(mem);
    final driftIds = await _seedParityData(drift);

    final novRange = DateRange(
      start: LocalDate(2026, 11, 1),
      end: LocalDate(2026, 11, 30),
    );

    for (final pair in [('mem', mem, memIds), ('drift', drift, driftIds)]) {
      final label = pair.$1;
      final repos = pair.$2;
      final ids = pair.$3;
      final txs = await repos.transactions.watchTransactions().first;
      final snap = buildInsightsSnapshot(
        transactions: txs,
        selectedMonth: YearMonth(2026, 11),
        today: clock.today(),
      );

      // 1. Food Spent bar == net sum of Activity rows incl. cross-month refund
      final foodCat = snap.summary.categories.firstWhere(
        (c) => c.categoryId == ids['foodId'],
      );
      final foodPage = await repos.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.spent,
              categoryFilter: SpecificCategoryFilter(ids['foodId']!),
              dateRange: novRange,
              confirmedOnly: true,
              includeLinkedRefunds: true,
            ),
            limit: 200,
          )
          .first;
      expect(foodCat.amountPaise, 120000, reason: label);
      expect(
        _netSumOfActivityRows(foodPage.items),
        foodCat.amountPaise,
        reason: '$label Food drill-down must equal bar total',
      );

      // 2. Needs category (Spent) == 20 + 49.99 + 50 = ₹119.99
      final uncatSpent = snap.summary.categories.firstWhere(
        (c) => c.categoryId == null,
      );
      final uncatSpentPage = await repos.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.spent,
              categoryFilter: const NeedsCategoryFilter(),
              dateRange: novRange,
              confirmedOnly: true,
              includeLinkedRefunds: true,
            ),
            limit: 200,
          )
          .first;
      expect(uncatSpent.amountPaise, 11999, reason: label);
      expect(
        _netSumOfActivityRows(uncatSpentPage.items),
        uncatSpent.amountPaise,
        reason: '$label Needs category Spent drill-down',
      );

      // 3. Received categories include Salary & Needs category
      final salaryCat = snap.summary.receivedCategories.firstWhere(
        (c) => c.categoryId == ids['salaryId'],
      );
      final salaryPage = await repos.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.received,
              categoryFilter: SpecificCategoryFilter(ids['salaryId']!),
              dateRange: novRange,
              confirmedOnly: true,
            ),
            limit: 200,
          )
          .first;
      expect(salaryCat.amountPaise, 5000000, reason: label);
      expect(_netSumOfActivityRows(salaryPage.items), salaryCat.amountPaise);

      final uncatIncome = snap.summary.receivedCategories.firstWhere(
        (c) => c.categoryId == null,
      );
      final uncatIncomePage = await repos.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.received,
              categoryFilter: const NeedsCategoryFilter(),
              dateRange: novRange,
              confirmedOnly: true,
            ),
            limit: 200,
          )
          .first;
      expect(uncatIncome.amountPaise, 150000, reason: label);
      expect(
        _netSumOfActivityRows(uncatIncomePage.items),
        uncatIncome.amountPaise,
      );

      // 4. Small spends (< ₹50, confirmed only) == exact Activity rows sum
      final smallPage = await repos.transactions
          .watchActivity(
            ActivityQuery(
              kind: ActivityKindFilter.spent,
              dateRange: novRange,
              confirmedOnly: true,
              maxAmountPaiseExclusive: kSmallSpendThresholdPaise,
            ),
            limit: 200,
          )
          .first;
      expect(snap.summary.smallSpendsCount, 2, reason: label);
      expect(smallPage.items.length, 2, reason: label);
      expect(
        _netSumOfActivityRows(smallPage.items),
        snap.summary.smallSpendsTotalPaise,
        reason: '$label small spends total',
      );
      expect(snap.summary.smallSpendsTotalPaise, 6999, reason: label);

      // 5. Same-day neutral comparison: Oct days 1..14 Food = ₹1,000;
      //    Nov days 1..14 Food = ₹1,200 -> +20% (late Oct ₹9,000 excluded!)
      expect(snap.comparison, isNotNull, reason: label);
      expect(snap.comparison!.categoryId, ids['foodId'], reason: label);
      expect(snap.comparison!.previousAmountPaise, 100000, reason: label);
      expect(snap.comparison!.currentAmountPaise, 120000, reason: label);
      expect(snap.comparison!.percentChange, 20, reason: label);
      expect(snap.comparison!.isFullMonthComparison, isFalse, reason: label);
    }
  });

  test(
    'buildInsightsSnapshot aggregates 5,000 records quickly and accurately',
    () {
      final today = LocalDate(2026, 11, 14);
      final txs = <Transaction>[];
      var expectedNovSpent = 0;
      for (var i = 0; i < 5000; i++) {
        final monthOffset = i % 24;
        final yr =
            2026 -
            ((11 - monthOffset) < 1 ? ((12 - (11 - monthOffset)) ~/ 12) : 0);
        final rawMonth = 11 - monthOffset;
        final mo = ((rawMonth - 1) % 12) + 1;
        final actualYear = yr - (rawMonth <= 0 && mo == 12 ? 0 : 0);
        final date = LocalDate(
          actualYear,
          mo,
          (i % LocalDate.daysInMonth(actualYear, mo)) + 1,
        );
        final paise = (i % 10 == 0) ? 2500 : 10000 + (i % 500);
        if (date.year == 2026 && date.month == 11) {
          expectedNovSpent += paise;
        }
        final ts = DateTime.utc(date.year, date.month, date.day, 10, 0);
        txs.add(
          Transaction(
            id: 'tx-$i',
            type: TransactionType.expense,
            status: TransactionStatus.confirmed,
            amount: Money.fromPaise(paise),
            occurredOn: date,
            accountId: 'acc-upi',
            categoryId: 'cat-${i % 6}',
            note: 'Item $i',
            source: TransactionSource.manual,
            createdAt: ts,
            updatedAt: ts,
          ),
        );
      }

      final sw = Stopwatch()..start();
      final snap = buildInsightsSnapshot(
        transactions: txs,
        selectedMonth: YearMonth(2026, 11),
        today: today,
      );
      sw.stop();

      expect(snap.summary.spentPaise, expectedNovSpent);
      expect(snap.months.length, 24);
      expect(
        sw.elapsedMilliseconds,
        lessThan(250),
        reason: '5,000-record aggregation took ${sw.elapsedMilliseconds} ms',
      );
    },
  );

  testWidgets(
    'Insights toggles Spent/Received categories, drills into Activity with removable chips, and handles 200% huge amounts',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      await _seedParityData(repos);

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
            initialAppearanceProvider.overrideWithValue(KAppearanceMode.dark),
            appearanceRepositoryProvider.overrideWithValue(
              InMemoryAppearanceRepository(initial: KAppearanceMode.dark),
            ),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Insights tab
      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('Insights'),
        ),
      );
      await tester.pumpAndSettle();

      // Accessible daily bar labels include amounts / upcoming
      expect(find.bySemanticsLabel('15 Nov, upcoming'), findsOneWidget);
      expect(find.bySemanticsLabel('2 Nov, \u20B91,500'), findsOneWidget);

      // Tap day 2 bar -> updates header readout
      await tester.tap(find.bySemanticsLabel('2 Nov, \u20B91,500'));
      await tester.pumpAndSettle();
      expect(find.text('\u2212\u20B91,500'), findsOneWidget);

      // Neutral comparison card visible
      expect(find.text('Food is up 20% vs October'), findsOneWidget);

      // Small spends neutral card visible
      expect(
        find.text(
          'Transactions under \u20B950: 2 this month, \u20B969.99 total',
        ),
        findsOneWidget,
      );

      // Toggle Received -> shows income categories (Salary, Needs category)
      await tester.tap(find.text('Received').first);
      await tester.pumpAndSettle();
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('Needs category'), findsOneWidget);

      // Toggle back to Spent -> tap Food category bar -> opens Activity filtered
      await tester.tap(find.text('Spent').first);
      await tester.pumpAndSettle();
      final foodBar = find.widgetWithText(KCategoryBar, 'Food');
      await tester.ensureVisible(foodBar);
      await tester.tap(foodBar);
      await tester.pumpAndSettle();

      expect(find.text('Nov Lunch'), findsOneWidget);
      expect(find.text('Oct Dinner partial refund'), findsOneWidget);
      expect(find.text('Chai'), findsNothing);
      expect(find.bySemanticsLabel('Remove Food filter'), findsOneWidget);
      expect(find.bySemanticsLabel('Remove November filter'), findsOneWidget);

      // Back to Insights -> tap See small spends -> Activity shows only Chai & Auto snack
      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('Insights'),
        ),
      );
      await tester.pumpAndSettle();
      final smallBtn = find.text('See small spends');
      await tester.ensureVisible(smallBtn);
      await tester.tap(smallBtn);
      await tester.pumpAndSettle();

      expect(find.text('Chai'), findsOneWidget);
      expect(find.text('Auto snack'), findsOneWidget);
      expect(find.text('Bus ticket'), findsNothing);
      expect(find.text('Failed candy'), findsNothing);
      expect(
        find.bySemanticsLabel('Remove Under \u20B950 filter'),
        findsOneWidget,
      );

      // Remove Under ₹50 chip -> Bus ticket reappears
      await tester.tap(find.bySemanticsLabel('Remove Under \u20B950 filter'));
      await tester.pumpAndSettle();
      expect(find.text('Bus ticket'), findsOneWidget);
    },
  );

  testWidgets(
    'Insights renders huge amounts at 200% text scale on 320x640 with zero overflow or truncation',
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
          amount: Money.fromPaise(99999999999),
          occurredOn: LocalDate(2026, 11, 3),
          accountId: upi.id,
          note: 'Huge expense',
        ),
        newCategory: const NewCategoryInput(name: 'Property'),
      );

      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            initialAppearanceProvider.overrideWithValue(KAppearanceMode.dark),
            appearanceRepositoryProvider.overrideWithValue(
              InMemoryAppearanceRepository(initial: KAppearanceMode.dark),
            ),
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
          matching: find.bySemanticsLabel('Insights'),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('\u2212\u20B999,99,99,999.99'), findsWidgets);
      expect(find.text('Your first record: 3 Nov'), findsOneWidget);
      // Only one month exists -> no comparison card
      expect(find.textContaining('vs '), findsNothing);
    },
  );
}
