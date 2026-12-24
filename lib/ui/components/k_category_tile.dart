import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/components/k_surfaces.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared circular category icon container styled to match the floating tab
/// bar's glass surface (`glassFillTop -> glassFillBottom`, `glassBorder`, and
/// `tabBarInsetTop` highlight) without `BackdropFilter` or live blur so lists
/// and grids stay fast on low-end phones.
///
/// - Always circular (`BorderRadius.circular(size / 2)`).
/// - All icons render in primary `ink` (white); `"Needs category"` and disabled
///   states render muted (`textSecondary`).
/// - Icon box scales proportionally at `28 / 44` (`28 dp` in a `44 dp` circle).
/// - Picker selected state adds a `2 dp` `ink` ring and optional top-right
///   check badge so selection never relies on colour alone.
class KCategoryTile extends StatelessWidget {
  const KCategoryTile({
    super.key,
    this.iconName,
    this.icon,
    this.size = KSize.txTile,
    this.isMuted = false,
    this.selected = false,
    this.showCheckBadge = false,
    this.disabled = false,
  }) : assert(iconName != null || icon != null);

  final String? iconName;
  final Widget? icon;
  final double size;
  final bool isMuted;
  final bool selected;
  final bool showCheckBadge;
  final bool disabled;

  /// Returns the proportional icon box dimension for a given circle [tileSize].
  static double iconSizeFor(double tileSize) =>
      tileSize * KGlassMetrics.categoryIconBoxRatio;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final useGlassStyle = KEffectsScope.effectiveOf(context).glass;
    final radius = BorderRadius.circular(size / 2);
    final iconSize = iconSizeFor(size);
    final iconColor = (isMuted || disabled) ? p.textSecondary : p.ink;

    final innerIcon = iconName != null
        ? KIcon(
            iconName!,
            size: iconSize,
            color: iconColor,
            strokeWidth: KGlassMetrics.categoryTileVectorStrokeWidth,
          )
        : IconTheme(
            data: IconThemeData(color: iconColor, size: iconSize),
            child: icon!,
          );

    final border = selected
        ? Border.all(color: p.ink, width: KStroke.focus)
        : Border.all(
            color: useGlassStyle ? p.glassBorder : p.borderStrong,
            width: useGlassStyle ? KStroke.thin : KStroke.hairline,
          );

    final Decoration decoration = useGlassStyle
        ? BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [p.glassFillTop, p.glassFillBottom],
            ),
            borderRadius: radius,
            border: border,
          )
        : BoxDecoration(
            color: p.surfaceMuted,
            borderRadius: radius,
            border: border,
          );

    final circle = SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: decoration,
        child: useGlassStyle
            ? KInsetHighlight(
                borderRadius: radius,
                topColor: p.tabBarInsetTop,
                bottomColor: p.tabBarInsetBottom,
                child: Center(child: innerIcon),
              )
            : Center(child: innerIcon),
      ),
    );

    if (!selected || !showCheckBadge) return circle;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          circle,
          Positioned(
            top: -2,
            right: -2,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.ink,
                shape: BoxShape.circle,
                border: Border.all(color: p.canvas, width: KStroke.hairline),
              ),
              child: SizedBox(
                width: KGlassMetrics.categoryCheckBadgeSize,
                height: KGlassMetrics.categoryCheckBadgeSize,
                child: Center(
                  child: KIcon(
                    'check',
                    size: KGlassMetrics.categoryCheckIconSize,
                    color: p.onInk,
                    strokeWidth: 2.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
