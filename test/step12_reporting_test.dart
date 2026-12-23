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

Transaction _tx({
  required String id,
  required TransactionType type,
  required int paise,
  required LocalDate on,
  String? categoryId,
  String? refundOfId,
  String? toAccountId,
  TransactionStatus status = TransactionStatus.confirmed,
  DateTime? deletedAt,
}) {
  final ts = DateTime.utc(on.year, on.month, on.day, 12, 0);
  return Transaction(
    id: id,
    type: type,
    status: status,
    amount: Money.fromPaise(paise),
    occurredOn: on,
    accountId: 'acc-upi',
    toAccountId: toAccountId,
    categoryId: categoryId,
    refundOfId: refundOfId,
    note: id,
    source: TransactionSource.manual,
    createdAt: ts,
    updatedAt: ts,
    deletedAt: deletedAt,
  );
}

void main() {
  test('monthly_summary.dart stays pure Dart (no Flutter imports)', () {
    final src = File('lib/domain/reporting/monthly_summary.dart')
        .readAsStringSync();
    final codeOnly = src
        .split('\n')
        .where((line) => !line.trimLeft().startsWith('//'))
        .join('\n');
    expect(codeOnly.contains('package:flutter/'), isFalse);
    expect(codeOnly.contains('package:material_ui/'), isFalse);
    expect(RegExp(r'\bdouble\b').hasMatch(codeOnly), isFalse);
  });

  group('HLD 7.1 reporting table rules', () {
    test('handles every record type, cross-month refund category, and Net = Received - Spent', () {
      final today = LocalDate(2026, 11, 20);
      final txs = <Transaction>[
        // Previous month expense (Food) that gets refunded in Nov.
        _tx(
          id: 'exp-oct-food',
          type: TransactionType.expense,
          paise: 100000, // ₹1,000
          on: LocalDate(2026, 10, 28),
          categoryId: 'cat-food',
        ),
        // Nov confirmed expense (Food): ₹2,000
        _tx(
          id: 'exp-nov-food',
          type: TransactionType.expense,
          paise: 200000,
          on: LocalDate(2026, 11, 2),
          categoryId: 'cat-food',
        ),
        // Nov uncategorised expense: ₹500 ("Needs category")
        _tx(
          id: 'exp-nov-uncat',
          type: TransactionType.expense,
          paise: 50000,
          on: LocalDate(2026, 11, 5),
        ),
        // Nov small spend (< ₹50): ₹49.50
        _tx(
          id: 'exp-nov-small',
          type: TransactionType.expense,
          paise: 4950,
          on: LocalDate(2026, 11, 6),
          categoryId: 'cat-food',
        ),
        // Nov income: ₹5,000
        _tx(
          id: 'inc-nov',
          type: TransactionType.income,
          paise: 500000,
          on: LocalDate(2026, 11, 3),
          categoryId: 'cat-salary',
        ),
        // Nov transfer (excluded from Spent, Received, categories): ₹3,000
        _tx(
          id: 'trf-nov',
          type: TransactionType.transfer,
          paise: 300000,
          on: LocalDate(2026, 11, 4),
          toAccountId: 'acc-cash',
        ),
        // Nov refund of Oct Food expense with categoryId == null -> must
        // reduce Nov Spent under cat-food (original category), never Received!
        _tx(
          id: 'ref-nov-food',
          type: TransactionType.refund,
          paise: 40000, // ₹400
          on: LocalDate(2026, 11, 7),
          refundOfId: 'exp-oct-food',
        ),
        // Nov voided expense (excluded): ₹999
        _tx(
          id: 'void-nov',
          type: TransactionType.expense,
          paise: 99900,
          on: LocalDate(2026, 11, 8),
          categoryId: 'cat-food',
          status: TransactionStatus.voided,
        ),
        // Nov soft-deleted expense (excluded): ₹888
        _tx(
          id: 'del-nov',
          type: TransactionType.expense,
          paise: 88800,
          on: LocalDate(2026, 11, 9),
          categoryId: 'cat-food',
          deletedAt: DateTime.utc(2026, 11, 10),
        ),
      ];

      // Pending detection is a separate domain type, never passed into reporting.
      final pending = PendingDetection(
        id: 'pend-1',
        amount: Money.fromRupees(777),
        direction: PendingDetectionDirection.debit,
        occurredOn: LocalDate(2026, 11, 10),
        counterparty: 'Merchant',
        reference: 'ref-1',
        state: PendingDetectionState.pending,
      );
      expect(pending.amount.paise, 77700);

      final summary = computeMonthlySummary(
        transactions: txs,
        month: YearMonth(2026, 11),
        today: today,
      );

      // Gross = 2000 + 500 + 49.50 = ₹2,549.50 (254950)
      // Refund = ₹400 (40000) -> Net Spent = ₹2,149.50 (214950)
      expect(summary.grossExpensesPaise, 254950);
      expect(summary.refundsPaise, 40000);
      expect(summary.spentPaise, 214950);
      expect(summary.receivedPaise, 500000);
      expect(summary.netPaise, 500000 - 214950);
      // Daily bars stay gross (HLD D12) while spentThroughDay nets refunds!
      expect(summary.dailySpentPaise[1], 200000); // day 2
      expect(summary.dailyRefundsPaise[6], 40000); // day 7
      expect(summary.spentThroughDay(6), 254950);
      expect(summary.spentThroughDay(7), 214950);
      expect(summary.smallSpendsCount, 1);
      expect(summary.smallSpendsTotalPaise, 4950);

      // Categories: cat-food = 2000 + 49.50 - 400 = 1649.50; null = 500.
      final foodRow = summary.categories.firstWhere(
        (c) => c.categoryId == 'cat-food',
      );
      final uncatRow = summary.categories.firstWhere(
        (c) => c.categoryId == null,
      );
      expect(foodRow.amountPaise, 164950);
      expect(uncatRow.amountPaise, 50000);
      expect(foodRow.percent + uncatRow.percent, 100);
    });
  });

  group('Edge cases, month navigation, and Home derived figures', () {
    test('month boundaries, leap day, year change, and navigation bounds', () {
      final txs = <Transaction>[
        _tx(
          id: 'leap-2024',
          type: TransactionType.expense,
          paise: 12000,
          on: LocalDate(2024, 2, 29),
        ),
        _tx(
          id: 'dec-2025',
          type: TransactionType.expense,
          paise: 25000,
          on: LocalDate(2025, 12, 31),
        ),
        _tx(
          id: 'jan-2026',
          type: TransactionType.expense,
          paise: 30000,
          on: LocalDate(2026, 1, 1),
        ),
        // Earlier voided/deleted rows must NOT push earliest month back.
        _tx(
          id: 'old-void',
          type: TransactionType.expense,
          paise: 10000,
          on: LocalDate(2023, 1, 1),
          status: TransactionStatus.voided,
        ),
        _tx(
          id: 'old-del',
          type: TransactionType.expense,
          paise: 10000,
          on: LocalDate(2022, 1, 1),
          deletedAt: DateTime.utc(2022, 1, 2),
        ),
      ];

      final feb2024 = computeMonthlySummary(
        transactions: txs,
        month: YearMonth(2024, 2),
        today: LocalDate(2026, 1, 15),
      );
      expect(feb2024.dailySpentPaise.length, 29);
      expect(feb2024.dailySpentPaise[28], 12000);
      expect(feb2024.spentPaise, 12000);

      final dec2025 = computeMonthlySummary(
        transactions: txs,
        month: YearMonth(2025, 12),
        today: LocalDate(2026, 1, 15),
      );
      final jan2026 = computeMonthlySummary(
        transactions: txs,
        month: YearMonth(2026, 1),
        today: LocalDate(2026, 1, 15),
      );
      expect(dec2025.spentPaise, 25000);
      expect(jan2026.spentPaise, 30000);

      final months = availableMonths(
        transactions: txs,
        today: LocalDate(2026, 1, 15),
      );
      expect(months.first, YearMonth(2024, 2));
      expect(months.last, YearMonth(2026, 1));
      expect(canNavigatePreviousMonth(months, YearMonth(2024, 2)), isFalse);
      expect(canNavigateNextMonth(months, YearMonth(2024, 2)), isTrue);
      expect(canNavigatePreviousMonth(months, YearMonth(2026, 1)), isTrue);
      expect(canNavigateNextMonth(months, YearMonth(2026, 1)), isFalse);
    });

    test('empty month, day 1, negative net spent (refunds > spend), prev-month refund delta, and huge Indian amounts', () {
      final today = LocalDate(2026, 11, 1);

      // Empty month -> no per-day average, no delta, no projection.
      final empty = computeMonthlySummary(
        transactions: const [],
        month: YearMonth(2026, 11),
        today: today,
      );
      expect(empty.spentPaise, 0);
      expect(empty.receivedPaise, 0);
      expect(empty.netPaise, 0);
      expect(empty.dailyAverage, isNull);
      expect(empty.projectedMonthEndPaise, isNull);
      expect(
        computeMonthOverMonthDeltaPercent(current: empty, previous: null),
        isNull,
      );

      // Day 1 with spending -> daily average defined, projection suppressed.
      final day1 = computeMonthlySummary(
        transactions: [
          _tx(
            id: 'd1',
            type: TransactionType.expense,
            paise: 50000,
            on: LocalDate(2026, 11, 1),
          ),
        ],
        month: YearMonth(2026, 11),
        today: LocalDate(2026, 11, 1),
      );
      expect(day1.activeDays, 1);
      expect(day1.dailyAverage, Money.fromRupees(500));
      expect(day1.projectedMonthEndPaise, isNull);

      // Refunds larger than spending -> negative net Spent formats with true minus.
      final refundHeavy = computeMonthlySummary(
        transactions: [
          _tx(
            id: 'e1',
            type: TransactionType.expense,
            paise: 50000,
            on: LocalDate(2026, 11, 2),
          ),
          _tx(
            id: 'r1',
            type: TransactionType.refund,
            paise: 120000,
            on: LocalDate(2026, 11, 3),
            refundOfId: 'e1',
          ),
        ],
        month: YearMonth(2026, 11),
        today: LocalDate(2026, 11, 10),
      );
      expect(refundHeavy.spentPaise, -70000);
      expect(refundHeavy.spent.format(), '\u2212\u20B9700');
      expect(
        Money.fromPaise(-refundHeavy.spentPaise).formatSigned(),
        '+\u20B9700',
      );
      expect(refundHeavy.dailyAverage, isNull);
      expect(refundHeavy.projectedMonthEndPaise, isNull);

      // Previous month with refund on day 5 -> delta uses NET spent through day 10.
      final octPrev = computeMonthlySummary(
        transactions: [
          _tx(
            id: 'oe1',
            type: TransactionType.expense,
            paise: 100000,
            on: LocalDate(2026, 10, 2),
          ),
          _tx(
            id: 'or1',
            type: TransactionType.refund,
            paise: 50000,
            on: LocalDate(2026, 10, 5),
            refundOfId: 'oe1',
          ),
        ],
        month: YearMonth(2026, 10),
        today: LocalDate(2026, 11, 10),
      );
      final novCur = computeMonthlySummary(
        transactions: [
          _tx(
            id: 'ne1',
            type: TransactionType.expense,
            paise: 75000,
            on: LocalDate(2026, 11, 3),
          ),
        ],
        month: YearMonth(2026, 11),
        today: LocalDate(2026, 11, 10),
      );
      // Oct net through day 10 = ₹500; Nov = ₹750 -> +50% (NOT -25%!).
      expect(
        computeMonthOverMonthDeltaPercent(current: novCur, previous: octPrev),
        50,
      );
      expect(
        computeMonthOverMonthDeltaPercent(
          current: novCur,
          previous: refundHeavy,
        ),
        isNull,
      );
      expect(novCur.projectedMonthEndPaise, (75000 * 30) ~/ 10);

      // Very large amount & Indian digit grouping.
      final huge = computeMonthlySummary(
        transactions: [
          _tx(
            id: 'big',
            type: TransactionType.income,
            paise: 99999999999,
            on: LocalDate(2026, 11, 4),
          ),
        ],
        month: YearMonth(2026, 11),
        today: LocalDate(2026, 11, 10),
      );
      expect(huge.receivedPaise, 99999999999);
      expect(huge.received.format(), '\u20B999,99,99,999.99');
    });
  });

  test(
    'InMemory and Drift repositories yield identical MonthlySummary totals',
    () async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final tempDir = Directory.systemTemp.createTempSync(
        'koshya_report_parity_',
      );
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final memRepos = await createInMemoryRepositories(
        clock: clock,
        idGenerator: RandomUuidGenerator(),
      );
      final driftDb = KoshyaDatabase(
        NativeDatabase(File(p.join(tempDir.path, 'parity.sqlite'))),
        clock: clock,
        idGenerator: RandomUuidGenerator(),
      );
      final driftRepos = createDriftRepositories(driftDb);
      addTearDown(() async {
        await memRepos.dispose();
        await driftRepos.dispose();
      });

      Future<void> seed(KoshyaRepositories r) async {
        final accs = await r.accounts.ensureDefaults();
        final upi = accs.firstWhere((a) => a.kind == AccountKind.upi);
        final cash = accs.firstWhere((a) => a.kind == AccountKind.cash);

        final octExp = await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(1200),
            occurredOn: LocalDate(2026, 10, 20),
            accountId: upi.id,
            note: 'Order',
          ),
          newCategory: const NewCategoryInput(name: 'Shopping'),
        ) as SaveTransactionSuccess;
        await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(450, 50),
            occurredOn: LocalDate(2026, 11, 2),
            accountId: upi.id,
            note: 'Lunch',
          ),
          newCategory: const NewCategoryInput(name: 'Food'),
        );
        await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(30),
            occurredOn: LocalDate(2026, 11, 3),
            accountId: cash.id,
            note: 'Tea',
          ),
        );
        await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(200),
            occurredOn: LocalDate(2026, 11, 5),
            accountId: upi.id,
            refundOfId: octExp.transaction.id,
            note: 'Partial refund',
          ),
        );
        await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.income,
            amount: Money.fromRupees(50000),
            occurredOn: LocalDate(2026, 11, 1),
            accountId: upi.id,
            note: 'Salary',
          ),
          newCategory: const NewCategoryInput(name: 'Salary'),
        );
        await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(2000),
            occurredOn: LocalDate(2026, 11, 4),
            accountId: upi.id,
            toAccountId: cash.id,
            note: 'ATM',
          ),
        );
        final toVoid = await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(900),
            occurredOn: LocalDate(2026, 11, 6),
            accountId: upi.id,
            note: 'Failed',
          ),
        ) as SaveTransactionSuccess;
        await r.transactions.markVoided(toVoid.transaction.id);
        final toDel = await r.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(700),
            occurredOn: LocalDate(2026, 11, 7),
            accountId: upi.id,
            note: 'Oops',
          ),
        ) as SaveTransactionSuccess;
        await r.transactions.softDelete(toDel.transaction.id);
      }

      await seed(memRepos);
      await seed(driftRepos);

      final memTxs = await memRepos.transactions.watchTransactions().first;
      final driftTxs = await driftRepos.transactions.watchTransactions().first;
      final memSum = computeMonthlySummary(
        transactions: memTxs,
        month: YearMonth(2026, 11),
        today: clock.today(),
      );
      final driftSum = computeMonthlySummary(
        transactions: driftTxs,
        month: YearMonth(2026, 11),
        today: clock.today(),
      );

      expect(driftSum.spentPaise, memSum.spentPaise);
      expect(driftSum.spentPaise, 28050); // 450.50 + 30.00 - 200.00 = ₹280.50
      expect(driftSum.receivedPaise, memSum.receivedPaise);
      expect(driftSum.receivedPaise, 5000000);
      expect(driftSum.netPaise, memSum.netPaise);
      expect(driftSum.refundsPaise, memSum.refundsPaise);
      expect(driftSum.smallSpendsCount, memSum.smallSpendsCount);
      expect(driftSum.dailySpentPaise, memSum.dailySpentPaise);
      expect(driftSum.dailyRefundsPaise, memSum.dailyRefundsPaise);
      expect(driftSum.dailyReceivedPaise, memSum.dailyReceivedPaise);
    },
  );

  testWidgets(
    'Home hides per-day rate when month is empty and Insights shows Refunds note when refunds > 0',
    (tester) async {
      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 11, 14, 12, 0),
        today: LocalDate(2026, 11, 14),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);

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

      expect(find.textContaining(' a day'), findsNothing);

      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
      final exp = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(500),
          occurredOn: LocalDate(2026, 11, 2),
          accountId: upi.id,
          note: 'Jacket',
        ),
      ) as SaveTransactionSuccess;
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(200),
          occurredOn: LocalDate(2026, 11, 4),
          accountId: upi.id,
          refundOfId: exp.transaction.id,
          note: 'Partial return',
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byType(KFloatingTabBar),
          matching: find.bySemanticsLabel('Insights'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Refunds: \u2212\u20B9200'), findsOneWidget);
    },
  );
}
