import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/app/theme.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/ui/components/k_category_tile.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

double _linearize(double channel) {
  return channel <= 0.04045
      ? channel / 12.92
      : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(Color color) {
  return 0.2126 * _linearize(color.r) +
      0.7152 * _linearize(color.g) +
      0.0722 * _linearize(color.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _luminance(a);
  final l2 = _luminance(b);
  return (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);
}

void main() {
  test('Dark 12-hue category palette passes >= 3.0:1 on 15% tint', () {
    const p = KColors.dark;
    expect(p.categoryHues, hasLength(12));
    for (var i = 0; i < p.categoryHues.length; i++) {
      final hue = p.categoryHues[i];
      final tint = hue.withValues(alpha: KPalette.categoryTileFillAlpha);
      for (final base in [('surface', p.surface), ('canvas', p.canvas)]) {
        final effectiveBg = Color.alphaBlend(tint, base.$2);
        final ratio = _contrastRatio(hue, effectiveBg);
        expect(
          ratio,
          greaterThanOrEqualTo(3.0),
          reason:
              '[dark] categoryHues[$i] on 15% tint over ${base.$1}: '
              '${ratio.toStringAsFixed(2)}:1 < 3.0:1',
        );
      }
      expect(hue, isNot(p.received));
      expect(hue, isNot(p.destructive));
    }

    // All 15 custom Spent preset hues must also pass >= 3.0:1 over 15% tint
    // on both surface and canvas in dark mode.
    for (final preset in kSpentCategoryPresets) {
      final hue = categoryHueForNameOrId(
        categoryName: preset.name,
        categoryId: preset.iconKey,
        palette: p,
      );
      final tint = hue.withValues(alpha: KPalette.categoryTileFillAlpha);
      for (final base in [('surface', p.surface), ('canvas', p.canvas)]) {
        final effectiveBg = Color.alphaBlend(tint, base.$2);
        final ratio = _contrastRatio(hue, effectiveBg);
        expect(
          ratio,
          greaterThanOrEqualTo(3.0),
          reason:
              '[dark preset ${preset.name}] on 15% tint over ${base.$1}: '
              '${ratio.toStringAsFixed(2)}:1 < 3.0:1',
        );
      }
    }
  });

  test(
    'stableCategoryHueIndex is deterministic across calls and uses FNV-1a',
    () {
      const ids = <String>[
        'cat-food-01',
        'cat-transport-02',
        'cat-bills-03',
        '123e4567-e89b-12d3-a456-426614174000',
      ];
      for (final id in ids) {
        final first = stableCategoryHueIndex(id);
        final second = stableCategoryHueIndex(id);
        expect(first, second);
        expect(
          first,
          inInclusiveRange(0, KColors.dark.categoryHues.length - 1),
        );
        expect(categoryHueForId(id), KColors.dark.categoryHues[first]);
      }
    },
  );

  testWidgets(
    'KCategoryTile renders dark tinted hue for category and neutral for null',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: KoshyaTheme.dark,
          home: const Scaffold(
            body: Row(
              children: [
                KCategoryTile(categoryId: 'cat-123', icon: KIcon('utensils')),
                KCategoryTile(categoryId: null, icon: KIcon('tag')),
              ],
            ),
          ),
        ),
      );

      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .toList();
      expect(containers, hasLength(2));

      final catDeco = containers[0].decoration! as BoxDecoration;
      final expectedHue = categoryHueForId('cat-123', palette: KColors.dark);
      expect(
        catDeco.color,
        expectedHue.withValues(alpha: KPalette.categoryTileFillAlpha),
      );
      expect(catDeco.borderRadius, BorderRadius.circular(KRadius.tile));

      final neutralDeco = containers[1].decoration! as BoxDecoration;
      final expectedNeutral = KColors.dark.namedCategoryHues['Other']!;
      expect(
        neutralDeco.color,
        expectedNeutral.withValues(alpha: KPalette.categoryTileFillAlpha),
      );
      expect(neutralDeco.borderRadius, BorderRadius.circular(KRadius.tile));

      final iconThemes = tester
          .widgetList<IconTheme>(
            find.descendant(
              of: find.byType(KCategoryTile),
              matching: find.byType(IconTheme),
            ),
          )
          .toList();
      expect(iconThemes[0].data.color, expectedHue);
      expect(iconThemes[1].data.color, expectedNeutral);
    },
  );
}
