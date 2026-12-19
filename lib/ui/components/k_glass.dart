import 'dart:ui';

import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared frosted-glass surface for approved floating chrome only.
///
/// Renders a single [BackdropFilter] (`sigma = KSize.glassBlur` = 20) inside
/// [ClipRRect] and [RepaintBoundary], topped with the vertical white gradient
/// (`KColors.glassFillTop` 95% -> `KColors.glassFillBottom` 92.5%, raised from
/// the reference's 78% -> 50% so worst-case contrast stays >= 4.5:1 over black,
/// mid-grey `#808080`, and white), hairline highlight border, and one soft
/// shadow.
///
/// Automatically falls back to a solid fill (with zero [BackdropFilter]) when
/// `KEffects.glass` is off or `MediaQuery.highContrast` is enabled.
class KGlass extends StatelessWidget {
  const KGlass({
    super.key,
    required this.child,
    required this.borderRadius,
    this.padding,
    this.solidFallbackColor = KColors.surfaceFloating,
    this.fillTop = KColors.glassFillTop,
    this.fillBottom = KColors.glassFillBottom,
    this.borderColor = KColors.glassBorder,
    this.showShadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color solidFallbackColor;
  final Color fillTop;
  final Color fillBottom;
  final Color borderColor;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final useBlur = KEffectsScope.effectiveOf(context).glass;

    final innerContent = padding == null
        ? child
        : Padding(padding: padding!, child: child);

    final Widget surface = useBlur
        ? ClipRRect(
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: KSize.glassBlur,
                sigmaY: KSize.glassBlur,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [fillTop, fillBottom],
                  ),
                  borderRadius: borderRadius,
                  border: Border.all(
                    color: borderColor,
                    width: KStroke.hairline,
                  ),
                ),
                child: innerContent,
              ),
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: solidFallbackColor,
              borderRadius: borderRadius,
              border: Border.all(
                color: KColors.hairline,
                width: KStroke.hairline,
              ),
            ),
            child: innerContent,
          );

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: showShadow
              ? const [
                  BoxShadow(
                    color: KColors.glassShadow,
                    offset: Offset(0, KSpace.sm),
                    blurRadius: KSpace.xxl,
                  ),
                ]
              : null,
        ),
        child: surface,
      ),
    );
  }
}
