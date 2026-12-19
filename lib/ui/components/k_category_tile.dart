import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Computes a deterministic 32-bit FNV-1a hash of [value] and returns a stable
/// palette index in `[0, paletteLength)`.
///
/// Used instead of [String.hashCode] so the same `category.id` always maps to
/// the same hue across restarts, Dart versions, and platforms.
int stableCategoryHueIndex(String value, {int? paletteLength}) {
  final mod = paletteLength ?? KColors.dark.categoryHues.length;
  var hash = 0x811c9dc5;
  for (var i = 0; i < value.length; i++) {
    hash ^= value.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash % mod;
}

/// Returns the deterministic category hue for [categoryId] in [palette].
Color categoryHueForId(String categoryId, {KPalette? palette}) {
  final p = palette ?? KColors.light;
  return p.categoryHues[stableCategoryHueIndex(
    categoryId,
    paletteLength: p.categoryHues.length,
  )];
}

/// Rounded-square category icon tile with a concentric radius (`S8`).
///
/// When [categoryId] is non-null (and not [disabled]), renders a 15% tinted
/// background of the category's hashed hue from the active [KPalette] with the
/// icon in the full hue. When [categoryId] is null (`"Needs category"`,
/// transfers, or plain rows), renders a neutral `surfaceMuted` tile with an
/// `ink` icon.
class KCategoryTile extends StatelessWidget {
  const KCategoryTile({
    super.key,
    required this.icon,
    this.categoryId,
    this.size = KSize.iconCircle,
    this.disabled = false,
  });

  final Widget icon;
  final String? categoryId;
  final double size;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final Color background;
    final Color iconColor;
    if (disabled) {
      background = p.silver;
      iconColor = p.textSecondary;
    } else if (categoryId != null && categoryId!.isNotEmpty) {
      final hue = categoryHueForId(categoryId!, palette: p);
      background = hue.withValues(alpha: KPalette.categoryTileFillAlpha);
      iconColor = hue;
    } else {
      background = p.surfaceMuted;
      iconColor = p.ink;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(KRadius.tile),
      ),
      alignment: Alignment.center,
      child: IconTheme(
        data: IconThemeData(color: iconColor, size: KSpace.xl),
        child: icon,
      ),
    );
  }
}
