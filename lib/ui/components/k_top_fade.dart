import 'dart:ui';

import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Static top edge mask ported from `.topfade` in `figma_src/index.css`
/// (`h-[58px]`, `backdrop-filter: blur(18px) saturate(1.6)`, alpha mask
/// solid to `40%` then transparent, filled with `canvas -> transparent`).
///
/// Never animated. Falls back to the plain gradient without blur when
/// `KEffects.glass` is off or `MediaQuery.highContrast` is enabled.
class KTopFade extends StatelessWidget {
  const KTopFade({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final useBlur = KEffectsScope.effectiveOf(context).glass;

    final gradientStrip = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.canvas, p.canvas.withValues(alpha: 0)],
        ),
      ),
    );

    if (!useBlur) {
      return IgnorePointer(
        child: SizedBox(
          height: KGlassMetrics.topFadeHeight,
          width: double.infinity,
          child: gradientStrip,
        ),
      );
    }

    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox(
          height: KGlassMetrics.topFadeHeight,
          width: double.infinity,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [p.surface, p.surface, p.surface.withValues(alpha: 0)],
              stops: const [0.0, 0.40, 1.0],
            ).createShader(bounds),
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.compose(
                  outer: ColorFilter.matrix(
                    cssSaturationColorMatrix(KGlassMetrics.topFadeSaturation),
                  ),
                  inner: ImageFilter.blur(
                    sigmaX: KGlassMetrics.topFadeSigma,
                    sigmaY: KGlassMetrics.topFadeSigma,
                  ),
                ),
                child: gradientStrip,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
