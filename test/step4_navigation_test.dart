import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/app/shell.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:koshya/ui/effects/k_effects.dart';

import 'test_helpers.dart';

import 'package:material_ui/material_ui.dart';

Future<Widget> _buildTestApp() async {
  final repos = await createInMemoryRepositories();
  return ProviderScope(
    overrides: [
      kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
      accountRepositoryProvider.overrideWithValue(repos.accounts),
      categoryRepositoryProvider.overrideWithValue(repos.categories),
      transactionRepositoryProvider.overrideWithValue(repos.transactions),
      keywordHintRepositoryProvider.overrideWithValue(repos.keywordHints),
    ],
    child: const KoshyaApp(),
  );
}

void main() {
  group('Floating tab bar & destination shell', () {
    testWidgets('all 4 tab targets and centre Add button are >= 48 dp', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(await _buildTestApp());
      await tester.pumpAndSettle();

      final bar = find.byType(KFloatingTabBar);
      expect(bar, findsOneWidget);
      expect(tester.getSize(bar).height, greaterThanOrEqualTo(KSize.tabBar));

      for (final surface in tester.elementList(
        find.descendant(of: bar, matching: find.byType(KInteractiveSurface)),
      )) {
        final size = surface.size!;
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }

      final addButton = find.bySemanticsLabel('Add transaction');
      expect(addButton, findsOneWidget);
      final addSize = tester.getSize(addButton);
      expect(addSize.width, greaterThanOrEqualTo(52));
      expect(addSize.height, greaterThanOrEqualTo(52));
    });

    testWidgets('selected tab semantics update across all 4 destinations', (
      WidgetTester tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(await _buildTestApp());
        await tester.pumpAndSettle();

        final bar = find.byType(KFloatingTabBar);
        bool isTabSelected(String label) {
          final finder = find.descendant(
            of: bar,
            matching: find.bySemanticsLabel(label),
          );
          final data = tester.getSemantics(finder).getSemanticsData();
          return data.flagsCollection.isSelected == ui.Tristate.isTrue;
        }

        expect(isTabSelected('Home'), isTrue);
        expect(isTabSelected('Activity'), isFalse);
        expect(isTabSelected('Insights'), isFalse);
        expect(isTabSelected('More'), isFalse);

        await tester.tap(
          find.descendant(of: bar, matching: find.bySemanticsLabel('Insights')),
        );
        await tester.pumpAndSettle();
        expect(isTabSelected('Home'), isFalse);
        expect(isTabSelected('Insights'), isTrue);
        expect(find.textContaining('No expenses recorded in '), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('scrolling screen bottom padding clears floating tab bar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(
                    KSpace.xl,
                    KSpace.xl,
                    KSpace.xl,
                    KSize.scrollBottomPad,
                  ),
                  children: [
                    for (var i = 0; i < 20; i++)
                      SizedBox(
                        height: KSize.listRowMin,
                        child: Text('Item $i'),
                      ),
                    const SizedBox(
                      height: KSize.listRowMin,
                      child: Text('Last item'),
                    ),
                  ],
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: KFloatingTabBar(
                    selectedTab: KoshyaTab.home,
                    onSelectTab: (_) {},
                    onAddPressed: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final listView = tester.widget<ListView>(find.byType(ListView));
      final resolved = listView.padding!.resolve(TextDirection.ltr);
      expect(resolved.bottom, greaterThanOrEqualTo(KSize.scrollBottomPad));

      await tester.scrollUntilVisible(find.text('Last item'), KSize.listRowMin);
      await tester.pumpAndSettle();

      final lastItemBottom = tester.getBottomLeft(find.text('Last item')).dy;
      final tabBarTop = tester.getTopLeft(find.byType(KFloatingTabBar)).dy;
      expect(lastItemBottom, lessThan(tabBarTop));
    });
  });

  group('Add transaction sheet', () {
    testWidgets(
      'opens, moves focus into sheet, dismisses cleanly, restores focus',
      (WidgetTester tester) async {
        await tester.pumpWidget(await _buildTestApp());
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Add transaction'));
        await tester.pumpAndSettle();

        expect(find.text('Add transaction'), findsOneWidget);
        final closeButton = find.bySemanticsLabel('Close');
        expect(closeButton, findsOneWidget);

        // Focus moved into the sheet.
        final closeFocus = Focus.of(
          tester.element(
            find.descendant(
              of: closeButton,
              matching: find.byType(KInteractiveSurface),
            ),
          ),
        );
        expect(closeFocus.hasFocus, isTrue);

        await tester.tap(closeButton);
        await tester.pumpAndSettle();

        expect(find.text('Add transaction'), findsNothing);

        // Focus returned to the Add transaction button.
        final addFocus = Focus.of(
          tester.element(
            find.descendant(
              of: find.bySemanticsLabel('Add transaction'),
              matching: find.byType(KInteractiveSurface),
            ),
          ),
        );
        expect(addFocus.hasFocus, isTrue);
      },
    );
  });

  group('Back navigation & debug-only guards', () {
    testWidgets('back from non-Home tab returns to Home before exiting', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(await _buildTestApp());
      await tester.pumpAndSettle();

      final bar = find.byType(KFloatingTabBar);
      await tester.tap(
        find.descendant(of: bar, matching: find.bySemanticsLabel('Insights')),
      );
      await tester.pumpAndSettle();

      final shellCtx = tester.element(find.byType(KoshyaShell));
      final container = ProviderScope.containerOf(shellCtx);
      expect(container.read(selectedTabProvider), KoshyaTab.insights);

      final popScopeFinder = find
          .descendant(
            of: find.byType(KoshyaShell),
            matching: find.byWidgetPredicate((w) => w is PopScope),
          )
          .first;
      final popScopeWhenInsights = tester.widget<PopScope>(popScopeFinder);
      expect(popScopeWhenInsights.canPop, isFalse);

      // Simulate Android back press while on Insights.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(container.read(selectedTabProvider), KoshyaTab.home);
      expect(find.text('No transactions yet'), findsOneWidget);

      final popScopeWhenHome = tester.widget<PopScope>(popScopeFinder);
      expect(popScopeWhenHome.canPop, isTrue);
    });

    test('main.dart never imports preview code, device_preview is absent, and gallery is kDebugMode-guarded', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('device_preview'), isFalse);

      final libDir = Directory('lib');
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final path = entity.path.replaceAll('\\', '/');
        final content = entity.readAsStringSync();
        expect(
          content.contains('package:device_preview/'),
          isFalse,
          reason: '$path must not reference removed device_preview',
        );
        if (!path.endsWith('lib/main_preview.dart')) {
          expect(
            RegExp(
              r'''^\s*import\s+['"][^'"]*main_preview\.dart['"]''',
              multiLine: true,
            ).hasMatch(content),
            isFalse,
            reason: '$path must never import main_preview.dart',
          );
        }
      }

      final mainSource = File('lib/main.dart').readAsStringSync();
      final previewSource = File('lib/main_preview.dart').readAsStringSync();
      final moreSource = File('lib/features/more/more_screen.dart')
          .readAsStringSync();
      final routerSource = File('lib/app/router.dart').readAsStringSync();
      expect(mainSource.contains('package:koshya/dev/'), isFalse);
      expect(mainSource.contains('DesignSystemGalleryScreen'), isFalse);
      expect(moreSource.contains('if (kDebugMode'), isTrue);
      expect(routerSource.contains('devTools'), isFalse);
      expect(routerSource.contains('/splash'), isFalse);
      expect(previewSource.contains('lib/dev/'), isFalse);
      expect(previewSource.contains('package:koshya/dev/'), isFalse);
      expect(previewSource.contains('package:drift/'), isFalse);
      expect(previewSource.contains('dart:io'), isFalse);
      expect(routerSource.contains('package:koshya/dev/'), isFalse);
      expect(moreSource.contains('package:koshya/dev/'), isFalse);
      expect(Directory('lib/dev').existsSync(), isFalse);
      expect(kDebugMode, isTrue);
    });
  });

  group('KFloatingTabBar v2 responsive matrix', () {
    setUpAll(() async {
      final loader = FontLoader('Geist');
      for (final file in [
        'assets/fonts/Geist-Regular.ttf',
        'assets/fonts/Geist-Medium.ttf',
        'assets/fonts/Geist-SemiBold.ttf',
      ]) {
        final bytes = File(file).readAsBytesSync();
        loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    });

    for (final size in [
      const Size(320, 640),
      const Size(360, 800),
      const Size(393, 852),
    ]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'renders cleanly with >=48 dp targets at ${size.width.toInt()}x${size.height.toInt()}, ${scale}x',
          (WidgetTester tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: scale == 2.0,
                ),
                child: MaterialApp(
                  home: Scaffold(
                    body: Stack(
                      children: [
                        const SizedBox.expand(),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: KFloatingTabBar(
                            selectedTab: KoshyaTab.home,
                            onSelectTab: (_) {},
                            onAddPressed: () {},
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            final bar = find.byType(KFloatingTabBar);
            for (final surface in tester.elementList(
              find.descendant(
                of: bar,
                matching: find.byType(KInteractiveSurface),
              ),
            )) {
              final s = surface.size!;
              expect(s.width, greaterThanOrEqualTo(48));
              expect(s.height, greaterThanOrEqualTo(48));
            }
            if (scale > 1.3 || size.width <= 320) {
              expect(
                find.byKey(const ValueKey<String>('k_tabbar_fallback')),
                findsOneWidget,
              );
            }
          },
        );
      }
    }

    testWidgets(
      'keeps detached expanding pill on 360 dp and 361 dp phones (bundled Geist) and animates bead scale/opacity',
      (WidgetTester tester) async {
        for (final (size, scale) in const [
          (Size(360, 800), 1.0),
          (Size(360, 800), 1.3),
          (Size(361.14, 794.29), 1.0),
          (Size(393, 852), 1.0),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: MaterialApp(
                home: Scaffold(
                  body: Stack(
                    children: [
                      const SizedBox.expand(),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: KFloatingTabBar(
                          selectedTab: KoshyaTab.home,
                          onSelectTab: (_) {},
                          onAddPressed: () {},
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey<String>('k_tabbar_expanding')),
            findsOneWidget,
            reason:
                'Expected detached expanding tab bar at '
                '${size.width.toStringAsFixed(1)}x${size.height.toStringAsFixed(0)} @ ${scale}x',
          );
        }

        // Verify tabbar-bead scales/fades smoothly during switch (Home -> Activity).
        tester.view.physicalSize = const Size(361.14, 794.29);
        tester.view.devicePixelRatio = 1.0;
        Future<void> pumpTab(KoshyaTab tab) => tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(size: Size(361.14, 794.29)),
            child: MaterialApp(
              home: Scaffold(
                body: Stack(
                  children: [
                    const SizedBox.expand(),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: KFloatingTabBar(
                        selectedTab: tab,
                        onSelectTab: (_) {},
                        onAddPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await pumpTab(KoshyaTab.home);
        await tester.pumpAndSettle();
        await pumpTab(KoshyaTab.activity);
        await tester.pump(const Duration(milliseconds: 80));

        final outBead = tester.widget<Opacity>(
          find.byKey(const ValueKey<String>('k_tab_bead_home')),
        );
        final inBead = tester.widget<Opacity>(
          find.byKey(const ValueKey<String>('k_tab_bead_activity')),
        );
        expect(outBead.opacity, inExclusiveRange(0.0, 1.0));
        expect(inBead.opacity, inExclusiveRange(0.0, 1.0));

        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('k_tab_bead_home')),
          findsNothing,
        );
        expect(
          tester
              .widget<Opacity>(
                find.byKey(const ValueKey<String>('k_tab_bead_activity')),
              )
              .opacity,
          1.0,
        );
      },
    );
  });
}
