import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Stacked silver layers forming a K mark, ported from `LogoMark` in
/// `figma_src/ui.tsx` lines 356–372.
///
/// Draw animation is shortened from TSX `1.1 s + 0.25 s` to [KMotion.splashLogoDraw]
/// (`900 ms`, showpiece tier ceiling) with the dot pop finishing at `900 ms`.
class KLogoMark extends StatefulWidget {
  const KLogoMark({super.key, this.size = 72, this.animate = true});

  final double size;
  final bool animate;

  @override
  State<KLogoMark> createState() => _KLogoMarkState();
}

class _KLogoMarkState extends State<KLogoMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KMotion.splashLogoDraw,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.animate || reduceMotion) {
      _controller.value = 1.0;
      _started = true;
    } else if (!_started) {
      _started = true;
      _controller.forward(from: 0.0);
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
    return Semantics(
      label: 'Koshya',
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final drawT = KMotion.apple.transform(
              (_controller.value / 0.80).clamp(0.0, 1.0),
            );
            final dotT = ((_controller.value - 0.66) / 0.34).clamp(0.0, 1.0);
            return CustomPaint(
              painter: _LogoMarkPainter(
                ink: p.ink,
                onInk: p.onInk,
                silver: p.silver,
                highlight: KColors.light.surface,
                drawProgress: drawT,
                dotProgress: dotT,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  const _LogoMarkPainter({
    required this.ink,
    required this.onInk,
    required this.silver,
    required this.highlight,
    required this.drawProgress,
    required this.dotProgress,
  });

  final Color ink;
  final Color onInk;
  final Color silver;
  final Color highlight;
  final double drawProgress;
  final double dotProgress;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 80.0, size.height / 80.0);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 14, 64, 62),
        const Radius.circular(20),
      ),
      Paint()..color = silver.withValues(alpha: 0.45),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(4, 9, 72, 62),
        const Radius.circular(21),
      ),
      Paint()..color = silver.withValues(alpha: 0.80),
    );

    final topRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 3, 80, 68),
      const Radius.circular(23),
    );
    canvas.drawRRect(
      topRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ink.withValues(alpha: 0.92), ink],
        ).createShader(const Rect.fromLTWH(0, 3, 80, 68)),
    );
    canvas.drawRRect(
      topRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            highlight.withValues(alpha: 0.28),
            highlight.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.5],
        ).createShader(const Rect.fromLTWH(0, 3, 80, 68)),
    );

    // K strokes: M26 20v40 M26 42 52 20 M34 41l19 19 translated (0, -3).
    final strokePath = Path()
      ..moveTo(26, 17)
      ..lineTo(26, 57)
      ..moveTo(26, 39)
      ..lineTo(52, 17)
      ..moveTo(34, 38)
      ..lineTo(53, 57);

    final strokePaint = Paint()
      ..color = onInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (drawProgress >= 0.999) {
      canvas.drawPath(strokePath, strokePaint);
    } else if (drawProgress > 0) {
      final metrics = strokePath.computeMetrics().toList();
      final totalLen = metrics.fold<double>(0.0, (s, m) => s + m.length);
      var remaining = totalLen * drawProgress;
      for (final m in metrics) {
        if (remaining <= 0) break;
        final seg = remaining >= m.length ? m.length : remaining;
        canvas.drawPath(m.extractPath(0, seg), strokePaint);
        remaining -= seg;
      }
    }

    if (dotProgress > 0) {
      final scale = 0.7 + 0.3 * KMotion.pop.transform(dotProgress);
      final opacity = dotProgress.clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(56, 23);
      canvas.scale(scale);
      canvas.drawCircle(
        Offset.zero,
        3.2,
        Paint()..color = onInk.withValues(alpha: opacity),
      );
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoMarkPainter oldDelegate) {
    return oldDelegate.ink != ink ||
        oldDelegate.onInk != onInk ||
        oldDelegate.silver != silver ||
        oldDelegate.drawProgress != drawProgress ||
        oldDelegate.dotProgress != dotProgress;
  }
}
