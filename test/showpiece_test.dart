import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/dev/shared/showpiece_screen.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'KCountUp reports final semantics immediately and lands on exact paise',
    (WidgetTester tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final target = Money.fromRupees(124350, 50);
        await tester.pumpWidget(
          MaterialApp(
            theme: KoshyaTheme.light,
            home: Scaffold(
              body: KEffectsScope(
                config: const KEffectsConfig(
                  glass: true,
                  ambient: true,
                  countUp: true,
                ),
                child: KCountUp(value: target),
              ),
            ),
          ),
        );

        // Semantics immediately announces final value on frame 0.
        expect(find.bySemanticsLabel(target.format()), findsOneWidget);

        // Mid-animation text is intermediate (not yet final), or advancing completes exactly.
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.bySemanticsLabel(target.format()), findsOneWidget);

        await tester.pump(KMotion.showpiece);
        await tester.pump();
        expect(find.text(target.format()), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('KCountUp skips animation when countUp is OFF or reduce-motion', (
    WidgetTester tester,
  ) async {
    final target = Money.fromRupees(52910);

    // Effects switch OFF.
    await tester.pumpWidget(
      MaterialApp(
        theme: KoshyaTheme.light,
        home: Scaffold(
          body: KEffectsScope(
            config: const KEffectsConfig(
              glass: true,
              ambient: true,
              countUp: false,
            ),
            child: KCountUp(value: target),
          ),
        ),
      ),
    );
    expect(find.text(target.format()), findsOneWidget);

    // OS reduce-motion ON.
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: KoshyaTheme.light,
          home: Scaffold(
            body: KEffectsScope(
              config: const KEffectsConfig(
                glass: true,
                ambient: true,
                countUp: true,
              ),
              child: KCountUp(value: Money.fromRupees(38420, 50)),
            ),
          ),
        ),
      ),
    );
    expect(find.text('₹38,420.50'), findsOneWidget);
  });

  testWidgets(
    'KAmbientGlow stops animation under TickerMode off, ambient off, and reduce-motion',
    (WidgetTester tester) async {
      Widget buildGlow({
        required bool tickerEnabled,
        required bool ambientEffect,
        required bool disableAnimations,
      }) {
        return MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: MaterialApp(
            theme: KoshyaTheme.light,
            home: TickerMode(
              enabled: tickerEnabled,
              child: KEffectsScope(
                config: KEffectsConfig(
                  glass: true,
                  ambient: ambientEffect,
                  countUp: true,
                ),
                child: const Scaffold(
                  body: KAmbientGlow(child: Text('Card content')),
                ),
              ),
            ),
          ),
        );
      }

      // TickerMode OFF: settles immediately without pending repeating frames.
      await tester.pumpWidget(
        buildGlow(
          tickerEnabled: false,
          ambientEffect: true,
          disableAnimations: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Card content'), findsOneWidget);

      // Ambient effect OFF: settles immediately.
      await tester.pumpWidget(
        buildGlow(
          tickerEnabled: true,
          ambientEffect: false,
          disableAnimations: false,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Card content'), findsOneWidget);

      // Reduce-motion ON: settles immediately.
      await tester.pumpWidget(
        buildGlow(
          tickerEnabled: true,
          ambientEffect: true,
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Card content'), findsOneWidget);
    },
  );

  testWidgets('KSparkline renders and stops ping under reduce-motion', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          theme: KoshyaTheme.light,
          home: const Scaffold(
            body: KEffectsScope(
              config: KEffectsConfig(
                glass: true,
                ambient: false,
                countUp: false,
              ),
              child: KSparkline(values: [0, 1000, 2500, 4000]),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KSparkline), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ShowpieceScreen renders without overflow at 320x640 and 2.0x', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(2.0),
            disableAnimations: true,
          ),
          child: MaterialApp(
            theme: KoshyaTheme.light,
            home: const ShowpieceScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Hero amount comparison'), findsOneWidget);

    // Scroll down to verify KCountUp, KAmbientGlow, and KSparkline sections.
    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(ListView), const Offset(0, -1600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
