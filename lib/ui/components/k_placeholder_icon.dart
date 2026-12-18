import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Geometric placeholder slot until the Lucide icon package is approved.
enum KPlaceholderIconKind { tag, sparkle, plus, swap }

/// Token-sized placeholder icon slot rendered with Lucide-like stroke geometry.
class KPlaceholderIcon extends StatelessWidget {
  const KPlaceholderIcon({
    super.key,
    this.kind = KPlaceholderIconKind.tag,
    this.color,
    this.size = KSpace.xl,
  });

  final KPlaceholderIconKind kind;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? IconTheme.of(context).color ?? KColors.ink;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _PlaceholderIconPainter(kind: kind, color: effectiveColor),
        ),
      ),
    );
  }
}

class _PlaceholderIconPainter extends CustomPainter {
  const _PlaceholderIconPainter({required this.kind, required this.color});

  final KPlaceholderIconKind kind;
  final Color color;

  static const double _strokeWidth = 1.75;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.34;

    switch (kind) {
      case KPlaceholderIconKind.tag:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 2, height: r * 2),
            const Radius.circular(KSpace.xs),
          ),
          paint,
        );
      case KPlaceholderIconKind.sparkle:
        final path = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r * 0.32, c.dy - r * 0.32)
          ..lineTo(c.dx + r, c.dy)
          ..lineTo(c.dx + r * 0.32, c.dy + r * 0.32)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r * 0.32, c.dy + r * 0.32)
          ..lineTo(c.dx - r, c.dy)
          ..lineTo(c.dx - r * 0.32, c.dy - r * 0.32)
          ..close();
        canvas.drawPath(path, paint);
      case KPlaceholderIconKind.plus:
        canvas.drawLine(Offset(c.dx - r, c.dy), Offset(c.dx + r, c.dy), paint);
        canvas.drawLine(Offset(c.dx, c.dy - r), Offset(c.dx, c.dy + r), paint);
      case KPlaceholderIconKind.swap:
        canvas.drawLine(
          Offset(c.dx - r, c.dy - r * 0.4),
          Offset(c.dx + r, c.dy - r * 0.4),
          paint,
        );
        canvas.drawLine(
          Offset(c.dx - r, c.dy + r * 0.4),
          Offset(c.dx + r, c.dy + r * 0.4),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_PlaceholderIconPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.color != color;
  }
}
