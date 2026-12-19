import 'dart:math' as math;

import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Slow transform-only ambient radial glow blobs behind non-scrolling surfaces.
///
/// Renders three pre-baked static radial gradient circles inside a
/// [RepaintBoundary] and drifts only their `Transform.translate` offset. Stops
/// immediately when `KEffects.ambient` is off, `MediaQuery.disableAnimations`
/// is true, or [TickerMode] is disabled (e.g. inactive tab or background).
class KAmbientGlow extends StatefulWidget {
  const KAmbientGlow({super.key, required this.child});

  final Widget child;

  @override
  State<KAmbientGlow> createState() => _KAmbientGlowState();
}

class _KAmbientGlowState extends State<KAmbientGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KMotion.ambientDrift,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shouldAnimate =
        KEffectsScope.effectiveOf(context).ambient && TickerMode.of(context);
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ambientActive = KEffectsScope.effectiveOf(context).ambient;

    return Stack(
      children: [
        if (ambientActive)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final angle = _controller.value * math.pi;
                      final dx1 = math.sin(angle) * KSpace.lg;
                      final dy1 = math.cos(angle) * KSpace.md;
                      final dx2 = -math.sin(angle) * KSpace.md;
                      final dy2 = math.sin(angle) * KSpace.lg;
                      final dx3 = math.cos(angle) * KSpace.md;
                      final dy3 = -math.cos(angle) * KSpace.sm;

                      return Stack(
                        children: [
                          Positioned(
                            top: -KSpace.xxl * 2,
                            left: -KSpace.xxl,
                            child: Transform.translate(
                              offset: Offset(dx1, dy1),
                              child: const _GlowBlob(
                                color: KColors.ambient1,
                                size: KSize.scrollBottomPad + KSpace.xxl * 2,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -KSpace.xxl * 2,
                            right: -KSpace.xxl,
                            child: Transform.translate(
                              offset: Offset(dx2, dy2),
                              child: const _GlowBlob(
                                color: KColors.ambient2,
                                size: KSize.scrollBottomPad + KSpace.xxl * 2,
                              ),
                            ),
                          ),
                          Positioned(
                            top: KSpace.lg,
                            right: KSpace.xl,
                            child: Transform.translate(
                              offset: Offset(dx3, dy3),
                              child: const _GlowBlob(
                                color: KColors.ambient3,
                                size: KSize.scrollBottomPad + KSpace.xxl,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
