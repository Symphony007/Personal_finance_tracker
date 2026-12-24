import 'dart:async';

import 'package:koshya/ui/components/k_paper_grain.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Paints the app-wide ambient radial ellipses using exact source geometry.
void paintAmbientEllipses(Canvas canvas, Size size, KPalette p) {
  void paintEllipse({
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

  paintEllipse(
    cxFrac: 1.0,
    cyFrac: 0.0,
    rxFrac: 0.60,
    ryFrac: 0.38,
    color: p.ambient1,
  );
  paintEllipse(
    cxFrac: 0.0,
    cyFrac: 0.34,
    rxFrac: 0.55,
    ryFrac: 0.34,
    color: p.ambient2,
  );
  paintEllipse(
    cxFrac: 0.90,
    cyFrac: 1.0,
    rxFrac: 0.70,
    ryFrac: 0.40,
    color: p.ambient3,
  );
}

/// Exposes the current vertical ambient drift offset (`dy`) so pinned
/// Activity date headers can match the glow behind scrolled rows without
/// using a live `BackdropFilter`.
class KAmbientGlowScope extends InheritedNotifier<ValueNotifier<double>> {
  const KAmbientGlowScope({
    super.key,
    required ValueNotifier<double> offsetListenable,
    required super.child,
  }) : super(notifier: offsetListenable);

  static double dyOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<KAmbientGlowScope>();
    return scope?.notifier?.value ?? 0.0;
  }
}

/// App-wide ambient radial glow layer ported 1:1 from `.ambient` in
/// `src/index.css` (lines 147–150, 175–176).
///
/// Renders three elliptical radial gradients inside a [RepaintBoundary] so the
/// texture is painted once per size/theme, and animates only a compositor
/// `Transform.translate` (`0 -> -14 dp` over `14 s` ease-in-out). Uses a
/// low-frequency pixel-step timer ([KMotion.ambientDriftStep], `4 Hz`) instead
/// of a 120 Hz [Ticker] because the cloud drifts ~3.5 physical px/s on
/// high-DPI phones — keeping motion visually identical while slashing idle
/// CPU/GPU and `BackdropFilter` re-blurs. Pauses completely when [paused] is
/// true (scrolling or sheet open), `KEffects.ambientDrift` is off,
/// `KEffects.ambient` is off, `MediaQuery.disableAnimations` is true, or
/// [TickerMode] is disabled.
class KAmbientGlow extends StatefulWidget {
  const KAmbientGlow({super.key, required this.child, this.paused = false});

  final Widget child;
  final bool paused;

  @override
  State<KAmbientGlow> createState() => _KAmbientGlowState();
}

class _KAmbientGlowState extends State<KAmbientGlow> {
  static const double _floatAmplitude = 14.0;
  static final int _halfCycleMs = KMotion.ambientDrift.inMilliseconds;

  final ValueNotifier<double> _quantizedDy = ValueNotifier<double>(0.0);
  Timer? _driftTimer;
  int _elapsedMs = 0;
  int _lastPhysicalPx = 0;
  bool _running = false;

  void _stepDrift() {
    if (!mounted) return;
    final fullCycleMs = _halfCycleMs * 2;
    _elapsedMs =
        (_elapsedMs + KMotion.ambientDriftStep.inMilliseconds) % fullCycleMs;
    final halfT = _elapsedMs <= _halfCycleMs
        ? _elapsedMs / _halfCycleMs
        : (fullCycleMs - _elapsedMs) / _halfCycleMs;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final dy = -_floatAmplitude * Curves.easeInOut.transform(halfT);
    final physicalPx = (dy * dpr).round();
    if (physicalPx != _lastPhysicalPx) {
      _lastPhysicalPx = physicalPx;
      _quantizedDy.value = physicalPx / dpr;
    }
  }

  void _syncTicker() {
    final effective = KEffectsScope.effectiveOf(context);
    final shouldAnimate =
        effective.ambientDrift &&
        !widget.paused &&
        TickerMode.valuesOf(context).enabled;
    if (shouldAnimate) {
      if (!_running) {
        _running = true;
        _driftTimer?.cancel();
        _driftTimer = Timer.periodic(
          KMotion.ambientDriftStep,
          (_) => _stepDrift(),
        );
      }
    } else if (_running) {
      _running = false;
      _driftTimer?.cancel();
      _driftTimer = null;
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
    _running = false;
    _driftTimer?.cancel();
    _driftTimer = null;
    _quantizedDy.dispose();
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
                child: ValueListenableBuilder<double>(
                  valueListenable: _quantizedDy,
                  builder: (context, dy, child) {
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
        KAmbientGlowScope(offsetListenable: _quantizedDy, child: widget.child),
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

  @override
  void paint(Canvas canvas, Size size) {
    paintAmbientEllipses(
      canvas,
      size,
      KColors.dark.copyWith(ambient1: amb1, ambient2: amb2, ambient3: amb3),
    );
  }

  @override
  bool shouldRepaint(covariant _AmbientRadialPainter oldDelegate) {
    return oldDelegate.amb1 != amb1 ||
        oldDelegate.amb2 != amb2 ||
        oldDelegate.amb3 != amb3;
  }
}
