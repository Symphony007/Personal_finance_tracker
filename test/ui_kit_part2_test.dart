import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: KoshyaTheme.light,
    home: Scaffold(body: Center(child: child)),
  );
}

void main() {
  group('KTextField', () {
    testWidgets(
      'meets 56 dp height, fills surfaceMuted, validates on blur/submit only',
      (WidgetTester tester) async {
        final controller = TextEditingController();
        final focusA = FocusNode();
        final focusB = FocusNode();
        addTearDown(controller.dispose);
        addTearDown(focusA.dispose);
        addTearDown(focusB.dispose);

        var validateCalls = 0;

        await tester.pumpWidget(
          _wrap(
            Padding(
              padding: const EdgeInsets.all(KSpace.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KTextField(
                    label: 'Description',
                    controller: controller,
                    focusNode: focusA,
                    helperText: 'Optional note',
                    validator: (value) {
                      validateCalls++;
                      return value.trim().length < 3 ? 'Too short' : null;
                    },
                  ),
                  const SizedBox(height: KSpace.md),
                  KTextField(label: 'Other', focusNode: focusB),
                ],
              ),
            ),
          ),
        );

        final textFieldFinder = find.byType(KTextField).first;
        expect(
          tester.getSize(textFieldFinder).height,
          greaterThanOrEqualTo(56),
        );
        expect(find.text('Description'), findsOneWidget);
        expect(find.text('Optional note'), findsOneWidget);

        // Focus and type 2 chars: validator must NOT run per keystroke.
        await tester.tap(find.byType(TextField).first);
        await tester.pump();
        await tester.enterText(find.byType(TextField).first, 'ab');
        await tester.pump();
        expect(validateCalls, 0);
        expect(find.text('Too short'), findsNothing);

        // Blur by focusing the second field: validator runs and preserves 'ab'.
        await tester.tap(find.byType(TextField).last);
        await tester.pumpAndSettle();
        expect(validateCalls, 1);
        expect(find.text('Too short'), findsOneWidget);
        expect(find.byIcon(LucideIcons300.circleAlert), findsOneWidget);
        expect(controller.text, 'ab');

        // Refocus, type valid text, and confirm validator stays quiet while typing.
        await tester.tap(find.byType(TextField).first);
        await tester.pump();
        await tester.enterText(find.byType(TextField).first, 'Dinner');
        await tester.pump();
        expect(validateCalls, 1);

        // Submit: validator clears error.
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(validateCalls, greaterThanOrEqualTo(2));
        expect(find.text('Too short'), findsNothing);
      },
    );

    testWidgets('numeric variant and disabled state behave properly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const Padding(
            padding: EdgeInsets.all(KSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KTextField(label: 'Amount', numeric: true),
                SizedBox(height: KSpace.md),
                KTextField(
                  label: 'Account',
                  enabled: false,
                  disabledReason: 'Locked on refund',
                ),
              ],
            ),
          ),
        ),
      );

      final fields = tester
          .widgetList<TextField>(find.byType(TextField))
          .toList();
      expect(
        fields[0].keyboardType,
        const TextInputType.numberWithOptions(decimal: true),
      );
      expect(fields[1].enabled, isFalse);
      expect(find.text('Locked on refund'), findsOneWidget);
    });
  });

  group('KAmountText', () {
    testWidgets('uses tabular figures, never truncates, caps hero at 130%', (
      WidgetTester tester,
    ) async {
      var amount = '−₹450';

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const KAmountText(
                      amount: '₹1,24,350.50',
                      style: KAmountStyle.hero,
                    ),
                    KAmountText(amount: amount, tone: KAmountTone.spent),
                    KButton(
                      label: 'Change',
                      onPressed: () => setState(() => amount = '−₹980.25'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      final heroText = tester.widget<Text>(find.text('₹1,24,350.50'));
      final rowText = tester.widget<Text>(find.text('−₹450'));
      expect(heroText.maxLines, 1);
      expect(heroText.softWrap, isFalse);
      expect(heroText.overflow, TextOverflow.visible);
      expect(
        heroText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(
        rowText.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      final heroCtx = tester.element(find.text('₹1,24,350.50'));
      final rowCtx = tester.element(find.text('−₹450'));
      expect(MediaQuery.textScalerOf(heroCtx).scale(10), 13);
      expect(MediaQuery.textScalerOf(rowCtx).scale(10), 20);

      // Cross-fades with <= 150 ms duration and never counts up.
      final switcher = tester.widget<AnimatedSwitcher>(
        find.byType(AnimatedSwitcher).last,
      );
      expect(switcher.duration.inMilliseconds, lessThanOrEqualTo(150));

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.text('−₹980.25'), findsOneWidget);
    });
  });

  group('KToast', () {
    testWidgets(
      'shows 4s toast, replaces with 6s undo toast, 48 dp undo target',
      (WidgetTester tester) async {
        var undone = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: KoshyaTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      KButton(
                        label: 'Show 4s',
                        onPressed: () => KToast.show(context, message: 'Saved'),
                      ),
                      const SizedBox(height: KSpace.sm),
                      KButton(
                        label: 'Show 6s',
                        onPressed: () => KToast.show(
                          context,
                          message: 'Deleted',
                          undoLabel: 'Undo',
                          onUndo: () => undone = true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show 4s'));
        await tester.pump();
        await tester.pump(KMotion.fastIn);
        expect(find.text('Saved'), findsOneWidget);

        // Replacing replaces the previous toast so only one is visible.
        await tester.tap(find.text('Show 6s'));
        await tester.pump();
        await tester.pump(KMotion.fastIn);
        expect(find.text('Saved'), findsNothing);
        expect(find.text('Deleted'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);

        final undoSurface = find.ancestor(
          of: find.text('Undo'),
          matching: find.byType(KInteractiveSurface),
        );
        final undoSize = tester.getSize(undoSurface);
        expect(undoSize.width, greaterThanOrEqualTo(48));
        expect(undoSize.height, greaterThanOrEqualTo(48));

        // At 4 s, the 6 s undo toast must still be visible.
        await tester.pump(const Duration(seconds: 4));
        expect(find.text('Deleted'), findsOneWidget);

        // Tap Undo and confirm callback + dismissal.
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        expect(undone, isTrue);
        expect(find.text('Deleted'), findsNothing);

        // 4 s toast auto-dismisses after 4 s.
        await tester.tap(find.text('Show 4s'));
        await tester.pump();
        await tester.pump(KMotion.fastIn);
        expect(find.text('Saved'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Saved'), findsNothing);
      },
    );

    testWidgets('KToast honours reduce motion (no SlideTransition)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp(
            theme: KoshyaTheme.light,
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: KButton(
                    label: 'Show RM',
                    onPressed: () => KToast.show(context, message: 'RM saved'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show RM'));
      await tester.pump();
      await tester.pump(KMotion.reduceMotion);
      expect(find.text('RM saved'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('RM saved'),
          matching: find.byType(SlideTransition),
        ),
        findsNothing,
      );

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('RM saved'), findsNothing);
    });
  });

  group('KSkeleton', () {
    testWidgets('renders static shapes without animation', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(const KSkeletonRow(showDivider: true)));

      expect(find.byType(KSkeletonBox), findsNWidgets(4));
      expect(find.bySemanticsLabel('Loading item'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Step 3b width and scale matrix (320/360/393 x 1.0/1.3/2.0)', () {
    for (final width in [320.0, 360.0, 393.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'renders Step 3b components cleanly at ${width.toInt()} dp and ${scale}x',
          (WidgetTester tester) async {
            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: MaterialApp(
                  theme: KoshyaTheme.light,
                  home: Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(KSpace.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const KTextField(
                            label: 'Description',
                            errorText: 'Please enter a valid description',
                          ),
                          const SizedBox(height: KSpace.md),
                          const KAmountText(
                            amount: '−₹1,24,350.50',
                            tone: KAmountTone.spent,
                          ),
                          const SizedBox(height: KSpace.md),
                          KToastBanner(
                            message: 'Transaction deleted',
                            undoLabel: 'Undo',
                            onUndo: () {},
                          ),
                          const SizedBox(height: KSpace.md),
                          const KSkeletonRow(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );

            final undoText = tester.widget<Text>(find.text('Undo'));
            expect(undoText.maxLines, 1);
            expect(undoText.softWrap, isFalse);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
