import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/data/memory/demo_data.dart';
import 'package:koshya/data/memory/in_memory_appearance_repository.dart';
import 'package:koshya/domain/appearance.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'test_helpers.dart';

void main() {
  late KeywordCategorySuggester suggester;

  setUpAll(() {
    final vocab = Vocabulary.parseJson(
      File('assets/data/vocabulary.json').readAsStringSync(),
    );
    suggester = KeywordCategorySuggester(vocab);
  });

  group('Dark and Light smoke tests at 320x640 @ 2.0x text scale', () {
    for (final mode in [KAppearanceMode.dark, KAppearanceMode.light]) {
      testWidgets(
        'Activity, More, AddSheet, and CategoryPicker render cleanly (${mode.storageKey})',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          final repos = await buildLivedInRepositories();
          addTearDown(repos.dispose);
          // Read outside fakeAsync so Stream.multi cancellation doesn't stall pumpWidget.
          final cats =
              await tester.runAsync(
                () => repos.categories.watchCategories().first,
              ) ??
              const <Category>[];

          final appearanceRepo = InMemoryAppearanceRepository(initial: mode);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                kEffectsProvider.overrideWith(
                  StaticAmbientEffectsController.new,
                ),
                initialAppearanceProvider.overrideWithValue(mode),
                appearanceRepositoryProvider.overrideWithValue(appearanceRepo),
                accountRepositoryProvider.overrideWithValue(repos.accounts),
                categoryRepositoryProvider.overrideWithValue(repos.categories),
                transactionRepositoryProvider.overrideWithValue(
                  repos.transactions,
                ),
                keywordHintRepositoryProvider.overrideWithValue(
                  repos.keywordHints,
                ),
                categorySuggesterProvider.overrideWith((_) async => suggester),
              ],
              child: const KoshyaApp(),
            ),
          );
          await tester.pumpAndSettle();

          // Activity
          await tester.tap(
            find.descendant(
              of: find.byType(KFloatingTabBar),
              matching: find.bySemanticsLabel('Activity'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Activity').first, findsOneWidget);
          expect(tester.takeException(), isNull);

          // More
          await tester.tap(
            find.descendant(
              of: find.byType(KFloatingTabBar),
              matching: find.bySemanticsLabel('More'),
            ),
          );
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('Dark mode'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Dark mode'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Add sheet
          await tester.tap(find.bySemanticsLabel('Add transaction'));
          await tester.pumpAndSettle();
          expect(find.text('Add transaction'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Dismiss Add sheet via Close button
          await tester.tap(find.bySemanticsLabel('Close'));
          await tester.pumpAndSettle();

          // Category picker standalone under the same theme + 320x640 @ 2.0x
          await tester.pumpWidget(
            MaterialApp(
              theme: mode == KAppearanceMode.dark
                  ? KoshyaTheme.dark
                  : KoshyaTheme.light,
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: Center(
                    child: KButton(
                      label: 'Pick',
                      onPressed: () => showAllCategoriesPickerSheet(
                        ctx,
                        categories: cats,
                        selectedCategoryId: cats.first.id,
                        kind: CategoryKind.expense,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Pick'));
          await tester.pumpAndSettle();
          expect(find.text('All categories'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Shared Figma v3 primitives and KStaggerItem', () {
    testWidgets('KToggle reports toggled semantics, >= 48 target, and fires', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var value = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (ctx, setState) => KToggle(
                  value: value,
                  semanticLabel: 'App lock',
                  onChanged: (next) => setState(() => value = next),
                ),
              ),
            ),
          ),
        ),
      );

      final size = tester.getSize(find.byType(KToggle));
      expect(size.width, greaterThanOrEqualTo(KSize.touchMin));
      expect(size.height, greaterThanOrEqualTo(KSize.touchMin));

      final node = tester.getSemantics(find.bySemanticsLabel('App lock'));
      expect(node.flagsCollection.isToggled, Tristate.isFalse);

      await tester.tap(find.byType(KToggle));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('App lock'))
            .flagsCollection
            .isToggled,
        Tristate.isTrue,
      );
      handle.dispose();
    });

    testWidgets('KAvatar falls back to K and uppercases first letter', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: const Scaffold(
            body: Column(
              children: [
                KAvatar(name: 'deep'),
                KAvatar(name: '   '),
              ],
            ),
          ),
        ),
      );
      expect(find.text('D'), findsOneWidget);
      expect(find.text('K'), findsOneWidget);
    });

    testWidgets('KBackBar has >= 48 Back target, header semantics, callback', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.light,
          home: Scaffold(
            body: KBackBar(title: 'Details', onBack: () => tapped = true),
          ),
        ),
      );
      final backFinder = find.bySemanticsLabel('Back');
      final size = tester.getSize(backFinder);
      expect(size.width, greaterThanOrEqualTo(KSize.touchMin));
      expect(size.height, greaterThanOrEqualTo(KSize.touchMin));
      await tester.tap(backFinder);
      expect(tapped, isTrue);
      handle.dispose();
    });

    testWidgets('KMonthSwitcher respects disabled state and >= 48 targets', (
      tester,
    ) async {
      var prevCalls = 0;
      var nextCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: Scaffold(
            body: KMonthSwitcher(
              title: 'December',
              previousEnabled: true,
              nextEnabled: false,
              onPrevious: () => prevCalls++,
              onNext: () => nextCalls++,
            ),
          ),
        ),
      );

      final prev = find.bySemanticsLabel('Previous month');
      final next = find.bySemanticsLabel('Next month');
      expect(tester.getSize(prev).height, greaterThanOrEqualTo(KSize.touchMin));
      expect(tester.getSize(next).height, greaterThanOrEqualTo(KSize.touchMin));

      await tester.tap(prev);
      await tester.tap(next);
      expect(prevCalls, 1);
      expect(nextCalls, 0);
    });

    testWidgets('KDailyBars selects tapped day and formats integer paise', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (ctx, setState) => KDailyBars(
                valuesPaise: const [10000, 45050, 0, 20000],
                selectedIndex: selected,
                monthLabel: 'Dec',
                futureStartIndex: 3,
                onSelect: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 Dec · ₹100'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('2 Dec, ₹450.50'));
      await tester.pumpAndSettle();
      expect(selected, 1);
      expect(find.text('2 Dec · ₹450.50'), findsOneWidget);
    });

    testWidgets('KCategoryBar formats Money and percentage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.light,
          home: Scaffold(
            body: KCategoryBar(
              name: 'Food',
              icon: const KIcon('utensils'),
              amount: Money.fromPaise(12435050),
              percent: 42,
            ),
          ),
        ),
      );
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('₹1,24,350.50'), findsOneWidget);
      expect(find.text('42%'), findsOneWidget);
    });

    testWidgets('KStaggerItem skips animation and Opacity on reduce-motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: KStaggerItem(index: 3, child: Text('Item'))),
          ),
        ),
      );
      expect(find.text('Item'), findsOneWidget);
      expect(find.byType(Opacity), findsNothing);
    });
  });

  testWidgets('Theme switches KPalette.of(context) from Dark to Light', (
    tester,
  ) async {
    final repos = await buildFreshInstallRepositories();
    addTearDown(repos.dispose);
    final appearanceRepo = InMemoryAppearanceRepository(
      initial: KAppearanceMode.dark,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
          initialAppearanceProvider.overrideWithValue(KAppearanceMode.dark),
          appearanceRepositoryProvider.overrideWithValue(appearanceRepo),
          accountRepositoryProvider.overrideWithValue(repos.accounts),
          categoryRepositoryProvider.overrideWithValue(repos.categories),
          transactionRepositoryProvider.overrideWithValue(repos.transactions),
          keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
          categorySuggesterProvider.overrideWith((_) async => suggester),
        ],
        child: const KoshyaApp(),
      ),
    );
    await tester.pumpAndSettle();

    KPalette paletteInShell() =>
        KPalette.of(tester.element(find.byType(KFloatingTabBar)));

    expect(paletteInShell().isDark, isTrue);
    expect(paletteInShell().canvas, KColors.dark.canvas);

    await tester.tap(
      find.descendant(
        of: find.byType(KFloatingTabBar),
        matching: find.bySemanticsLabel('More'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Dark mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark mode'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();

    expect(paletteInShell().isDark, isFalse);
    expect(paletteInShell().canvas, KColors.light.canvas);
    expect(await appearanceRepo.load(), KAppearanceMode.light);
  });
}
