import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/ui/components/k_category_tile.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('KCategoryTile icon box scales proportionally from 28/44 ratio', () {
    expect(KCategoryTile.iconSizeFor(44), closeTo(28.0, 0.001));
    expect(KCategoryTile.iconSizeFor(40), closeTo(25.454, 0.01));
    expect(KCategoryTile.iconSizeFor(48), closeTo(30.545, 0.01));
  });

  testWidgets(
    'KCategoryTile renders glass circle with NO BackdropFilter, white icon for active, muted for Needs category, and ring+check when selected',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: const Scaffold(
            body: Row(
              children: [
                KCategoryTile(iconName: 'food_dining', size: KSize.txTile),
                KCategoryTile(
                  iconName: 'tag',
                  size: KSize.txTile,
                  isMuted: true,
                ),
                KCategoryTile(
                  iconName: 'games',
                  size: KSize.touchMin,
                  selected: true,
                  showCheckBadge: true,
                ),
              ],
            ),
          ),
        ),
      );

      // Zero live blur inside category tiles.
      expect(find.byType(BackdropFilter), findsNothing);

      final icons = tester.widgetList<KIcon>(find.byType(KIcon)).toList();
      expect(icons[0].name, 'food_dining');
      expect(icons[0].size, closeTo(28.0, 0.001));
      expect(icons[0].color, KColors.dark.ink);

      expect(icons[1].name, 'tag');
      expect(icons[1].color, KColors.dark.textSecondary);

      expect(icons[2].name, 'games');
      expect(icons[2].color, KColors.dark.ink);
      // Selected badge renders check icon alongside outer focus ring.
      expect(icons.any((i) => i.name == 'check'), isTrue);

      final boxes = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(KCategoryTile),
              matching: find.byType(DecoratedBox),
            ),
          )
          .toList();
      final firstDeco = boxes.first.decoration as BoxDecoration;
      expect(firstDeco.borderRadius, BorderRadius.circular(KSize.txTile / 2));
      expect(firstDeco.gradient, isA<LinearGradient>());
      final border = firstDeco.border! as Border;
      expect(border.top.color, KColors.dark.glassBorder);
      expect(border.top.width, KStroke.thin);

      // Selected circle uses 2 dp ink ring.
      final selectedBox = boxes.firstWhere((b) {
        final d = b.decoration;
        if (d is! BoxDecoration || d.border is! Border) return false;
        return (d.border! as Border).top.width == KStroke.focus;
      });
      final selectedBorder =
          (selectedBox.decoration as BoxDecoration).border! as Border;
      expect(selectedBorder.top.color, KColors.dark.ink);
    },
  );
}
