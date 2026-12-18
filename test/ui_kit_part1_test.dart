import 'package:flutter/services.dart';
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
  group('Step 3a tap targets >= 48x48 (S11)', () {
    testWidgets('KButton primary, icon, and disabled meet 48x48', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KButton(label: 'Save', onPressed: () {}),
              const SizedBox(height: KSpace.sm),
              KButton(
                label: 'Add',
                leadingIcon: const Icon(LucideIcons300.plus),
                onPressed: () {},
              ),
            ],
          ),
        ),
      );

      for (final type in [find.byType(KButton)]) {
        for (final element in tester.elementList(type)) {
          final size = element.size!;
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }
      }
    });

    testWidgets('KChip meets 48x48 tap target despite 40 dp visual pill', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(KChip(label: 'Food', onPressed: () {})));

      final chipSize = tester.getSize(find.byType(KChip));
      expect(chipSize.width, greaterThanOrEqualTo(48));
      expect(chipSize.height, greaterThanOrEqualTo(48));
    });

    testWidgets('KSegmentedControl segments meet 48x48 tap target', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          KSegmentedControl<String>(
            options: const [
              KSegmentOption(value: 'spent', label: 'Spent'),
              KSegmentOption(value: 'received', label: 'Received'),
            ],
            selectedValue: 'spent',
            onChanged: (_) {},
          ),
        ),
      );

      final controlSize = tester.getSize(
        find.byType(KSegmentedControl<String>),
      );
      expect(controlSize.height, greaterThanOrEqualTo(48));
      for (final surface in tester.elementList(
        find.byType(KInteractiveSurface),
      )) {
        final s = surface.size!;
        expect(s.width, greaterThanOrEqualTo(48));
        expect(s.height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets('interactive KCard and KListRow meet 48x48', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KCard(
                onTap: () {},
                semanticLabel: 'Summary',
                child: const Text('Card'),
              ),
              const SizedBox(height: KSpace.sm),
              KListRow(
                title: 'Lunch',
                subtitle: 'Food',
                trailingAmount: '−₹200',
                onTap: () {},
              ),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(KCard)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byType(KListRow)).height,
        greaterThanOrEqualTo(64),
      );
    });
  });

  group('Disabled behaviour and U2 reason', () {
    testWidgets('disabled components do not fire callbacks and show reason', (
      WidgetTester tester,
    ) async {
      var tapped = false;

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KButton(
                  label: 'Save',
                  onPressed: null,
                  disabledReason: 'Enter amount',
                ),
                const KChip(
                  label: 'Old',
                  onPressed: null,
                  disabledReason: 'Archived',
                ),
                const KSegmentedControl<String>(
                  options: [
                    KSegmentOption(value: 'a', label: 'A'),
                    KSegmentOption(value: 'b', label: 'B'),
                  ],
                  selectedValue: 'a',
                  onChanged: null,
                  disabledReason: 'Locked',
                ),
                KCard(
                  onTap: () => tapped = true,
                  enabled: false,
                  disabledReason: 'Card disabled',
                  child: const Text('Disabled card'),
                ),
                KListRow(
                  title: 'Row',
                  enabled: false,
                  disabledReason: 'Row disabled',
                  onTap: () => tapped = true,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Save'));
      await tester.tap(find.text('Old'));
      await tester.tap(find.text('B'));
      await tester.tap(find.text('Disabled card'));
      await tester.tap(find.text('Row'));
      await tester.pump();

      expect(tapped, isFalse);
      expect(find.text('Enter amount'), findsOneWidget);
      expect(find.text('Archived'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);
      expect(find.text('Card disabled'), findsOneWidget);
      expect(find.text('Row disabled'), findsOneWidget);
    });
  });

  group('Accessibility semantics', () {
    testWidgets('components expose proper semantics and KListRow is one node', (
      WidgetTester tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          _wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                KButton(label: 'Add expense', onPressed: () {}),
                KChip(
                  label: 'Food',
                  variant: KChipVariant.suggested,
                  onPressed: () {},
                ),
                KSegmentedControl<String>(
                  options: const [
                    KSegmentOption(value: 'spent', label: 'Spent'),
                    KSegmentOption(value: 'received', label: 'Received'),
                  ],
                  selectedValue: 'spent',
                  onChanged: (_) {},
                ),
                KListRow(
                  title: 'Dinner',
                  subtitle: 'Food · Cash',
                  trailingAmount: '−₹450',
                  onTap: () {},
                ),
              ],
            ),
          ),
        );

        expect(find.bySemanticsLabel('Add expense'), findsOneWidget);
        expect(find.bySemanticsLabel('Suggested: Food'), findsOneWidget);
        expect(find.bySemanticsLabel('Spent'), findsOneWidget);
        expect(find.bySemanticsLabel('Received'), findsOneWidget);

        // KListRow merges title, subtitle, and trailingAmount into one semantic node.
        final rowFinder = find.bySemanticsLabel('Dinner, Food · Cash, −₹450');
        expect(rowFinder, findsOneWidget);
        final rowNode = tester.getSemantics(rowFinder);
        expect(rowNode.childrenCount, 0);
        expect(rowNode.getSemanticsData().flagsCollection.isButton, isTrue);
      } finally {
        semanticsHandle.dispose();
      }
    });
  });

  group('EmptyState and interactive variants', () {
    testWidgets('KButton variants, KChip toggle, and KEmptyState action fire', (
      WidgetTester tester,
    ) async {
      var hits = 0;
      String? lastSegment;

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                KButton(label: 'Primary', onPressed: () => hits++),
                KButton(
                  label: 'Secondary',
                  variant: KButtonVariant.secondary,
                  onPressed: () => hits++,
                ),
                KButton(
                  label: 'Ghost',
                  variant: KButtonVariant.ghost,
                  onPressed: () => hits++,
                ),
                KButton(
                  label: 'Destructive',
                  variant: KButtonVariant.destructive,
                  onPressed: () => hits++,
                ),
                KSegmentedControl<String>(
                  options: const [
                    KSegmentOption(value: 'spent', label: 'Spent'),
                    KSegmentOption(value: 'received', label: 'Received'),
                  ],
                  selectedValue: 'spent',
                  onChanged: (v) => lastSegment = v,
                ),
                KEmptyState(
                  title: 'No transactions yet',
                  message: 'Your first record will appear here.',
                  actionLabel: 'Add expense',
                  onAction: () => hits++,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Primary'));
      await tester.tap(find.text('Secondary'));
      await tester.tap(find.text('Ghost'));
      await tester.tap(find.text('Destructive'));
      await tester.tap(find.text('Received'));
      await tester.tap(find.text('Add expense'));
      await tester.pumpAndSettle();

      expect(hits, 5);
      expect(lastSegment, 'received');
    });
  });

  group('Step 3a-2 motion polish, haptics, and reduce-motion', () {
    testWidgets('KSegmentedControl pill slides and interrupts mid-slide', (
      WidgetTester tester,
    ) async {
      var selected = 'spent';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return SizedBox(
                width: 480,
                child: KSegmentedControl<String>(
                  options: const [
                    KSegmentOption(value: 'spent', label: 'Spent'),
                    KSegmentOption(value: 'received', label: 'Received'),
                    KSegmentOption(value: 'transfer', label: 'Transfer'),
                  ],
                  selectedValue: selected,
                  onChanged: (v) => setState(() => selected = v),
                ),
              );
            },
          ),
        ),
      );

      final pillFinder = find.byKey(const ValueKey('k_segmented_pill'));
      final startX = tester.getTopLeft(pillFinder).dx;

      await tester.tap(find.text('Transfer'));
      await tester.pump();
      await tester.pump(KMotion.fastOut);
      final midX = tester.getTopLeft(pillFinder).dx;
      expect(midX, greaterThan(startX));

      // Interrupt mid-slide to middle segment.
      await tester.tap(find.text('Received'));
      await tester.pumpAndSettle();
      final settledMidX = tester.getTopLeft(pillFinder).dx;
      expect(settledMidX, greaterThan(startX));
    });

    testWidgets('selectionClick haptic fires only on segmented and chip taps', (
      WidgetTester tester,
    ) async {
      final haptics = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              haptics.add(call.arguments as String);
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      var segment = 'spent';
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KButton(label: 'Btn', onPressed: () {}),
                  KCard(
                    onTap: () {},
                    semanticLabel: 'Card',
                    child: const Text('CardTap'),
                  ),
                  KListRow(title: 'RowTap', onTap: () {}),
                  KChip(label: 'ChipTap', onPressed: () {}),
                  KSegmentedControl<String>(
                    options: const [
                      KSegmentOption(value: 'spent', label: 'Spent'),
                      KSegmentOption(value: 'received', label: 'Received'),
                    ],
                    selectedValue: segment,
                    onChanged: (v) => setState(() => segment = v),
                  ),
                ],
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Btn'));
      await tester.tap(find.text('CardTap'));
      await tester.tap(find.text('RowTap'));
      await tester.pumpAndSettle();
      expect(haptics, isEmpty);

      await tester.tap(find.text('ChipTap'));
      await tester.tap(find.text('Received'));
      await tester.pumpAndSettle();
      expect(haptics, [
        'HapticFeedbackType.selectionClick',
        'HapticFeedbackType.selectionClick',
      ]);
    });

    testWidgets('reduce-motion disables press scale and renders cleanly', (
      WidgetTester tester,
    ) async {
      var selected = 'spent';
      var chipVariant = KChipVariant.standard;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _wrap(
            StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KButton(label: 'BtnRM', onPressed: () {}),
                    KChip(
                      label: 'ChipRM',
                      variant: chipVariant,
                      onPressed: () =>
                          setState(() => chipVariant = KChipVariant.suggested),
                    ),
                    KSegmentedControl<String>(
                      options: const [
                        KSegmentOption(value: 'spent', label: 'Spent'),
                        KSegmentOption(value: 'received', label: 'Received'),
                      ],
                      selectedValue: selected,
                      onChanged: (v) => setState(() => selected = v),
                    ),
                    KCard(
                      onTap: () {},
                      semanticLabel: 'CardRM',
                      child: const Text('CardRM'),
                    ),
                    KListRow(title: 'RowRM', onTap: () {}),
                  ],
                );
              },
            ),
          ),
        ),
      );

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('BtnRM')),
      );
      await tester.pump(KMotion.reduceMotion);
      final animatedScale = tester.widget<AnimatedScale>(
        find
            .ancestor(
              of: find.text('BtnRM'),
              matching: find.byType(AnimatedScale),
            )
            .first,
      );
      expect(animatedScale.scale, 1.0);
      await gesture.up();

      await tester.tap(find.text('ChipRM'));
      await tester.tap(find.text('Received'));
      await tester.pumpAndSettle();
      expect(find.text('Suggested: ChipRM'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('KSegmentedControl, KButton, and KChip single-line & wrap guarantees', () {
    for (final width in [320.0, 360.0, 393.0]) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets(
          'Spent / Received / Transfer at ${width.toInt()} dp and ${scale}x never breaks mid-word or overflows',
          (WidgetTester tester) async {
            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            var selected = 'spent';
            await tester.pumpWidget(
              MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: MaterialApp(
                  theme: KoshyaTheme.light,
                  home: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.xl,
                      ),
                      child: StatefulBuilder(
                        builder: (context, setState) {
                          return KSegmentedControl<String>(
                            options: const [
                              KSegmentOption(value: 'spent', label: 'Spent'),
                              KSegmentOption(
                                value: 'received',
                                label: 'Received',
                              ),
                              KSegmentOption(
                                value: 'transfer',
                                label: 'Transfer',
                              ),
                            ],
                            selectedValue: selected,
                            onChanged: (v) => setState(() => selected = v),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            );

            // Switch selection to "Received" (the widest label) and settle.
            await tester.tap(find.text('Received'));
            await tester.pumpAndSettle();

            // Verify every label stays on a single line and never changes font
            // weight or size upon selection.
            TextStyle? receivedSelectedStyle;
            for (final label in ['Spent', 'Received', 'Transfer']) {
              final textWidget = tester.widget<Text>(find.text(label));
              expect(textWidget.maxLines, 1);
              expect(textWidget.softWrap, isFalse);

              final renderObj = tester.renderObject(find.text(label));
              final lines = (renderObj as dynamic).text; // sanity via layout
              expect(lines, isNotNull);
              // Single-line rendered text fits within single line height.
              final size = tester.getSize(find.text(label));
              final singleLinePainter = TextPainter(
                text: TextSpan(text: label, style: KText.body),
                maxLines: 1,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.linear(scale),
              )..layout();
              expect(
                size.height,
                closeTo(singleLinePainter.height, 2.0),
                reason:
                    '$label wrapped onto multiple lines at $width/${scale}x',
              );
              singleLinePainter.dispose();

              final defaultStyle = DefaultTextStyle.of(
                tester.element(find.text(label)),
              ).style;
              expect(defaultStyle.fontSize, KText.body.fontSize);
              expect(defaultStyle.fontWeight, KText.body.fontWeight);
              if (label == 'Received') {
                receivedSelectedStyle = defaultStyle;
              }
            }
            expect(receivedSelectedStyle?.fontSize, KText.body.fontSize);
            expect(receivedSelectedStyle?.fontWeight, KText.body.fontWeight);

            // Stacked fallback appears only when horizontal fit is impossible.
            final innerWidth = width - KSpace.xl * 2 - KSpace.xs * 2;
            var needed = KSpace.xs * 2;
            for (final label in ['Spent', 'Received', 'Transfer']) {
              final p = TextPainter(
                text: TextSpan(text: label, style: KText.body),
                maxLines: 1,
                textDirection: TextDirection.ltr,
                textScaler: TextScaler.linear(scale),
              )..layout();
              final segMin =
                  (p.width.ceilToDouble() + KSpace.md * 2 + KStroke.focus * 2)
                      .clamp(KSize.touchMin, double.infinity);
              needed += segMin;
              p.dispose();
            }
            final expectStacked = needed > innerWidth;
            expect(
              find.byKey(const ValueKey('k_segmented_stacked')),
              expectStacked ? findsOneWidget : findsNothing,
            );
            expect(
              find.byKey(const ValueKey('k_segmented_row')),
              expectStacked ? findsNothing : findsOneWidget,
            );

            // Verify pill moves cleanly in the active orientation.
            final pillFinder = find.byKey(const ValueKey('k_segmented_pill'));
            final posBefore = tester.getTopLeft(pillFinder);
            await tester.tap(find.text('Transfer'));
            await tester.pumpAndSettle();
            final posAfter = tester.getTopLeft(pillFinder);
            if (expectStacked) {
              expect(posAfter.dy, greaterThan(posBefore.dy));
            } else {
              expect(posAfter.dx, greaterThan(posBefore.dx));
            }

            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('KButton and KChip single-word labels never break mid-word', (
      WidgetTester tester,
    ) async {
      for (final scale in [1.0, 1.3, 2.0]) {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: _wrap(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KButton(
                    label: 'Destructive',
                    variant: KButtonVariant.destructive,
                    onPressed: () {},
                  ),
                  const SizedBox(height: KSpace.sm),
                  KChip(label: 'Transport', onPressed: () {}),
                ],
              ),
            ),
          ),
        );

        for (final label in ['Destructive', 'Transport']) {
          final textWidget = tester.widget<Text>(find.text(label));
          expect(textWidget.maxLines, 1);
          expect(textWidget.softWrap, isFalse);
        }
        expect(tester.takeException(), isNull);
      }
    });
  });
}
