import 'dart:math' as math;

import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Cumulative spending sparkline with a one-time path draw (`<= 900 ms`),
/// static vertical gradient fill, and an optional live endpoint opacity ping.
///
/// Accepts integer-paise [values] (never stores money as `double`) and isolates
/// painting inside a [RepaintBoundary]. Ping stops when `KEffects.ambient` is
/// off, `MediaQuery.disableAnimations` is true, or [TickerMode] is disabled.
class KSparkline extends StatefulWidget {
  const KSparkline({
    super.key,
    required this.values,
    this.height = KSize.listRowMin,
    this.color,
    this.semanticLabel,
  });

  final List<int> values;
  final double height;
  final Color? color;
  final String? semanticLabel;

  @override
  State<KSparkline> createState() => _KSparklineState();
}

class _KSparklineState extends State<KSparkline> with TickerProviderStateMixin {
  late final AnimationController _drawController;
  late final AnimationController _pingController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _drawController = AnimationController(
      vsync: this,
      duration: KMotion.showpiece,
    );
    _pingController = AnimationController(
      vsync: this,
      duration: KMotion.liveDotPing,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final media = MediaQuery.of(context);
    final reduceMotion = media.disableAnimations;
    final ambientActive =
        KEffectsScope.effectiveOf(context).ambient &&
        TickerMode.valuesOf(context).enabled;

    if (!_initialized) {
      _initialized = true;
      if (reduceMotion) {
        _drawController.value = 1;
      } else {
        _drawController.forward(from: 0);
      }
    } else if (reduceMotion && _drawController.isAnimating) {
      _drawController.value = 1;
    }

    if (ambientActive) {
      if (!_pingController.isAnimating) {
        _pingController.repeat();
      }
    } else if (_pingController.isAnimating) {
      _pingController.stop();
      _pingController.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant KSparkline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.values != widget.values) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _drawController.value = 1;
      } else {
        _drawController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _drawController.dispose();
    _pingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final showPing =
        KEffectsScope.effectiveOf(context).ambient &&
        TickerMode.valuesOf(context).enabled;

    return Semantics(
      label: widget.semanticLabel ?? 'Spending trend',
      image: true,
      child: RepaintBoundary(
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: Listenable.merge([_drawController, _pingController]),
            builder: (context, _) {
              return CustomPaint(
                painter: _SparklinePainter(
                  values: widget.values,
                  color: widget.color ?? p.ink,
                  progress: KMotion.enter.transform(_drawController.value),
                  pingValue: showPing ? _pingController.value : 0,
                  showPing: showPing,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.values,
    required this.color,
    required this.progress,
    required this.pingValue,
    required this.showPing,
  });

  final List<int> values;
  final Color color;
  final double progress;
  final double pingValue;
  final bool showPing;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) return;

    final maxVal = values.reduce(math.max);
    final minVal = values.reduce(math.min);
    final span = math.max(1, maxVal - minVal);
    const padY = KSpace.sm;
    const padRight = KSpace.sm;
    final usableWidth = math.max(1.0, size.width - padRight);
    final usableHeight = math.max(1.0, size.height - padY * 2);

    Offset pointAt(int i) {
      final x = usableWidth * (i / (values.length - 1));
      final normalized = (values[i] - minVal) / span;
      final y = padY + usableHeight * (1 - normalized);
      return Offset(x, y);
    }

    final fullPath = Path();
    final first = pointAt(0);
    fullPath.moveTo(first.dx, first.dy);
    for (var i = 1; i < values.length; i++) {
      final prev = pointAt(i - 1);
      final curr = pointAt(i);
      final midX = (prev.dx + curr.dx) / 2;
      fullPath.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fillPath = Path.from(fullPath)
      ..lineTo(usableWidth, size.height)
      ..lineTo(0, size.height)
      ..close();

    // Static vertical gradient fill revealed horizontally by draw progress.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, usableWidth * progress, size.height));
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: KPalette.categoryTileFillAlpha),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);
    canvas.restore();

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = KStroke.focus
      ..strokeCap = StrokeCap.round;

    final metrics = fullPath.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final metric = metrics.first;
      final drawnLength = metric.length * progress.clamp(0.0, 1.0);
      final partial = metric.extractPath(0, drawnLength);
      canvas.drawPath(partial, linePaint);

      final tangent = metric.getTangentForOffset(drawnLength);
      if (tangent != null) {
        final dotPos = tangent.position;
        if (showPing && progress >= 0.99) {
          final pingAlpha = (1.0 - pingValue) * 0.45;
          final pingRadius = KSpace.xs + (KSpace.sm * pingValue);
          canvas.drawCircle(
            dotPos,
            pingRadius,
            Paint()..color = color.withValues(alpha: pingAlpha),
          );
        }
        canvas.drawCircle(dotPos, KSpace.xs, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.progress != progress ||
        oldDelegate.pingValue != pingValue ||
        oldDelegate.showPing != showPing;
  }
}
