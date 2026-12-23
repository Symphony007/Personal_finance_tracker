import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/app.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/memory/in_memory_repositories.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('KEffectsConfig defaults ambientDrift ON and preserves static glow when only drift is off', () {
    const defaults = KEffectsConfig();
    expect(defaults.ambient, isTrue);
    expect(defaults.ambientDrift, isTrue);

    final driftOnlyOff = const KEffectsConfig(ambientDrift: false)
        .resolve(highContrast: false, disableAnimations: false);
    expect(driftOnlyOff.ambient, isTrue);
    expect(driftOnlyOff.ambientDrift, isFalse);

    final reduced = defaults.resolve(
      highContrast: false,
      disableAnimations: true,
    );
    expect(reduced.ambient, isFalse);
    expect(reduced.ambientDrift, isFalse);
  });

  testWidgets(
    'App-wide KAmbientGlow renders in shell, pauses while sheet is open and during scroll, and resumes after idle',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repos = await createInMemoryRepositories();
      addTearDown(repos.dispose);
      await repos.accounts.ensureDefaults();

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
      await tester.pump(const Duration(milliseconds: 200));

      // Ambient glow mounted behind shell root and running by default.
      expect(find.byType(KAmbientGlow), findsOneWidget);
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isFalse,
      );

      // Opening the Add sheet pauses drift via KPopupRouteObserver.
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isTrue,
      );

      // Closing the sheet resumes drift.
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isFalse,
      );

      // Scrolling pauses drift immediately and resumes after ~1 s idle.
      final listFinder = find.byType(SingleChildScrollView).first;
      await tester.drag(listFinder, const Offset(0, -100));
      await tester.pump();
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isTrue,
      );

      await tester.pump(
        KMotion.ambientResumeDelay + const Duration(milliseconds: 50),
      );
      expect(
        tester.widget<KAmbientGlow>(find.byType(KAmbientGlow)).paused,
        isFalse,
      );
    },
  );
}
