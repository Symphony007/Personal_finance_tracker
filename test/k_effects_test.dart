import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/dev/shared/effects_debug_screen.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'KEffectsConfig defaults ON and honours highContrast & disableAnimations',
    () {
      const defaults = KEffectsConfig();
      expect(defaults.glass, isTrue);
      expect(defaults.ambient, isTrue);
      expect(defaults.countUp, isTrue);

      final fallback = defaults.resolve(
        highContrast: true,
        disableAnimations: true,
      );
      expect(fallback.glass, isFalse);
      expect(fallback.ambient, isFalse);
      expect(fallback.countUp, isFalse);

      final highContrastOnly = defaults.resolve(
        highContrast: true,
        disableAnimations: false,
      );
      expect(highContrastOnly.glass, isFalse);
      expect(highContrastOnly.ambient, isTrue);
      expect(highContrastOnly.countUp, isTrue);
    },
  );

  testWidgets(
    'EffectsDebugScreen toggles switches and displays fallback readout',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              highContrast: true,
              disableAnimations: true,
            ),
            child: MaterialApp(
              theme: KoshyaTheme.light,
              home: const EffectsDebugScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('glass: OFF (fallback: highContrast)'), findsOneWidget);
      expect(
        find.text('ambient: OFF (fallback: reduceMotion)'),
        findsOneWidget,
      );
      expect(
        find.text('countUp: OFF (fallback: reduceMotion)'),
        findsOneWidget,
      );

      await tester.tap(find.text('Frosted glass'));
      await tester.pumpAndSettle();
      expect(find.text('glass: OFF'), findsOneWidget);
    },
  );
}
