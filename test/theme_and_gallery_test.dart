import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/design_system_gallery_screen.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'KoshyaTheme.light and .dark override Material 3 defaults with tokens',
    () {
      for (final (theme, p) in [
        (KoshyaTheme.light, KColors.light),
        (KoshyaTheme.dark, KColors.dark),
      ]) {
        expect(theme.useMaterial3, isTrue);
        expect(theme.scaffoldBackgroundColor, p.canvas);
        expect(theme.colorScheme.primary, p.ink);
        expect(theme.colorScheme.onPrimary, p.onInk);
        expect(theme.colorScheme.surface, p.surface);
        expect(theme.colorScheme.error, p.destructive);
        expect(theme.colorScheme.surfaceTint, KColors.transparent);
        expect(theme.cardTheme.elevation, 0);
        expect(theme.cardTheme.surfaceTintColor, KColors.transparent);
        expect(theme.bottomSheetTheme.backgroundColor, p.surface);
        expect(theme.textTheme.displayLarge?.fontSize, KText.hero.fontSize);
        expect(theme.textTheme.bodyMedium?.fontSize, KText.body.fontSize);
        expect(theme.extension<KPalette>(), p);
      }
    },
  );

  testWidgets('DesignSystemGalleryScreen renders all token sections at 100%', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: KoshyaTheme.light,
        home: const DesignSystemGalleryScreen(),
      ),
    );

    expect(find.text('Design system'), findsOneWidget);
    expect(find.text('Colour tokens'), findsOneWidget);
    expect(find.text('surfaceFloating'), findsOneWidget);
    expect(find.text('received'), findsOneWidget);
    expect(find.text('destructive'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('November'), KSize.listRowMin);
    expect(find.text('₹1,24,350.50'), findsOneWidget);
    expect(find.text('Quietly in order'), findsOneWidget);
    expect(find.text('November'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Spacing & sizes'),
      KSize.listRowMin,
    );
    expect(find.text('Spacing & sizes'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Radius tokens'),
      KSize.listRowMin,
    );
    expect(find.text('Radius tokens'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Animate sample'),
      KSize.listRowMin,
    );
    expect(find.text('Motion tokens'), findsOneWidget);
    await tester.tap(find.text('Animate sample'));
    await tester.pumpAndSettle();
    expect(find.text('Reset sample'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('UI kit — buttons & chips'),
      KSize.listRowMin,
    );
    expect(find.text('UI kit — buttons & chips'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('No transactions yet'),
      KSize.listRowMin,
    );
    expect(find.text('Dinner with friends'), findsOneWidget);
    expect(find.text('No transactions yet'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('393 dp inner track'),
      KSize.listRowMin,
    );
    expect(find.text('Motion check'), findsOneWidget);
    expect(find.text('393 dp inner track'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Show 6s undo toast'),
      KSize.listRowMin,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Show 6s undo toast'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Amount keypad'),
      KSize.listRowMin,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Amount keypad'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'DesignSystemGalleryScreen survives 200% scale with hero capped at 130%',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.light,
          home: const DesignSystemGalleryScreen(),
        ),
      );

      await tester.tap(find.text('200%'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('₹1,24,350.50'),
        KSize.listRowMin,
        maxScrolls: 100,
      );
      final heroContext = tester.element(find.text('₹1,24,350.50'));
      expect(MediaQuery.textScalerOf(heroContext).scale(10), 13);

      await tester.scrollUntilVisible(
        find.text('Categories appear as you add expenses.'),
        KSize.listRowMin,
        maxScrolls: 100,
      );
      final bodyContext = tester.element(
        find.text('Categories appear as you add expenses.'),
      );
      expect(MediaQuery.textScalerOf(bodyContext).scale(10), 20);

      await tester.scrollUntilVisible(
        find.text('Animate sample'),
        KSize.listRowMin,
        maxScrolls: 100,
      );
      expect(find.text('Motion tokens'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('No transactions yet'),
        KSize.listRowMin,
        maxScrolls: 100,
      );
      expect(find.text('No transactions yet'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('393 dp inner track'),
        KSize.listRowMin,
        maxScrolls: 120,
      );
      expect(find.text('393 dp inner track'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Show 6s undo toast'),
        KSize.listRowMin,
        maxScrolls: 120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Show 6s undo toast'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Amount keypad'),
        KSize.listRowMin,
        maxScrolls: 120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Amount keypad'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
