import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Static tiled paper-grain overlay ported from `.ambient::after` in
/// `figma_src/index.css` (`160x160` fractal-like noise tile, alpha `0.07`,
/// `multiply @ 0.5` light, `screen @ 0.35` dark).
///
/// Generated once per app lifetime into a cached [ui.Image] (zero per-frame
/// noise math) and painted with [ImageRepeat.repeat] inside a
/// [RepaintBoundary].
class KPaperGrain extends StatefulWidget {
  const KPaperGrain({super.key});

  @override
  State<KPaperGrain> createState() => _KPaperGrainState();
}

class _KPaperGrainState extends State<KPaperGrain> {
  static ui.Image? _cachedTile;
  static Future<ui.Image>? _loadingTile;

  ui.Image? _tile;

  @override
  void initState() {
    super.initState();
    _tile = _cachedTile;
    if (_tile == null) {
      unawaited(_ensureTile());
    }
  }

  Future<void> _ensureTile() async {
    _loadingTile ??= _generateNoiseTile(
      KGlassMetrics.paperGrainTileSize.toInt(),
    );
    final image = await _loadingTile!;
    _cachedTile = image;
    if (mounted) {
      setState(() => _tile = image);
    }
  }

  static Future<ui.Image> _generateNoiseTile(int size) {
    final completer = Completer<ui.Image>();
    final pixels = Uint8List(size * size * 4);
    final rng = math.Random(20261223);
    // Approximate feTurbulence baseFrequency=.9 numOctaves=2 alpha=.07.
    // decodeImageFromPixels expects premultiplied RGBA; leaving RGB unscaled
    // blows out BlendMode.screen to bright static.
    const alpha = 18; // ~0.07 * 255
    for (var i = 0; i < size * size; i++) {
      final n1 = rng.nextDouble();
      final n2 = rng.nextDouble();
      final v = ((n1 * 0.65 + n2 * 0.35) * 255).round().clamp(0, 255);
      final pv = (v * alpha) ~/ 255;
      final idx = i * 4;
      pixels[idx] = pv;
      pixels[idx + 1] = pv;
      pixels[idx + 2] = pv;
      pixels[idx + 3] = alpha;
    }
    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    final tile = _tile;
    if (tile == null) return const SizedBox.shrink();
    final isDark = context.kColors.isDark;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _PaperGrainPainter(
            image: tile,
            blendMode: isDark ? BlendMode.screen : BlendMode.multiply,
            opacity: isDark
                ? KGlassMetrics.paperGrainOpacityDark
                : KGlassMetrics.paperGrainOpacityLight,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _PaperGrainPainter extends CustomPainter {
  const _PaperGrainPainter({
    required this.image,
    required this.blendMode,
    required this.opacity,
  });

  final ui.Image image;
  final BlendMode blendMode;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..blendMode = blendMode
      ..color = KColors.light.surface.withValues(alpha: opacity)
      ..shader = ui.ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.identity().storage,
      );
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _PaperGrainPainter oldDelegate) {
    return oldDelegate.image != image ||
        oldDelegate.blendMode != blendMode ||
        oldDelegate.opacity != opacity;
  }
}
