import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Koshya brand mark rendered from the bundled `assets/logo_icon.png` asset.
///
/// Decoded at display size × device pixel ratio, clipped to a rounded square,
/// and edged with a subtle hairline ring so it separates cleanly on the dark
/// canvas. When [animate] is true (and reduce-motion is off), performs a single
/// subtle fade-and-scale entrance using [KMotion.splashLogoDraw] / [KMotion.apple].
class KLogoMark extends StatefulWidget {
  const KLogoMark({
    super.key,
    this.size = 72,
    this.animate = true,
    this.semanticLabel = 'Koshya',
  });

  final double size;
  final bool animate;
  final String? semanticLabel;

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
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cachePx = (widget.size * dpr).round().clamp(32, 512);
    final radius = BorderRadius.circular(widget.size * 0.24);

    final image = DecoratedBox(
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: radius,
        border: Border.all(color: p.hairline, width: KStroke.thin),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/logo_icon.png',
          width: widget.size,
          height: widget.size,
          cacheWidth: cachePx,
          cacheHeight: cachePx,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          excludeFromSemantics: true,
        ),
      ),
    );
    final label = widget.semanticLabel;
    final mark = (label == null || label.isEmpty)
        ? ExcludeSemantics(child: image)
        : Semantics(label: label, image: true, child: image);

    if (!widget.animate) return mark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = KMotion.apple.transform(_controller.value);
        final scale = 0.96 + 0.04 * t;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: mark,
    );
  }
}
