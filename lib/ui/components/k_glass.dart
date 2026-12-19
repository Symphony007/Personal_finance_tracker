import 'dart:ui';

import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shared frosted-glass surface for approved floating chrome and sheets.
///
/// Renders a single [BackdropFilter] inside [ClipRRect] and [RepaintBoundary],
/// reading theme-aware defaults from `context.kColors`. Falls back to a solid
/// fill (zero [BackdropFilter]) when `KEffects.glass` is off or
/// `MediaQuery.highContrast` is enabled.
class KGlass extends StatelessWidget {
  const KGlass({
    super.key,
    required this.child,
    required this.borderRadius,
    this.padding,
    this.solidFallbackColor,
    this.fillTop,
    this.fillBottom,
    this.borderColor,
    this.showShadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color? solidFallbackColor;
  final Color? fillTop;
  final Color? fillBottom;
  final Color? borderColor;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final useBlur = KEffectsScope.effectiveOf(context).glass;
    final effectiveTop = fillTop ?? p.glassFillTop;
    final effectiveBottom = fillBottom ?? p.glassFillBottom;
    final effectiveBorder = borderColor ?? p.glassBorder;
    final effectiveFallback = solidFallbackColor ?? p.surfaceFloating;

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
                    colors: [effectiveTop, effectiveBottom],
                  ),
                  borderRadius: borderRadius,
                  border: Border.all(
                    color: effectiveBorder,
                    width: KStroke.hairline,
                  ),
                ),
                child: innerContent,
              ),
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: effectiveFallback,
              borderRadius: borderRadius,
              border: Border.all(color: p.hairline, width: KStroke.hairline),
            ),
            child: innerContent,
          );

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: showShadow
              ? [
                  BoxShadow(
                    color: p.glassShadow,
                    offset: const Offset(0, KSpace.sm),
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
