import 'dart:ui';

import 'package:koshya/ui/components/k_surfaces.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Glass surface preset matching `.glass` and `.tabbar-glass` in `src/index.css`.
enum KGlassVariant { standard, tabBar }

/// Shared frosted-glass surface with blur + saturation colour matrix, hairline
/// border, inset top/bottom highlights, and drop shadows.
///
/// Uses a single [BackdropFilter] per surface inside [ClipRRect] and
/// [RepaintBoundary]. Falls back to a solid fill (zero [BackdropFilter]) when
/// `KEffects.glass` is off or `MediaQuery.highContrast` is enabled.
class KGlass extends StatelessWidget {
  const KGlass({
    super.key,
    required this.child,
    required this.borderRadius,
    this.variant = KGlassVariant.standard,
    this.padding,
    this.solidFallbackColor,
    this.fillTop,
    this.fillBottom,
    this.borderColor,
    this.showShadow = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final KGlassVariant variant;
  final EdgeInsetsGeometry? padding;
  final Color? solidFallbackColor;
  final Color? fillTop;
  final Color? fillBottom;
  final Color? borderColor;
  final bool showShadow;

  static final Map<(double, double), ImageFilter> _filterCache =
      <(double, double), ImageFilter>{};

  static ImageFilter _cachedFilter(double sigma, double saturation) =>
      _filterCache.putIfAbsent(
        (sigma, saturation),
        () => ImageFilter.compose(
          outer: ColorFilter.matrix(cssSaturationColorMatrix(saturation)),
          inner: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final useBlur = KEffectsScope.effectiveOf(context).glass;
    final effectiveTop = fillTop ?? p.glassFillTop;
    final effectiveBottom = fillBottom ?? p.glassFillBottom;
    final effectiveBorder = borderColor ?? p.glassBorder;
    final effectiveFallback = solidFallbackColor ?? p.surfaceFloating;
    final isTabBar = variant == KGlassVariant.tabBar;
    final sigma = isTabBar
        ? KGlassMetrics.tabBarSigma
        : KGlassMetrics.standardSigma;
    final saturation = isTabBar
        ? KGlassMetrics.tabBarSaturation
        : KGlassMetrics.standardSaturation;
    final borderWidth = isTabBar ? KStroke.thin : KStroke.hairline;

    final innerContent = padding == null
        ? child
        : Padding(padding: padding!, child: child);

    final shadows = !showShadow
        ? null
        : isTabBar
        ? <BoxShadow>[
            BoxShadow(
              color: p.tabBarShadowPrimary,
              offset: const Offset(0, 18),
              blurRadius: 40,
              spreadRadius: -12,
            ),
            if (p.tabBarShadowSecondary.a > 0)
              BoxShadow(
                color: p.tabBarShadowSecondary,
                offset: const Offset(0, 2),
                blurRadius: 6,
              ),
          ]
        : <BoxShadow>[
            BoxShadow(
              color: p.glassShadow,
              offset: const Offset(0, 12),
              blurRadius: 36,
            ),
          ];

    final Widget surface = useBlur
        ? ClipRRect(
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: _cachedFilter(sigma, saturation),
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
                    width: borderWidth,
                  ),
                ),
                child: KInsetHighlight(
                  borderRadius: borderRadius,
                  topColor: isTabBar ? p.tabBarInsetTop : p.glassInsetTop,
                  bottomColor: isTabBar ? p.tabBarInsetBottom : null,
                  innerGlowColor: isTabBar ? p.tabBarInsetGlow : null,
                  child: innerContent,
                ),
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
          boxShadow: shadows,
        ),
        child: surface,
      ),
    );
  }
}
