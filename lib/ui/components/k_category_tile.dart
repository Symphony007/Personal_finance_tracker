import 'package:koshya/domain/category_presets.dart';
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
  final p = palette ?? KColors.dark;
  return p.categoryHues[stableCategoryHueIndex(
    categoryId,
    paletteLength: p.categoryHues.length,
  )];
}

/// Returns the visual hue for a category by [categoryName] first (exact TSX
/// `CAT_HUE` map), falling back deterministically to FNV-1a hash of
/// [categoryId] for custom names.
Color categoryHueForNameOrId({
  String? categoryName,
  String? categoryId,
  KPalette? palette,
}) {
  final p = palette ?? KColors.dark;
  if (categoryName != null) {
    final trimmed = categoryName.trim();
    final mapped = p.namedCategoryHues[trimmed];
    if (mapped != null) return mapped;
    final preset = matchCategoryPresetByName(trimmed);
    if (preset != null) {
      final presetColor = p.namedCategoryHues[preset.name];
      if (presetColor != null) return presetColor;
    }
  }
  return categoryHueForId(categoryId ?? categoryName ?? '', palette: p);
}

/// Rounded-square category icon tile with a concentric radius (`S8`).
///
/// When [categoryId] or [categoryName] is non-null (and not [disabled]),
/// renders a 15% tinted background of the category's hue from the active
/// [KPalette] with the icon in the full hue. When both are null
/// (`"Needs category"`, transfers, or plain rows), renders a neutral
/// `surfaceMuted` / `#7A7F87` tinted tile matching TSX `TxRow`.
class KCategoryTile extends StatelessWidget {
  const KCategoryTile({
    super.key,
    required this.icon,
    this.categoryId,
    this.categoryName,
    this.size = KSize.iconCircle,
    this.disabled = false,
  });

  final Widget icon;
  final String? categoryId;
  final String? categoryName;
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
    } else if ((categoryId != null && categoryId!.isNotEmpty) ||
        (categoryName != null && categoryName!.isNotEmpty)) {
      final hue = categoryHueForNameOrId(
        categoryName: categoryName,
        categoryId: categoryId,
        palette: p,
      );
      background = hue.withValues(alpha: KPalette.categoryTileFillAlpha);
      iconColor = hue;
    } else {
      final fallback = p.namedCategoryHues['Other'] ?? p.textSecondary;
      background = fallback.withValues(alpha: KPalette.categoryTileFillAlpha);
      iconColor = fallback;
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
