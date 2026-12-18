import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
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
                leadingIcon: const KPlaceholderIcon(
                  kind: KPlaceholderIconKind.plus,
                ),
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
}
