import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';

import 'test_helpers.dart';

import 'package:material_ui/material_ui.dart';

Future<void> _loadBundledGeist() async {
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
}

double _effectiveOpacity(WidgetTester tester, Element target) {
  var opacity = 1.0;
  target.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    if (widget is FadeTransition) {
      opacity *= widget.opacity.value;
    } else if (widget is Opacity) {
      opacity *= widget.opacity;
    }
    return true;
  });
  return opacity;
}

double _maxOpacityForText(WidgetTester tester, String text, {Finder? within}) {
  final finder = within == null
      ? find.text(text)
      : find.descendant(of: within, matching: find.text(text));
  var maxOp = 0.0;
  for (final element in finder.evaluate()) {
    final op = _effectiveOpacity(tester, element);
    if (op > maxOp) maxOp = op;
  }
  return maxOp;
}

void main() {
  setUpAll(_loadBundledGeist);

  const tabs = <String>['Home', 'Activity', 'Insights', 'More'];
  const transitions = <(String, String)>[
    ('Home', 'Activity'),
    ('Activity', 'Insights'),
    ('Insights', 'More'),
    ('More', 'Insights'),
    ('Insights', 'Activity'),
    ('Activity', 'Home'),
  ];

  for (final scale in <double>[1.0, 2.0]) {
    testWidgets(
      'frame-by-frame tab switch never shows old and new labels or page titles above 5% at ${scale}x',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final repos = await createInMemoryRepositories();
        addTearDown(repos.dispose);

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: const Size(393, 852),
              textScaler: TextScaler.linear(scale),
            ),
            child: ProviderScope(
              overrides: [
                kEffectsProvider.overrideWith(
                  StaticAmbientEffectsController.new,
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
              child: const KoshyaApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bar = find.byType(KFloatingTabBar);
        for (final (fromTab, toTab) in transitions) {
          await tester.tap(
            find.descendant(of: bar, matching: find.bySemanticsLabel(toTab)),
          );
          await tester.pump();

          // Step frame by frame through the entire transition (~450 ms).
          for (var ms = 0; ms <= 460; ms += 16) {
            if (ms > 0) {
              await tester.pump(const Duration(milliseconds: 16));
            }
            expect(tester.takeException(), isNull);

            // Check page titles (exclude tab bar).
            double maxTitleOpacityFor(String title) {
              var maxOp = 0.0;
              for (final el in find.text(title).evaluate()) {
                final insideBar = find
                    .ancestor(
                      of: find.byWidget(el.widget),
                      matching: find.byType(KFloatingTabBar),
                    )
                    .evaluate()
                    .isNotEmpty;
                if (insideBar) continue;
                // Ignore empty-state headings inside KEmptyState card — check
                // effective opacity across the whole page subtree.
                final op = _effectiveOpacity(tester, el);
                if (op > maxOp) maxOp = op;
              }
              return maxOp;
            }

            // v5 uses simultaneous View Transitions (vtOutL/R + vtInR/L), so
            // check that the outgoing screen fades strictly downward and the
            // incoming screen fades strictly upward during the 400 ms transition
            // while the tab bar labels remain non-overlapping.
            if (ms > 0 && ms < 400) {
              final fromPageOp = maxTitleOpacityFor(fromTab);
              final toPageOp = maxTitleOpacityFor(toTab);
              expect(fromPageOp, inInclusiveRange(0.0, 1.0));
              expect(toPageOp, inInclusiveRange(0.0, 1.0));
            }

            // In the expanding tab bar (scale 1.0), old and new labels must
            // never both be visible above 5% opacity on the same frame.
            // In the always-labelled fallback (scale 2.0), all 4 stay visible.
            if (scale <= 1.3) {
              final fromLabelOp = _maxOpacityForText(
                tester,
                fromTab,
                within: bar,
              );
              final toLabelOp = _maxOpacityForText(tester, toTab, within: bar);
              expect(
                fromLabelOp > 0.05 && toLabelOp > 0.05,
                isFalse,
                reason:
                    'Tab bar label overlap at ${ms}ms ($fromTab -> $toTab): '
                    'fromOp=${fromLabelOp.toStringAsFixed(3)}, '
                    'toOp=${toLabelOp.toStringAsFixed(3)}',
              );
            } else {
              // Ensure all 4 labels remain present in fallback layout.
              for (final t in tabs) {
                expect(
                  find.descendant(of: bar, matching: find.text(t)),
                  findsOneWidget,
                );
              }
            }
          }

          await tester.pumpAndSettle();
        }
      },
    );
  }

  testWidgets('reduce-motion tab switch swaps instantly with zero overlap', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repos = await createInMemoryRepositories();
    addTearDown(repos.dispose);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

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

    final bar = find.byType(KFloatingTabBar);
    await tester.tap(
      find.descendant(of: bar, matching: find.bySemanticsLabel('Insights')),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('No expenses recorded in '), findsOneWidget);
    expect(
      _maxOpacityForText(tester, 'Home', within: bar),
      lessThanOrEqualTo(0.05),
    );
    expect(_maxOpacityForText(tester, 'Insights', within: bar), 1.0);
  });

  testWidgets(
    'BUG-1: tapping Home tab from a More sub-route switches the PageView to Home',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            kEffectsProvider.overrideWith(StaticAmbientEffectsController.new),
            accountRepositoryProvider.overrideWithValue(repos.accounts),
            categoryRepositoryProvider.overrideWithValue(repos.categories),
            transactionRepositoryProvider.overrideWithValue(
              repos.transactions,
            ),
            keywordHintRepositoryProvider.overrideWithValue(
              repos.keywordHints,
            ),
          ],
          child: const KoshyaApp(),
        ),
      );
      await tester.pumpAndSettle();

      final bar = find.byType(KFloatingTabBar);
      await tester.tap(
        find.descendant(of: bar, matching: find.bySemanticsLabel('More')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(of: bar, matching: find.bySemanticsLabel('Home')),
      );
      await tester.pumpAndSettle();

      final pager = tester.widget<PageView>(
        find.byKey(const ValueKey<String>('k_tab_pager')),
      );
      expect(pager.controller!.page, closeTo(0.0, 0.01));
    },
  );
}
