import 'package:koshya/ui/components/k_paper_grain.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// App-wide ambient radial glow layer ported 1:1 from `.ambient` in
/// `src/index.css` (lines 147–150, 175–176).
///
/// Renders three elliptical radial gradients inside a [RepaintBoundary] so the
/// texture is painted once per size/theme, and animates only a compositor
/// `Transform.translate` (`0 -> -14 dp` over `14 s` ease-in-out). Pauses when
/// [paused] is true (scrolling or sheet open), `KEffects.ambientDrift` is off,
/// `KEffects.ambient` is off, `MediaQuery.disableAnimations` is true, or
/// [TickerMode] is disabled. Static glow stays visible when only drift is off
/// or paused.
class KAmbientGlow extends StatefulWidget {
  const KAmbientGlow({super.key, required this.child, this.paused = false});

  final Widget child;
  final bool paused;

  @override
  State<KAmbientGlow> createState() => _KAmbientGlowState();
}

class _KAmbientGlowState extends State<KAmbientGlow>
    with SingleTickerProviderStateMixin {
  static const double _floatAmplitude = 14.0;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KMotion.ambientDrift,
    );
  }

  void _syncTicker() {
    final effective = KEffectsScope.effectiveOf(context);
    final shouldAnimate =
        effective.ambientDrift &&
        !widget.paused &&
        TickerMode.valuesOf(context).enabled;
    if (shouldAnimate) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else if (_controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant KAmbientGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paused != widget.paused) {
      _syncTicker();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final ambientVisible = KEffectsScope.effectiveOf(context).ambient;

    final staticLayer = RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _AmbientRadialPainter(
              amb1: p.ambient1,
              amb2: p.ambient2,
              amb3: p.ambient3,
            ),
            child: const SizedBox.expand(),
          ),
          const KPaperGrain(),
        ],
      ),
    );

    return Stack(
      children: [
        if (ambientVisible)
          Positioned.fill(
            child: IgnorePointer(
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final dy =
                        -_floatAmplitude *
                        Curves.easeInOut.transform(_controller.value);
                    return Transform.translate(
                      offset: Offset(0, dy),
                      child: child,
                    );
                  },
                  child: staticLayer,
                ),
              ),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class _AmbientRadialPainter extends CustomPainter {
  const _AmbientRadialPainter({
    required this.amb1,
    required this.amb2,
    required this.amb3,
  });

  final Color amb1;
  final Color amb2;
  final Color amb3;

  void _paintEllipse(
    Canvas canvas,
    Size size, {
    required double cxFrac,
    required double cyFrac,
    required double rxFrac,
    required double ryFrac,
    required Color color,
  }) {
    final cx = size.width * cxFrac;
    final cy = size.height * cyFrac;
    final rx = size.width * rxFrac;
    final ry = size.height * ryFrac;
    if (rx <= 0 || ry <= 0) return;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(1.0, ry / rx);
    final rect = Rect.fromCircle(center: Offset.zero, radius: rx);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: const [0.0, 0.72],
      ).createShader(rect);
    canvas.drawCircle(Offset.zero, rx, paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Source CSS `src/index.css` lines 147–150:
    // radial-gradient(60% 38% at 100% 0%, var(--amb1), transparent 72%)
    // radial-gradient(55% 34% at 0% 34%, var(--amb2), transparent 72%)
    // radial-gradient(70% 40% at 90% 100%, var(--amb3), transparent 72%)
    _paintEllipse(
      canvas,
      size,
      cxFrac: 1.0,
      cyFrac: 0.0,
      rxFrac: 0.60,
      ryFrac: 0.38,
      color: amb1,
    );
    _paintEllipse(
      canvas,
      size,
      cxFrac: 0.0,
      cyFrac: 0.34,
      rxFrac: 0.55,
      ryFrac: 0.34,
      color: amb2,
    );
    _paintEllipse(
      canvas,
      size,
      cxFrac: 0.90,
      cyFrac: 1.0,
      rxFrac: 0.70,
      ryFrac: 0.40,
      color: amb3,
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientRadialPainter oldDelegate) {
    return oldDelegate.amb1 != amb1 ||
        oldDelegate.amb2 != amb2 ||
        oldDelegate.amb3 != amb3;
  }
}
