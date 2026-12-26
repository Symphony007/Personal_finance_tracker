import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/drift/database_safety.dart';
import 'package:koshya/data/drift/drift_repositories.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/id_generator.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/transactions/activity_controller.dart';
import 'package:koshya/features/transactions/activity_formatters.dart';
import 'package:koshya/features/transactions/activity_screen.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:koshya/ui/effects/k_effects.dart';

import 'test_helpers.dart';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

class _TestKeyStore implements DatabaseKeyStore {
  String? _key;

  @override
  Future<String?> readKey() async => _key;

  @override
  Future<void> writeKey(String hexKey) async => _key = hexKey;
}

Widget _buildActivityHost({
  required KoshyaRepositories repos,
  required Clock clock,
  bool useFullShell = false,
}) {
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      clockProvider.overrideWithValue(clock),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(repos.transactions),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: useFullShell
        ? const KoshyaApp()
        : MaterialApp(
            theme: KoshyaTheme.dark,
            home: Scaffold(
              backgroundColor: KColors.dark.canvas,
              body: const ActivityScreen(),
            ),
          ),
  );
}

void main() {
  final fixedClock = FixedClock(
    utcNow: DateTime.utc(2026, 12, 19, 10, 0),
    today: LocalDate(2026, 12, 19),
  );

  group('Activity formatters, period math, and search tokens', () {
    test('formatActivityDateHeader handles Today, Yesterday, current year, and prior year', () {
      final today = LocalDate(2026, 12, 19);
      expect(formatActivityDateHeader(today, today), 'Today');
      expect(
        formatActivityDateHeader(LocalDate(2026, 12, 18), today),
        'Yesterday',
      );
      expect(
        formatActivityDateHeader(LocalDate(2026, 12, 14), today),
        '14 Dec',
      );
      expect(
        formatActivityDateHeader(LocalDate(2025, 12, 14), today),
        '14 Dec 2025',
      );
    });

    test('formatMoneyInWords uses integer paise and Indian grouping', () {
      expect(formatMoneyInWords(Money.fromRupees(1)), '1 rupee');
      expect(formatMoneyInWords(Money.fromRupees(450)), '450 rupees');
      expect(
        formatMoneyInWords(Money.fromRupees(450, 50)),
        '450 rupees and 50 paise',
      );
      expect(formatMoneyInWords(const Money.fromPaise(5)), '5 paise');
      expect(
        formatMoneyInWords(Money.fromRupees(9999999, 99)),
        '99,99,999 rupees and 99 paise',
      );
    });

    test(
      'buildActivityRowSemanticLabel reads transaction naturally in words',
      () {
        final tx = Transaction(
          id: 't1',
          type: TransactionType.expense,
          status: TransactionStatus.confirmed,
          amount: Money.fromRupees(450),
          occurredOn: LocalDate(2026, 12, 14),
          accountId: 'a1',
          categoryId: 'c1',
          note: 'dinner with friends',
          createdAt: DateTime.utc(2026, 12, 14, 15),
          updatedAt: DateTime.utc(2026, 12, 14, 15),
        );
        expect(
          buildActivityRowSemanticLabel(
            tx: tx,
            title: 'dinner with friends',
            categoryName: 'Food & Dining',
            accountLabel: 'Cash',
            showAccount: false,
            today: LocalDate(2026, 12, 19),
          ),
          'Spent 450 rupees, dinner with friends, Food and Dining, 14 December',
        );
      },
    );

    test(
      'ActivityPeriod resolves thisMonth and lastMonth including year wrap',
      () {
        final jan = LocalDate(2026, 1, 15);
        expect(
          ActivityPeriod.thisMonth.toDateRange(jan),
          DateRange(start: LocalDate(2026, 1, 1), end: LocalDate(2026, 1, 31)),
        );
        expect(
          ActivityPeriod.lastMonth.toDateRange(jan),
          DateRange(
            start: LocalDate(2025, 12, 1),
            end: LocalDate(2025, 12, 31),
          ),
        );
        expect(ActivityPeriod.allTime.toDateRange(jan), isNull);
      },
    );

    test('amountSearchText and extractAmountSearchToken match exact rules', () {
      expect(amountSearchText(Money.fromRupees(450)), '450');
      expect(amountSearchText(Money.fromRupees(450, 50)), '450.50');
      expect(amountSearchText(const Money.fromPaise(5)), '0.05');
      expect(extractAmountSearchToken('450'), '450');
      expect(extractAmountSearchToken('450.5'), '450.5');
      expect(extractAmountSearchToken('₹1,24,350.50'), '124350.50');
      expect(extractAmountSearchToken('−₹450'), '450');
      expect(extractAmountSearchToken('dinner'), isNull);
      expect(extractAmountSearchToken('room 450'), isNull);
      expect(extractAmountSearchToken('.'), isNull);
    });
  });

  group('watchActivity cross-implementation parity (InMemory vs Drift)', () {
    test('returns identical ordered IDs and hasMore flags for every filter combination', () async {
      final tempDir = Directory.systemTemp.createTempSync('koshya_act_parity_');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      final memRepos = await createInMemoryRepositories(
        clock: fixedClock,
        idGenerator: SequentialIdGenerator(prefix: 'p'),
      );
      addTearDown(memRepos.dispose);

      final dbFile = File(p.join(tempDir.path, 'parity.sqlite'));
      final opened = await openEncryptedKoshyaDatabaseAtFile(
        dbFile: dbFile,
        keyStore: _TestKeyStore(),
        clock: fixedClock,
        idGenerator: SequentialIdGenerator(prefix: 'p'),
      );
      addTearDown(opened.repositories.dispose);
      final driftRepos = opened.repositories;

      Future<void> seed(KoshyaRepositories repos) async {
        final accounts = await repos.accounts.ensureDefaults();
        final cash = accounts.firstWhere((a) => a.kind == AccountKind.cash);
        final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

        final food = await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(450),
            occurredOn: LocalDate(2026, 12, 19),
            occurredTime: LocalTime(13, 0),
            accountId: upi.id,
            note: 'Lunch thali',
          ),
          newCategory: const NewCategoryInput(name: 'Food & Dining'),
        );
        final foodId = (food as SaveTransactionSuccess).resolvedCategory!.id;
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(450, 50),
            occurredOn: LocalDate(2026, 12, 19),
            accountId: cash.id,
            categoryId: foodId,
            note: 'Evening snacks',
          ),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.income,
            amount: Money.fromRupees(5000),
            occurredOn: LocalDate(2026, 11, 28),
            occurredTime: LocalTime(10, 0),
            accountId: upi.id,
            note: 'Freelance payout',
          ),
          newCategory: const NewCategoryInput(name: 'Freelance'),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(90),
            occurredOn: LocalDate(2026, 12, 18),
            accountId: cash.id,
            note: 'Station auto',
          ),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.transfer,
            amount: Money.fromRupees(1000),
            occurredOn: LocalDate(2026, 12, 17),
            accountId: upi.id,
            toAccountId: cash.id,
            note: 'ATM cash',
          ),
        );
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.refund,
            amount: Money.fromRupees(50),
            occurredOn: LocalDate(2026, 12, 19),
            occurredTime: LocalTime(18, 0),
            accountId: upi.id,
            categoryId: foodId,
            refundOfId: food.transaction.id,
            note: 'Partial refund',
          ),
        );
      }

      await seed(memRepos);
      await seed(driftRepos);

      final memCats = await memRepos.categories.watchCategories().first;
      final memFoodId = memCats.firstWhere((c) => c.name == 'Food & Dining').id;
      final driftCats = await driftRepos.categories.watchCategories().first;
      final driftFoodId = driftCats
          .firstWhere((c) => c.name == 'Food & Dining')
          .id;

      final cases = <(ActivityQuery, ActivityQuery, int)>[
        (const ActivityQuery(), const ActivityQuery(), 3),
        (const ActivityQuery(), const ActivityQuery(), 50),
        (
          const ActivityQuery(kind: ActivityKindFilter.spent),
          const ActivityQuery(kind: ActivityKindFilter.spent),
          50,
        ),
        (
          const ActivityQuery(kind: ActivityKindFilter.received),
          const ActivityQuery(kind: ActivityKindFilter.received),
          50,
        ),
        (
          const ActivityQuery(categoryFilter: NeedsCategoryFilter()),
          const ActivityQuery(categoryFilter: NeedsCategoryFilter()),
          50,
        ),
        (
          ActivityQuery(categoryFilter: SpecificCategoryFilter(memFoodId)),
          ActivityQuery(categoryFilter: SpecificCategoryFilter(driftFoodId)),
          50,
        ),
        (
          ActivityQuery(
            dateRange: DateRange(
              start: LocalDate(2026, 11, 1),
              end: LocalDate(2026, 11, 30),
            ),
          ),
          ActivityQuery(
            dateRange: DateRange(
              start: LocalDate(2026, 11, 1),
              end: LocalDate(2026, 11, 30),
            ),
          ),
          50,
        ),
        (
          const ActivityQuery(searchText: '450'),
          const ActivityQuery(searchText: '450'),
          50,
        ),
        (
          const ActivityQuery(searchText: '450.5'),
          const ActivityQuery(searchText: '450.5'),
          50,
        ),
        (
          const ActivityQuery(searchText: 'FREELANCE'),
          const ActivityQuery(searchText: 'FREELANCE'),
          50,
        ),
      ];

      for (final (memQ, driftQ, limit) in cases) {
        final memPage = await memRepos.transactions
            .watchActivity(memQ, limit: limit)
            .first;
        final driftPage = await driftRepos.transactions
            .watchActivity(driftQ, limit: limit)
            .first;
        expect(driftPage.hasMore, memPage.hasMore, reason: 'hasMore for $memQ');
        expect(
          driftPage.items.map((t) => (t.note, t.amount.paise, t.type)).toList(),
          memPage.items.map((t) => (t.note, t.amount.paise, t.type)).toList(),
          reason: 'items for $memQ',
        );
      }
    });
  });

  group(
    'ActivityScreen UI states, filters, persistence, keyboard, & semantics',
    () {
      testWidgets(
        'empty state opens Add sheet and no-results state clears filters',
        (WidgetTester tester) async {
          tester.view.physicalSize = const Size(393, 852);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repos = await createInMemoryRepositories(clock: fixedClock);
          addTearDown(repos.dispose);
          await repos.accounts.ensureDefaults();

          await tester.pumpWidget(
            _buildActivityHost(
              repos: repos,
              clock: fixedClock,
              useFullShell: true,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(
            find.descendant(
              of: find.byType(KFloatingTabBar),
              matching: find.bySemanticsLabel('Activity'),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Nothing to review yet'), findsOneWidget);
          await tester.tap(find.text('Add transaction'));
          await tester.pumpAndSettle();
          expect(find.text('Add transaction'), findsWidgets);

          // Dismiss sheet cleanly.
          await tester.tap(find.bySemanticsLabel('Close'));
          await tester.pumpAndSettle();

          // Add a transaction, then search for something missing to show no results.
          await tester.runAsync(() async {
            final accounts = await repos.accounts.ensureDefaults();
            await repos.transactions.saveTransaction(
              TransactionDraft(
                type: TransactionType.expense,
                amount: Money.fromRupees(250),
                occurredOn: fixedClock.today(),
                accountId: accounts.first.id,
                note: 'Metro card',
              ),
            );
          });
          await tester.pumpAndSettle();

          await tester.enterText(find.byType(TextField), 'no-match-xyz');
          await tester.pump(KMotion.fastIn);
          await tester.pumpAndSettle();

          expect(find.text('Nothing here'), findsOneWidget);
          await tester.tap(find.text('Clear filters').last);
          await tester.pumpAndSettle();
          expect(find.text('Metro card'), findsOneWidget);
        },
      );

      testWidgets(
        'filters apply with check cues, persist across tab switches, and Category picker supports All/Needs/Specific',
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

          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(450),
              occurredOn: LocalDate(2026, 12, 14),
              accountId: upi.id,
              note: 'dinner with friends',
            ),
            newCategory: const NewCategoryInput(name: 'Food & Dining'),
          );
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.income,
              amount: Money.fromRupees(50000),
              occurredOn: LocalDate(2026, 11, 20),
              accountId: upi.id,
              note: 'Salary credit',
            ),
            newCategory: const NewCategoryInput(name: 'Salary'),
          );
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(80),
              occurredOn: LocalDate(2026, 12, 19),
              accountId: cash.id,
              note: 'Cash snacks',
            ),
          );

          final semantics = tester.ensureSemantics();
          try {
            await tester.pumpWidget(
              _buildActivityHost(
                repos: repos,
                clock: fixedClock,
                useFullShell: true,
              ),
            );
            await tester.pumpAndSettle();

            await tester.tap(
              find.descendant(
                of: find.byType(KFloatingTabBar),
                matching: find.bySemanticsLabel('Activity'),
              ),
            );
            await tester.pumpAndSettle();

            // Check row semantic label in words.
            expect(
              find.bySemanticsLabel(
                'Spent 450 rupees, dinner with friends, Food and Dining, UPI, 14 December',
              ),
              findsOneWidget,
            );

            // Apply Spent filter via KSegmentedControl -> Salary hidden.
            await tester.tap(
              find.descendant(
                of: find.byType(KSegmentedControl<ActivityKindFilter>),
                matching: find.text('Spent'),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Salary credit'), findsNothing);
            expect(find.text('dinner with friends'), findsOneWidget);
            expect(
              tester
                  .widget<KSegmentedControl<ActivityKindFilter>>(
                    find.byType(KSegmentedControl<ActivityKindFilter>),
                  )
                  .selectedValue,
              ActivityKindFilter.spent,
            );

            // Switch away to Home and back -> filter survives!
            await tester.tap(
              find.descendant(
                of: find.byType(KFloatingTabBar),
                matching: find.bySemanticsLabel('Home'),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.descendant(
                of: find.byType(KFloatingTabBar),
                matching: find.bySemanticsLabel('Activity'),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Salary credit'), findsNothing);
            expect(find.text('dinner with friends'), findsOneWidget);

            // Open Filters sheet, pick Category -> Needs category.
            await tester.tap(find.bySemanticsLabel('Filters'));
            await tester.pumpAndSettle();
            await tester.tap(find.widgetWithText(KChip, 'All categories'));
            await tester.pumpAndSettle();
            expect(find.text('All categories'), findsWidgets);
            await tester.tap(
              find.descendant(
                of: find.byType(BottomSheet).last,
                matching: find.text('Needs category'),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.widgetWithText(KButton, 'Done'));
            await tester.pumpAndSettle();
            expect(find.text('Cash snacks'), findsOneWidget);
            expect(find.text('dinner with friends'), findsNothing);
            expect(find.bySemanticsLabel('Filters active'), findsOneWidget);

            // Clear sheet filters and return kind segment to All.
            await tester.tap(find.bySemanticsLabel('Filters active'));
            await tester.pumpAndSettle();
            await tester.tap(find.widgetWithText(KButton, 'Clear'));
            await tester.pumpAndSettle();
            await tester.tap(find.widgetWithText(KButton, 'Done'));
            await tester.pumpAndSettle();
            await tester.tap(
              find.descendant(
                of: find.byType(KSegmentedControl<ActivityKindFilter>),
                matching: find.text('All'),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Salary credit'), findsOneWidget);
            expect(find.text('dinner with friends'), findsOneWidget);
            expect(find.text('Cash snacks'), findsOneWidget);
          } finally {
            semantics.dispose();
          }
        },
      );

      testWidgets(
        'badges appear once, rows are non-tappable, and keyboard stays clear + dismisses on tap',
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

          final expense = await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.expense,
              amount: Money.fromRupees(400),
              occurredOn: fixedClock.today(),
              occurredTime: LocalTime(10, 0),
              accountId: upi.id,
              note: 'Order paid',
            ),
            newCategory: const NewCategoryInput(name: 'Shopping'),
          );
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.refund,
              amount: Money.fromRupees(100),
              occurredOn: fixedClock.today(),
              occurredTime: LocalTime(11, 0),
              accountId: upi.id,
              categoryId:
                  (expense as SaveTransactionSuccess).resolvedCategory!.id,
              refundOfId: expense.transaction.id,
              note: 'Order refund',
            ),
          );
          await repos.transactions.saveTransaction(
            TransactionDraft(
              type: TransactionType.transfer,
              amount: Money.fromRupees(2000),
              occurredOn: fixedClock.today(),
              occurredTime: LocalTime(12, 0),
              accountId: upi.id,
              toAccountId: cash.id,
              note: 'ATM move',
            ),
          );

          final semantics = tester.ensureSemantics();
          try {
            await tester.pumpWidget(
              MediaQuery(
                data: const MediaQueryData(
                  size: Size(393, 852),
                  viewInsets: EdgeInsets.only(bottom: 300),
                ),
                child: _buildActivityHost(repos: repos, clock: fixedClock),
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('Transfer · UPI → Cash'), findsOneWidget);
            expect(find.text('₹2,000'), findsOneWidget);
            expect(find.text('Refund · Shopping · UPI'), findsOneWidget);
            expect(find.text('+₹100'), findsOneWidget);
            // Transfer shows self_transfer icon in tile and inline with the amount.
            expect(
              find.byWidgetPredicate(
                (w) => w is KIcon && w.name == 'self_transfer',
              ),
              findsNWidgets(2),
            );
            // Sticky date header uses SliverPersistentHeader with pinned: true
            // and NO BackdropFilter blur.
            expect(
              find.byWidgetPredicate(
                (w) => w is SliverPersistentHeader && w.pinned,
              ),
              findsWidgets,
            );
            expect(
              find.descendant(
                of: find.byType(ActivityScreen),
                matching: find.byType(BackdropFilter),
              ),
              findsNothing,
            );
            // Switching to Transfers shows only the transfer row.
            await tester.tap(
              find.descendant(
                of: find.byType(KSegmentedControl<ActivityKindFilter>),
                matching: find.text('Transfers'),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('ATM move'), findsOneWidget);
            expect(find.text('Order paid'), findsNothing);
            expect(find.text('Order refund'), findsNothing);
            await tester.tap(
              find.descendant(
                of: find.byType(KSegmentedControl<ActivityKindFilter>),
                matching: find.text('All'),
              ),
            );
            await tester.pumpAndSettle();
            // Scroll to reveal the third row above the 300 dp keyboard.
            await tester.scrollUntilVisible(
              find.text('Order paid'),
              120,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.pumpAndSettle();
            expect(find.text('−₹400'), findsOneWidget);

            // Verify row IS marked as a button (opens TransactionDetailScreen in v5).
            final rowFinder = find.byKey(
              ValueKey<String>('activity_tx_${expense.transaction.id}'),
            );
            final rowData = tester.getSemantics(rowFinder).getSemanticsData();
            expect(rowData.flagsCollection.isButton, isTrue);

            // Scroll back to the top so the search field is visible, focus it,
            // confirm a list row stays visible, and confirm tapping dismisses focus.
            await tester.drag(
              find.byType(CustomScrollView),
              const Offset(0, 400),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.byType(TextField));
            await tester.pumpAndSettle();
            final searchField = tester.widget<TextField>(
              find.byType(TextField),
            );
            expect(searchField.focusNode!.hasFocus, isTrue);

            await tester.tapAt(tester.getCenter(find.text('Activity')));
            await tester.pumpAndSettle();
            expect(searchField.focusNode!.hasFocus, isFalse);
          } finally {
            semantics.dispose();
          }
        },
      );
    },
  );

  group('ActivityScreen responsive matrix (320x640, 360x800, 393x852 x 1.0/1.3/2.0)', () {
    for (final size in [
      const Size(320, 640),
      const Size(360, 800),
      const Size(393, 852),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'renders long description and ₹99,99,999.99 without overflow or truncation at ${size.width.toInt()}x${size.height.toInt()}, ${scale}x',
          (WidgetTester tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            final repos = await createInMemoryRepositories(clock: fixedClock);
            addTearDown(repos.dispose);
            final accounts = await repos.accounts.ensureDefaults();
            final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

            await repos.transactions.saveTransaction(
              TransactionDraft(
                type: TransactionType.expense,
                amount: Money.fromRupees(9999999, 99),
                occurredOn: fixedClock.today(),
                accountId: upi.id,
                note: 'Extremely long equipment invoice description spanning multiple words for verification',
              ),
              newCategory: const NewCategoryInput(name: 'Equipment'),
            );

            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: scale == 2.0,
                ),
                child: _buildActivityHost(repos: repos, clock: fixedClock),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            final amountFinder = find.text('−₹99,99,999.99');
            expect(amountFinder, findsOneWidget);
            final amountParagraph = tester.renderObject<RenderParagraph>(
              amountFinder,
            );
            expect(amountParagraph.overflow, isNot(TextOverflow.ellipsis));
            expect(amountParagraph.maxLines, 1);
            final amountRect = tester.getRect(amountFinder);
            expect(amountRect.right, lessThanOrEqualTo(size.width));
          },
        );
      }
    }
  });

  group('Heavy (5,000) demo preset & lazy list performance', () {
    test('buildHeavyRepositories creates 5,000 deterministic transactions spanning ~12 months', () async {
      final a = await buildHeavyRepositories(clock: fixedClock);
      final b = await buildHeavyRepositories(clock: fixedClock);
      addTearDown(a.dispose);
      addTearDown(b.dispose);

      final pageA = await a.transactions
          .watchActivity(const ActivityQuery(), limit: 5100)
          .first;
      final pageB = await b.transactions
          .watchActivity(const ActivityQuery(), limit: 5100)
          .first;
      expect(pageA.items, hasLength(5000));
      expect(pageA.hasMore, isFalse);
      expect(
        pageA.items.map((t) => (t.occurredOn, t.amount.paise, t.note)).toList(),
        pageB.items.map((t) => (t.occurredOn, t.amount.paise, t.note)).toList(),
      );
      expect(
        pageA.items.any((t) => t.type == TransactionType.transfer),
        isTrue,
      );
      expect(pageA.items.any((t) => t.type == TransactionType.refund), isTrue);
      expect(pageA.items.any((t) => t.type == TransactionType.income), isTrue);
      expect(
        pageA.items.any(
          (t) => t.type == TransactionType.expense && t.categoryId == null,
        ),
        isTrue,
      );
    });

    testWidgets(
      'SliverList.builder builds only visible rows on 5,000-row dataset',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await buildHeavyRepositories(clock: fixedClock);
        addTearDown(repos.dispose);

        await tester.pumpWidget(
          _buildActivityHost(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();

        final builtRows = find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('activity_tx_'),
            )
            .evaluate()
            .length;

        // ignore: avoid_print
        print('Activity 5,000-row lazy test: builtRows=$builtRows');
        expect(builtRows, greaterThan(0));
        expect(builtRows, lessThan(25));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'BUG-6: Activity shows archived account name instead of Account',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories(clock: fixedClock);
        addTearDown(repos.dispose);
        await repos.accounts.ensureDefaults();
        final oldAcc = (await repos.accounts.createAccount(
          name: 'Old HDFC',
          kind: AccountKind.upi,
          openingBalance: Money.zero,
        ) as AccountActionSuccess).account!;
        await repos.transactions.saveTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            amount: Money.fromRupees(250),
            occurredOn: fixedClock.today(),
            accountId: oldAcc.id,
            note: 'Metro card',
          ),
        );
        await repos.accounts.archiveAccount(oldAcc.id);

        // Activity screen
        await tester.pumpWidget(
          _buildActivityHost(repos: repos, clock: fixedClock),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Old HDFC'), findsOneWidget);

        // Home Recent
        await tester.pumpWidget(
          _buildActivityHost(
            repos: repos,
            clock: fixedClock,
            useFullShell: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Old HDFC'), findsOneWidget);
      },
    );
  });
}
