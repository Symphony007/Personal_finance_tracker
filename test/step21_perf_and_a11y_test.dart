import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/router.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'KoshyaApp stops tickers when app is paused, hidden, inactive, or locked',
    (WidgetTester tester) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      bool rootTickerEnabled() {
        final ctx = tester.element(find.byType(KFloatingTabBar));
        return TickerMode.valuesOf(ctx).enabled;
      }

      bool homeContentTickerEnabled() {
        final ctx = tester.element(find.byType(KSparkline));
        return TickerMode.valuesOf(ctx).enabled;
      }

      expect(rootTickerEnabled(), isTrue);
      expect(homeContentTickerEnabled(), isTrue);

      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
        await tester.pump();
        expect(
          rootTickerEnabled(),
          isFalse,
          reason: 'TickerMode must stop on $state',
        );
      }

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(rootTickerEnabled(), isTrue);
      expect(homeContentTickerEnabled(), isTrue);

      // Opening the Add modal sheet pauses Home's background ticker (e.g. sparkline ping).
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      expect(homeContentTickerEnabled(), isFalse);
    },
  );

  testWidgets(
    'KSparkline cancels ping timer and hides ping layer when Add sheet opens with ambientDrift ON',
    (WidgetTester tester) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      final sparkCtx = tester.element(find.byType(KSparkline));
      expect(TickerMode.valuesOf(sparkCtx).enabled, isTrue);

      // While idle on Home with ambientDrift ON, sparkline ping painter is present.
      final pingFinder = find.descendant(
        of: find.byType(KSparkline),
        matching: find.byType(CustomPaint),
      );
      expect(pingFinder, findsNWidgets(2));

      // Opening Add sheet pauses both KAmbientGlow and KSparkline ping.
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(TickerMode.valuesOf(sparkCtx).enabled, isFalse);
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isTrue,
      );
      expect(
        find.descendant(
          of: find.byType(KSparkline),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      // Neither KAmbientGlow (250 ms) nor KSparkline (66 ms) may schedule frames
      // while the Add sheet sits open over Home.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.hasScheduledFrame, isFalse);

      // Also verify closing resumes Home cleanly.
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(TickerMode.valuesOf(sparkCtx).enabled, isTrue);
      expect(
        find.descendant(
          of: find.byType(KSparkline),
          matching: find.byType(CustomPaint),
        ),
        findsNWidgets(2),
      );
    },
  );

  testWidgets(
    'KSparkline pulses 3 times then stops with no timer, and replays when visible again',
    (WidgetTester tester) async {
      final tickerEnabled = ValueNotifier<bool>(true);
      addTearDown(tickerEnabled.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: tickerEnabled,
              builder: (context, enabled, _) => TickerMode(
                enabled: enabled,
                child: const KSparkline(
                  values: [100, 250, 400, 600, 900],
                  monthLabel: 'Dec',
                ),
              ),
            ),
          ),
        ),
      );

      final pingFinder = find.descendant(
        of: find.byType(KSparkline),
        matching: find.byType(CustomPaint),
      );

      // Finish the one-time 900 ms path draw.
      await tester.pump();
      await tester.pump(KMotion.sparklineDraw + KMotion.fastOut);
      expect(pingFinder, findsNWidgets(2));

      // Advance through all 3 pulses (2200 ms each, stepping in 66 ms ticks).
      final stepMs = KMotion.liveDotStep.inMilliseconds;
      final totalSteps =
          ((KMotion.liveDotPing.inMilliseconds * KMotion.liveDotMaxPulses) /
                  stepMs)
              .ceil() +
          5;
      for (var i = 0; i < totalSteps; i++) {
        await tester.pump(KMotion.liveDotStep);
      }

      // Ping layer is gone, static dot remains, zero frames scheduled afterwards.
      expect(pingFinder, findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.binding.hasScheduledFrame, isFalse);

      // Hiding and showing Home again replays the 3-pulse sequence.
      tickerEnabled.value = false;
      await tester.pump();
      tickerEnabled.value = true;
      await tester.pump();
      expect(pingFinder, findsNWidgets(2));

      for (var i = 0; i < totalSteps; i++) {
        await tester.pump(KMotion.liveDotStep);
      }
      expect(pingFinder, findsOneWidget);
    },
  );

  testWidgets(
    'Nested preview MaterialApp with shared KPopupRouteTracker pauses ambient and sparkline under Add sheet',
    (WidgetTester tester) async {
      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);
      final tracker = KPopupRouteTracker();
      addTearDown(tracker.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: MaterialApp(
            navigatorObservers: [
              KPopupRouteObserver(tracker.count, tracker: tracker),
            ],
            home: Scaffold(body: KoshyaApp(popupRouteTracker: tracker)),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(KMotion.sparklineDraw + KMotion.fastOut);

      final sparkCtx = tester.element(find.byType(KSparkline));
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isFalse,
      );
      expect(TickerMode.valuesOf(sparkCtx).enabled, isTrue);

      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pump();
      await tester.pump(KMotion.sheetIn + KMotion.fastOut);

      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isTrue,
      );
      expect(TickerMode.valuesOf(sparkCtx).enabled, isFalse);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isFalse);

      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await tester.pump(KMotion.sheetOut + KMotion.fastOut);
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isFalse,
      );
      expect(TickerMode.valuesOf(sparkCtx).enabled, isTrue);
    },
  );

  testWidgets(
    'Home exposes accessible direction, sparkline summary, profile, and 48 dp icon buttons',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 24, 10, 0),
        today: LocalDate(2026, 12, 24),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);

      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(1000),
          occurredOn: LocalDate(2026, 11, 15),
          accountId: upi.id,
          note: 'Nov spend',
        ),
      );
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(800),
          occurredOn: LocalDate(2026, 12, 10),
          accountId: upi.id,
          note: 'Dec spend',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            clockProvider.overrideWithValue(clock),
            initialProfileNameProvider.overrideWithValue('Riya'),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(repos.transactions),
            keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Profile, Riya'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^Down \d+ percent vs November$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'Cumulative spending trend for December\. Spent ₹800 across \d+ days',
          ),
        ),
        findsOneWidget,
      );

      for (final label in ['Previous month', 'Next month', 'Add transaction']) {
        final size = tester.getSize(find.bySemanticsLabel(label));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
    },
  );

  testWidgets('KSheet drag handle supports tap-to-close for TalkBack users', (
    WidgetTester tester,
  ) async {
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: KSheet(onClose: () => closed = true, child: const Text('Body')),
        ),
      ),
    );
    await tester.tap(
      find.bySemanticsLabel('Drag handle, swipe down or tap to close'),
    );
    expect(closed, isTrue);
  });

  testWidgets(
    'All primary screens and sub-routes render cleanly at 320x640 @ 2.0x text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final clock = FixedClock(
        utcNow: DateTime.utc(2026, 12, 24, 10, 0),
        today: LocalDate(2026, 12, 24),
      );
      final repos = await createInMemoryRepositories(clock: clock);
      addTearDown(repos.dispose);
      final accounts = await repos.accounts.ensureDefaults();
      final upi = accounts.firstWhere((a) => a.kind == AccountKind.upi);
      await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.expense,
          amount: Money.fromRupees(2500),
          occurredOn: LocalDate(2026, 12, 10),
          accountId: upi.id,
          note: 'Lunch',
        ),
        newCategory: const NewCategoryInput(name: 'Food & Dining'),
      );
      final salarySave = await repos.transactions.saveTransaction(
        TransactionDraft(
          type: TransactionType.income,
          amount: Money.fromRupees(99999999, 99),
          occurredOn: LocalDate(2026, 12, 1),
          accountId: upi.id,
          note: 'Salary',
        ),
      ) as SaveTransactionSuccess;
      final detailId = salarySave.transaction.id;

      final routes = <String>[
        '/splash',
        '/onboarding',
        '/profile',
        '/home',
        '/activity',
        '/activity/detail/$detailId',
        '/insights',
        '/more',
        '/more/categories',
        '/more/accounts',
        '/more/app-lock',
        '/more/database-health',
        '/more/privacy',
        '/more/about',
      ];

      for (final route in routes) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: ProviderScope(
              key: UniqueKey(),
              overrides: [
                kEffectsProvider.overrideWith(
                  StaticAmbientEffectsController.new,
                ),
                clockProvider.overrideWithValue(clock),
                initialProfileNameProvider.overrideWithValue(
                  'Deepmalya Bhattacharjee',
                ),
                accountRepositoryProvider.overrideWithValue(repos.accounts),
                categoryRepositoryProvider.overrideWithValue(repos.categories),
                transactionRepositoryProvider.overrideWithValue(
                  repos.transactions,
                ),
                keywordHintRepositoryProvider.overrideWithValue(
                  repos.keywordHints,
                ),
              ],
              child: KoshyaApp(initialLocation: route),
            ),
          ),
        );
        if (route == '/splash') {
          await tester.pump(const Duration(milliseconds: 950));
        } else {
          await tester.pumpAndSettle();
        }
        expect(
          tester.takeException(),
          isNull,
          reason: 'Route $route threw/overflowed at 320x640 @ 2.0x',
        );
        if (route == '/home') {
          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Add sheet threw/overflowed at 320x640 @ 2.0x',
          );
          await tester.tap(find.bySemanticsLabel('Close'));
          await tester.pumpAndSettle();
        }
      }
    },
  );
}
