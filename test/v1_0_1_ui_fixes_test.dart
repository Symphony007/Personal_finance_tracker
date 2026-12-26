import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/categories/categories_screen.dart';
import 'package:koshya/features/insights/insights_screen.dart';
import 'package:koshya/features/transactions/activity_controller.dart';
import 'package:koshya/features/transactions/activity_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

class _DelayedTransactionsRepo implements TransactionRepository {
  _DelayedTransactionsRepo(this._inner);

  final TransactionRepository _inner;
  final StreamController<List<Transaction>> _txController =
      StreamController<List<Transaction>>.broadcast();
  final List<StreamController<ActivityPage>> _activityControllers = [];

  void emitTransactions(List<Transaction> items) {
    _txController.add(items);
  }

  Future<void> dispose() async {
    await _txController.close();
    for (final c in _activityControllers) {
      if (!c.isClosed) await c.close();
    }
  }

  @override
  Stream<List<Transaction>> watchTransactions([
    TransactionQueryFilter filter = const TransactionQueryFilter(),
  ]) => _txController.stream;

  @override
  Stream<List<Transaction>> watchRecent({int limit = 10}) =>
      _txController.stream.map((list) => list.take(limit).toList());

  @override
  Stream<ActivityPage> watchActivity(
    ActivityQuery query, {
    required int limit,
  }) {
    final c = StreamController<ActivityPage>.broadcast();
    _activityControllers.add(c);
    // Intentionally never emits immediately so tests observe loading state.
    return c.stream;
  }

  @override
  Future<Transaction?> getById(String id, {bool includeDeleted = false}) =>
      _inner.getById(id, includeDeleted: includeDeleted);

  @override
  Future<SaveTransactionResult> saveTransaction(
    TransactionDraft draft, {
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
  }) => _inner.saveTransaction(
    draft,
    newCategory: newCategory,
    rejectedCategoryId: rejectedCategoryId,
  );

  @override
  Future<TransactionActionResult> softDelete(String id) =>
      _inner.softDelete(id);

  @override
  Future<TransactionActionResult> undoDelete(String id) =>
      _inner.undoDelete(id);

  @override
  Future<TransactionActionResult> markVoided(String id) =>
      _inner.markVoided(id);

  @override
  Future<TransactionActionResult> unmarkVoided(String id) =>
      _inner.unmarkVoided(id);
}

Widget _wrapShell({
  required KoshyaRepositories repos,
  required Clock clock,
  TransactionRepository? txOverride,
}) {
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      clockProvider.overrideWithValue(clock),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(
        txOverride ?? repos.transactions,
      ),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: const KoshyaApp(),
  );
}

Widget _wrapScreen({
  required KoshyaRepositories repos,
  required Clock clock,
  required Widget child,
  TransactionRepository? txOverride,
}) {
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      clockProvider.overrideWithValue(clock),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(
        txOverride ?? repos.transactions,
      ),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: MaterialApp(
      theme: KoshyaTheme.dark,
      home: Scaffold(backgroundColor: KColors.dark.canvas, body: child),
    ),
  );
}

void main() {
  final fixedClock = FixedClock(
    utcNow: DateTime.utc(2026, 12, 26, 10, 0),
    today: LocalDate(2026, 12, 26),
  );

  group('Empty states on the four main tabs have no icons', () {
    testWidgets(
      'Home, Activity (empty & no-results), and Insights omit icon circles while keeping text and actions',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        await repos.accounts.ensureDefaults();

        await tester.pumpWidget(_wrapShell(repos: repos, clock: fixedClock));
        await tester.pumpAndSettle();

        // Home tab empty state.
        final homeEmpty = find.byType(KEmptyState);
        expect(homeEmpty, findsOneWidget);
        expect(find.text('No transactions yet'), findsOneWidget);
        expect(
          find.descendant(of: homeEmpty, matching: find.byType(KIcon)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: homeEmpty,
            matching: find.byType(KGlassControlSurface),
          ),
          findsNothing,
        );

        // Activity tab empty state.
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Activity'),
          ),
        );
        await tester.pumpAndSettle();
        final activityEmpty = find.byType(KEmptyState);
        expect(activityEmpty, findsOneWidget);
        expect(find.text('Nothing to review yet'), findsOneWidget);
        expect(find.text('Add transaction'), findsOneWidget);
        expect(
          find.descendant(of: activityEmpty, matching: find.byType(KIcon)),
          findsNothing,
        );

        // Activity no-results state.
        await tester.enterText(find.byType(TextField), 'no-match');
        await tester.pump(KMotion.fastIn);
        await tester.pumpAndSettle();
        final activityNoResults = find.byType(KEmptyState);
        expect(activityNoResults, findsOneWidget);
        expect(find.text('Nothing here'), findsOneWidget);
        expect(find.text('Clear filters'), findsOneWidget);
        expect(
          find.descendant(of: activityNoResults, matching: find.byType(KIcon)),
          findsNothing,
        );

        // Insights tab empty state (Spent & Received).
        await tester.tap(
          find.descendant(
            of: find.byType(KFloatingTabBar),
            matching: find.bySemanticsLabel('Insights'),
          ),
        );
        await tester.pumpAndSettle();
        final insightsSpentEmpty = find.byType(KEmptyState);
        expect(insightsSpentEmpty, findsOneWidget);
        expect(find.text('No spending yet'), findsOneWidget);
        expect(
          find.descendant(of: insightsSpentEmpty, matching: find.byType(KIcon)),
          findsNothing,
        );

        final insightsSegment = find.descendant(
          of: find.byType(InsightsScreen),
          matching: find.text('Received'),
        );
        await tester.tap(insightsSegment.first);
        await tester.pumpAndSettle();
        final insightsReceivedEmpty = find.byType(KEmptyState);
        expect(insightsReceivedEmpty, findsOneWidget);
        expect(find.text('Nothing received yet'), findsOneWidget);
        expect(
          find.descendant(
            of: insightsReceivedEmpty,
            matching: find.byType(KIcon),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('KEmptyState still renders explicit icon for non-tab screens', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: const Scaffold(
            body: KEmptyState(
              icon: KIcon('lock', size: KSpace.xxl),
              title: 'Locked',
              message: 'Unlock to continue.',
            ),
          ),
        ),
      );
      expect(find.byType(KIcon), findsOneWidget);
      expect(find.byType(KGlassControlSurface), findsOneWidget);
    });
  });

  group('Activity filter switching shows no skeleton flash or stale rows', () {
    testWidgets(
      'switching All / Spent / Received / Transfers, search, and Load more never flashes KSkeletonRow or stale rows',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        // Seed enough expenses for paging + income + transfer.
        for (var i = 1; i <= 55; i++) {
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(100 + i),
              occurredOn: LocalDate(2026, 12, 26).addDays(-(i % 20)),
              accountId: cash.id,
              note: 'Coffee $i',
            ),
          );
        }
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.income,
            amount: Money.fromRupees(50000),
            occurredOn: LocalDate(2026, 12, 26),
            accountId: upi.id,
            note: 'Salary credit',
          ),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(2000),
            occurredOn: LocalDate(2026, 12, 26),
            accountId: upi.id,
            toAccountId: cash.id,
            note: 'ATM withdrawal',
          ),
        );

        await tester.pumpWidget(
          _wrapScreen(
            repos: repos,
            clock: fixedClock,
            child: const ActivityScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary credit'), findsOneWidget);
        expect(find.text('ATM withdrawal'), findsOneWidget);

        // Switch to Spent: check immediately on the very next frame!
        await tester.tap(find.text('Spent'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary credit'), findsNothing);
        expect(find.text('ATM withdrawal'), findsNothing);
        expect(find.textContaining('Coffee'), findsWidgets);

        // Switch to Received: check immediately on the very next frame!
        await tester.tap(find.text('Received'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary credit'), findsOneWidget);
        expect(find.text('ATM withdrawal'), findsNothing);
        expect(find.textContaining('Coffee'), findsNothing);

        // Switch to Transfers: check immediately on the very next frame!
        await tester.tap(find.text('Transfers'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('ATM withdrawal'), findsOneWidget);
        expect(find.text('Salary credit'), findsNothing);
        expect(find.textContaining('Coffee'), findsNothing);

        // Back to All and search: check immediately after debounce fires!
        await tester.tap(find.text('All'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary credit'), findsOneWidget);
        expect(find.text('ATM withdrawal'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Salary');
        await tester.pump(KMotion.fastIn);
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary credit'), findsOneWidget);
        expect(find.text('ATM withdrawal'), findsNothing);
        expect(find.textContaining('Coffee'), findsNothing);

        // Clear search, scroll down, trigger Load more: zero skeleton flash.
        await tester.tap(find.bySemanticsLabel('Clear search'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary credit'), findsOneWidget);

        // Scroll to bottom to trigger auto Load more (57 rows > page size 50):
        // verify zero skeleton flash and scroll offset stays put.
        final scrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        final scrollState = tester.state<ScrollableState>(scrollable);
        final firstBottom = scrollState.position.maxScrollExtent;
        scrollState.position.jumpTo(firstBottom);
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(scrollState.position.pixels, firstBottom);
        expect(scrollState.position.maxScrollExtent, greaterThan(firstBottom));

        // Scroll to a modest offset where the segmented control is still
        // visible, then switch to Transfers: resets cleanly to top (0).
        scrollState.position.jumpTo(80);
        await tester.pump();
        await tester.tap(find.text('Transfers'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(scrollState.position.pixels, 0.0);
        expect(find.text('ATM withdrawal'), findsOneWidget);
      },
    );

    testWidgets(
      'Activity shows skeleton on genuine first load only, never after initial data arrives',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final delayedRepo = _DelayedTransactionsRepo(repos.transactions);
        addTearDown(delayedRepo.dispose);

        await tester.pumpWidget(
          _wrapScreen(
            repos: repos,
            clock: fixedClock,
            txOverride: delayedRepo,
            child: const ActivityScreen(),
          ),
        );
        await tester.pump();

        // Genuine first load shows skeleton.
        expect(find.byType(KSkeletonRow), findsWidgets);

        final now = fixedClock.nowUtc();
        delayedRepo.emitTransactions([
          Transaction(
            id: 'tx_1',
            type: TransactionType.expense,
            status: TransactionStatus.confirmed,
            amount: Money.fromRupees(250),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Tea',
            source: TransactionSource.manual,
            createdAt: now,
            updatedAt: now,
          ),
          Transaction(
            id: 'tx_2',
            type: TransactionType.income,
            status: TransactionStatus.confirmed,
            amount: Money.fromRupees(1000),
            occurredOn: fixedClock.today(),
            accountId: upi.id,
            note: 'Refund bonus',
            source: TransactionSource.manual,
            createdAt: now,
            updatedAt: now,
          ),
        ]);
        await tester.pumpAndSettle();

        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Tea'), findsOneWidget);
        expect(find.text('Refund bonus'), findsOneWidget);

        // Even though delayedRepo.watchActivity never emits, switching filters
        // updates synchronously with zero skeleton flash and zero stale rows!
        await tester.tap(find.text('Received'));
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Refund bonus'), findsOneWidget);
        expect(find.text('Tea'), findsNothing);
      },
    );

    testWidgets(
      'Insights and Categories segmented controls switch without skeleton flash or stale rows',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);

        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(300),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Lunch',
          ),
          newCategory: const NewCategoryInput(name: 'Food'),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.income,
            amount: Money.fromRupees(9000),
            occurredOn: fixedClock.today(),
            accountId: cash.id,
            note: 'Paycheck',
          ),
          newCategory: const NewCategoryInput(name: 'Salary'),
        );

        await tester.pumpWidget(
          _wrapScreen(
            repos: repos,
            clock: fixedClock,
            child: const InsightsScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('Salary'), findsNothing);

        await tester.tap(find.text('Received').first);
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary'), findsOneWidget);
        expect(find.text('Food'), findsNothing);

        await tester.pumpWidget(
          _wrapScreen(
            repos: repos,
            clock: fixedClock,
            child: const CategoriesScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Food'), findsOneWidget);
        expect(find.text('Salary'), findsNothing);

        await tester.tap(find.text('Received').first);
        await tester.pump();
        expect(find.byType(KSkeletonRow), findsNothing);
        expect(find.text('Salary'), findsOneWidget);
        expect(find.text('Food'), findsNothing);
      },
    );

    test('filterActivityPage matches watchActivity across filters, refunds, and search', () async {
      final repos = await createInMemoryRepositories(clock: fixedClock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      final foodSave = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(450, 50),
          occurredOn: LocalDate(2026, 12, 20),
          accountId: upi.id,
          note: 'Dinner at cafe',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
      ) as SaveTransactionSuccess;
      final foodId = foodSave.resolvedCategory!.id;

      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.refund,
          amount: Money.fromRupees(100),
          occurredOn: LocalDate(2026, 12, 22),
          accountId: upi.id,
          refundOfId: foodSave.transaction.id,
          note: 'Cashback',
        ),
      );
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(35),
          occurredOn: LocalDate(2026, 12, 23),
          accountId: cash.id,
          note: 'Chai',
        ),
      );
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(5000),
          occurredOn: LocalDate(2026, 12, 24),
          accountId: upi.id,
          note: 'Freelance',
        ),
      );
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.transfer,
          amount: Money.fromRupees(1000),
          occurredOn: LocalDate(2026, 12, 25),
          accountId: upi.id,
          toAccountId: cash.id,
          note: 'Self transfer',
        ),
      );
      final voided = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(40),
          occurredOn: LocalDate(2026, 12, 26),
          accountId: upi.id,
          note: 'Failed auto',
        ),
      ) as SaveTransactionSuccess;
      await repos.transactions.markVoided(voided.transaction.id);

      final allTxs = await repos.transactions.watchTransactions().first;
      final cats = await repos.categories
          .watchCategories(includeArchived: true)
          .first;
      final catsById = {for (final c in cats) c.id: c};

      final queries = <ActivityQuery>[
        const ActivityQuery(),
        const ActivityQuery(kind: ActivityKindFilter.spent),
        const ActivityQuery(kind: ActivityKindFilter.received),
        const ActivityQuery(kind: ActivityKindFilter.transfer),
        const ActivityQuery(
          kind: ActivityKindFilter.spent,
          includeLinkedRefunds: true,
          confirmedOnly: true,
        ),
        ActivityQuery(
          kind: ActivityKindFilter.spent,
          categoryFilter: SpecificCategoryFilter(foodId),
          includeLinkedRefunds: true,
          confirmedOnly: true,
        ),
        ActivityQuery(
          kind: ActivityKindFilter.spent,
          categoryFilter: SpecificCategoryFilter(foodId),
          includeLinkedRefunds: true,
          searchText: 'dining',
        ),
        const ActivityQuery(
          kind: ActivityKindFilter.spent,
          confirmedOnly: true,
          maxAmountPaiseExclusive: 5000,
        ),
        const ActivityQuery(categoryFilter: NeedsCategoryFilter()),
        const ActivityQuery(searchText: '450.5'),
        ActivityQuery(
          dateRange: DateRange(
            start: LocalDate(2026, 12, 22),
            end: LocalDate(2026, 12, 24),
          ),
        ),
      ];

      for (final q in queries) {
        for (final limit in [2, 50]) {
          final repoPage = await repos.transactions
              .watchActivity(q, limit: limit)
              .first;
          final syncPage = filterActivityPage(
            transactions: allTxs,
            categoriesById: catsById,
            query: q,
            limit: limit,
          );
          expect(
            syncPage.hasMore,
            repoPage.hasMore,
            reason: 'hasMore $q/$limit',
          );
          expect(
            syncPage.items.map((t) => t.id).toList(),
            repoPage.items.map((t) => t.id).toList(),
            reason: 'items $q/$limit',
          );
        }
      }
    });
  });
}
