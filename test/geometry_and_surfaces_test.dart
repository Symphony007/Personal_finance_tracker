import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'cssLinearGradientAlignment converts standard CSS angles accurately',
    () {
      final deg0 = cssLinearGradientAlignment(0);
      expect(deg0.begin.x, closeTo(0, 1e-6));
      expect(deg0.begin.y, closeTo(1, 1e-6));
      expect(deg0.end.x, closeTo(0, 1e-6));
      expect(deg0.end.y, closeTo(-1, 1e-6));

      final deg90 = cssLinearGradientAlignment(90);
      expect(deg90.begin.x, closeTo(-1, 1e-6));
      expect(deg90.begin.y, closeTo(0, 1e-6));
      expect(deg90.end.x, closeTo(1, 1e-6));
      expect(deg90.end.y, closeTo(0, 1e-6));

      final deg180 = cssLinearGradientAlignment(180);
      expect(deg180.begin.x, closeTo(0, 1e-6));
      expect(deg180.begin.y, closeTo(-1, 1e-6));
      expect(deg180.end.x, closeTo(0, 1e-6));
      expect(deg180.end.y, closeTo(1, 1e-6));

      final deg150 = cssLinearGradientAlignment(150);
      expect(deg150.begin.x, closeTo(-0.5, 1e-6));
      expect(deg150.begin.y, closeTo(-0.866025, 1e-4));
      expect(deg150.end.x, closeTo(0.5, 1e-6));
      expect(deg150.end.y, closeTo(0.866025, 1e-4));
    },
  );

  test(
    'cssSaturationColorMatrix returns identity matrix for saturation 1.0',
    () {
      final m = cssSaturationColorMatrix(1.0);
      expect(m, hasLength(20));
      expect(m[0], closeTo(1.0, 1e-6));
      expect(m[6], closeTo(1.0, 1e-6));
      expect(m[12], closeTo(1.0, 1e-6));
      expect(m[18], closeTo(1.0, 1e-6));
      expect(m[1], closeTo(0.0, 1e-6));
      expect(m[5], closeTo(0.0, 1e-6));
    },
  );

  testWidgets(
    'KGlass tabBar variant, KInkSurface, and KHeroSurface render cleanly in Dark and Light',
    (WidgetTester tester) async {
      for (final theme in [KoshyaTheme.dark, KoshyaTheme.light]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  KGlass(
                    variant: KGlassVariant.tabBar,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    child: const SizedBox(
                      width: 200,
                      height: 60,
                      child: Center(child: Text('Tab')),
                    ),
                  ),
                  const KInkSurface(
                    child: SizedBox(
                      width: 120,
                      height: 52,
                      child: Center(child: Text('Save')),
                    ),
                  ),
                  const KHeroSurface(
                    child: SizedBox(
                      width: 240,
                      height: 120,
                      child: Text('Hero'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(BackdropFilter), findsOneWidget);
      }

      // High contrast removes BackdropFilter on tabBar glass too.
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: MediaQuery(
            data: const MediaQueryData(highContrast: true),
            child: Scaffold(
              body: KEffectsScope(
                config: const KEffectsConfig(glass: true),
                child: KGlass(
                  variant: KGlassVariant.tabBar,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  child: const Text('Solid'),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(kCardShadows(KColors.light), hasLength(3));
      expect(kCardShadows(KColors.dark), hasLength(1));
    },
  );
}
