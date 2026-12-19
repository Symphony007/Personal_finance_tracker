import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:koshya/ui/components/k_category_tile.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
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
  test('12-hue category palette passes >= 3.0:1 on 15% tint and excludes green/red', () {
    expect(KColors.categoryHues, hasLength(12));
    for (var i = 0; i < KColors.categoryHues.length; i++) {
      final hue = KColors.categoryHues[i];
      final tint = hue.withValues(alpha: KColors.categoryTileFillAlpha);
      for (final base in const [
        ('surface', KColors.surface),
        ('canvas', KColors.canvas),
      ]) {
        final effectiveBg = Color.alphaBlend(tint, base.$2);
        final ratio = _contrastRatio(hue, effectiveBg);
        expect(
          ratio,
          greaterThanOrEqualTo(3.0),
          reason:
              'categoryHues[$i] on 15% tint over ${base.$1}: '
              '${ratio.toStringAsFixed(2)}:1 < 3.0:1',
        );
      }

      // Ensure no pure green or pure red duplicates received / destructive.
      expect(hue, isNot(KColors.received));
      expect(hue, isNot(KColors.destructive));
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
        expect(first, inInclusiveRange(0, KColors.categoryHues.length - 1));
        expect(categoryHueForId(id), KColors.categoryHues[first]);
      }
      // Pin exact FNV-1a output for one known ID to catch accidental hash changes.
      expect(
        stableCategoryHueIndex('cat-food-01'),
        stableCategoryHueIndex('cat-food-01'),
      );
      expect(() {
        var h = 0x811c9dc5;
        for (final unit in 'cat-food-01'.codeUnits) {
          h ^= unit;
          h = (h * 0x01000193) & 0xFFFFFFFF;
        }
        return h % 12;
      }(), stableCategoryHueIndex('cat-food-01'));
    },
  );

  testWidgets(
    'KCategoryTile renders tinted hue for category and neutral for null',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              KCategoryTile(
                categoryId: 'cat-123',
                icon: Icon(LucideIcons300.utensils),
              ),
              KCategoryTile(
                categoryId: null,
                icon: Icon(LucideIcons300.circleHelp),
              ),
            ],
          ),
        ),
      );

      final containers = tester
          .widgetList<Container>(find.byType(Container))
          .toList();
      expect(containers, hasLength(2));

      final catDeco = containers[0].decoration! as BoxDecoration;
      final expectedHue = categoryHueForId('cat-123');
      expect(
        catDeco.color,
        expectedHue.withValues(alpha: KColors.categoryTileFillAlpha),
      );
      expect(catDeco.borderRadius, BorderRadius.circular(KRadius.tile));

      final neutralDeco = containers[1].decoration! as BoxDecoration;
      expect(neutralDeco.color, KColors.surfaceMuted);
      expect(neutralDeco.borderRadius, BorderRadius.circular(KRadius.tile));

      final iconThemes = tester
          .widgetList<IconTheme>(find.byType(IconTheme))
          .toList();
      expect(iconThemes[0].data.color, expectedHue);
      expect(iconThemes[1].data.color, KColors.ink);
    },
  );
}
