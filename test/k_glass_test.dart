import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/components/k_glass.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'KGlass renders single BackdropFilter inside RepaintBoundary when enabled',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.light,
          home: const Scaffold(
            body: KEffectsScope(
              config: KEffectsConfig(glass: true),
              child: KGlass(
                borderRadius: BorderRadius.all(Radius.circular(KRadius.pill)),
                child: Text('Glass content'),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byType(BackdropFilter),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
      expect(find.text('Glass content'), findsOneWidget);
    },
  );

  testWidgets(
    'KGlass removes BackdropFilter and uses solid fallback when switch is OFF',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.light,
          home: Scaffold(
            body: KEffectsScope(
              config: const KEffectsConfig(glass: false),
              child: KGlass(
                borderRadius: const BorderRadius.all(
                  Radius.circular(KRadius.pill),
                ),
                solidFallbackColor: KColors.light.surface,
                child: const Text('Solid content'),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Solid content'), findsOneWidget);
    },
  );

  testWidgets(
    'KGlass removes BackdropFilter automatically when MediaQuery.highContrast is true',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.light,
          home: const MediaQuery(
            data: MediaQueryData(highContrast: true),
            child: Scaffold(
              body: KEffectsScope(
                config: KEffectsConfig(glass: true),
                child: KGlass(
                  borderRadius: BorderRadius.all(Radius.circular(KRadius.pill)),
                  child: Text('Contrast fallback'),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Contrast fallback'), findsOneWidget);
    },
  );
}
