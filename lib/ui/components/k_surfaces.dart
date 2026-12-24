import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Visual variant for [KGlassControlSurface] (zero live blur; styled from the
/// floating tab bar's glass and active-pill tokens).
enum KGlassControlVariant { standard, selected, subtle, disabled }

/// Single shared non-blurred glass surface used by all controls, inputs, chips,
/// secondary buttons, icon buttons, picker/sheet rows, settings groups, and
/// circular category icon tiles.
///
/// Mirrors `KFloatingTabBar`'s visual language (`glassFillTop -> glassFillBottom`,
/// `glassBorder` `0.5 dp`, `tabBarInsetTop`/`tabBarInsetBottom`), and its
/// active-pill look (`navBead` + ring + highlight) for [KGlassControlVariant.selected],
/// with zero `BackdropFilter` so scrolling and lists stay fast. Automatically
/// falls back to opaque high-contrast tokens when `KEffects.glass` is off or
/// `MediaQuery.highContrast` is enabled.
class KGlassControlSurface extends StatelessWidget {
  const KGlassControlSurface({
    super.key,
    required this.borderRadius,
    this.variant = KGlassControlVariant.standard,
    this.pressed = false,
    this.focused = false,
    this.error = false,
    this.strongRing = false,
    this.ringWidth,
    this.showShadow = false,
    this.padding,
    this.child,
  });

  final BorderRadius borderRadius;
  final KGlassControlVariant variant;
  final bool pressed;
  final bool focused;
  final bool error;

  /// Upgrades selected borders to `p.ink` so selection never relies on fill
  /// tint alone. Defaults to `1 dp` ([KStroke.hairline]) for refined active
  /// pills; pass [ringWidth]: [KStroke.focus] where a heavier `2 dp` ring is
  /// required (e.g. selected category icon circles).
  final bool strongRing;
  final double? ringWidth;
  final bool showShadow;
  final EdgeInsetsGeometry? padding;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final useGlassStyle = KEffectsScope.effectiveOf(context).glass;
    final isSelected = variant == KGlassControlVariant.selected;
    final isDisabled = variant == KGlassControlVariant.disabled;
    final isSubtle = variant == KGlassControlVariant.subtle;

    final Border border;
    if (error && !isDisabled) {
      border = Border.all(color: p.destructive, width: KStroke.focus);
    } else if (focused && !isDisabled) {
      border = Border.all(color: p.ink, width: KStroke.focus);
    } else if (isSelected && !isDisabled) {
      border = Border.all(
        color: strongRing ? p.ink : p.borderStrong,
        width: ringWidth ?? KStroke.hairline,
      );
    } else if (isSubtle && !pressed) {
      border = Border.all(color: KColors.transparent, width: KStroke.thin);
    } else if (useGlassStyle) {
      border = Border.all(
        color: isDisabled
            ? p.glassBorder.withValues(alpha: 0.60)
            : (pressed ? p.borderStrong : p.glassBorder),
        width: KStroke.thin,
      );
    } else {
      border = Border.all(
        color: isDisabled
            ? p.borderStrong.withValues(alpha: 0.5)
            : p.borderStrong,
        width: KStroke.hairline,
      );
    }

    final Decoration decoration;
    if (!useGlassStyle) {
      final solidBg = isDisabled
          ? p.surface
          : isSelected
          ? p.surfaceMuted
          : isSubtle
          ? (pressed ? p.surfaceMuted : KColors.transparent)
          : (pressed ? p.silver : p.surfaceMuted);
      decoration = BoxDecoration(
        color: solidBg,
        borderRadius: borderRadius,
        border: border,
      );
    } else if (isSelected && !isDisabled) {
      final beadBg = pressed
          ? (Color.lerp(p.navBead, p.ink, 0.14) ?? p.navBead)
          : p.navBead;
      decoration = BoxDecoration(
        color: beadBg,
        borderRadius: borderRadius,
        border: border,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: p.thumbShadow,
                  offset: const Offset(0, 2),
                  blurRadius: 8,
                ),
              ]
            : null,
      );
    } else if (isSubtle && !pressed) {
      decoration = BoxDecoration(
        color: KColors.transparent,
        borderRadius: borderRadius,
        border: border,
      );
    } else {
      final baseTop = isDisabled
          ? p.glassFillTop.withValues(alpha: 0.50)
          : pressed
          ? (Color.lerp(p.glassFillTop, p.ink, 0.14) ?? p.glassFillTop)
          : p.glassFillTop;
      final baseBottom = isDisabled
          ? p.glassFillBottom.withValues(alpha: 0.40)
          : pressed
          ? (Color.lerp(p.glassFillBottom, p.ink, 0.10) ?? p.glassFillBottom)
          : p.glassFillBottom;
      decoration = BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [baseTop, baseBottom],
        ),
        borderRadius: borderRadius,
        border: border,
        boxShadow: showShadow && !isDisabled
            ? [
                BoxShadow(
                  color: p.tabBarShadowSecondary,
                  offset: const Offset(0, 2),
                  blurRadius: 6,
                ),
              ]
            : null,
      );
    }

    final body = padding == null
        ? (child ?? const SizedBox.shrink())
        : Padding(padding: padding!, child: child);

    final showInset =
        useGlassStyle && !isDisabled && (!isSubtle || pressed || isSelected);

    return DecoratedBox(
      decoration: decoration,
      child: showInset
          ? KInsetHighlight(
              borderRadius: borderRadius,
              topColor: p.tabBarInsetTop,
              bottomColor: p.tabBarInsetBottom,
              child: body,
            )
          : body,
    );
  }
}

/// Paints CSS-style `inset` top/bottom edge highlights, optional `0.5px` ring,
/// and optional soft inner glow without affecting layout.
class KInsetHighlight extends StatelessWidget {
  const KInsetHighlight({
    super.key,
    required this.borderRadius,
    required this.child,
    this.topColor,
    this.bottomColor,
    this.ringColor,
    this.ringWidth = KStroke.thin,
    this.innerGlowColor,
  });

  final BorderRadius borderRadius;
  final Widget child;
  final Color? topColor;
  final Color? bottomColor;
  final Color? ringColor;
  final double ringWidth;
  final Color? innerGlowColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _InsetHighlightPainter(
        borderRadius: borderRadius,
        topColor: topColor,
        bottomColor: bottomColor,
        ringColor: ringColor,
        ringWidth: ringWidth,
        innerGlowColor: innerGlowColor,
      ),
      child: child,
    );
  }
}

class _InsetHighlightPainter extends CustomPainter {
  const _InsetHighlightPainter({
    required this.borderRadius,
    this.topColor,
    this.bottomColor,
    this.ringColor,
    this.ringWidth = KStroke.thin,
    this.innerGlowColor,
  });

  final BorderRadius borderRadius;
  final Color? topColor;
  final Color? bottomColor;
  final Color? ringColor;
  final double ringWidth;
  final Color? innerGlowColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rrect = borderRadius.toRRect(Offset.zero & size);
    canvas.save();
    canvas.clipRRect(rrect);

    if (innerGlowColor != null && innerGlowColor!.a > 0) {
      final glowPaint = Paint()
        ..color = innerGlowColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);
      canvas.drawRRect(rrect, glowPaint);
    }

    if (topColor != null && topColor!.a > 0) {
      final topPaint = Paint()
        ..color = topColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = KStroke.hairline;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.5));
      canvas.drawRRect(rrect.shift(const Offset(0, 0.5)), topPaint);
      canvas.restore();
    }

    if (bottomColor != null && bottomColor!.a > 0) {
      final bottomPaint = Paint()
        ..color = bottomColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = KStroke.hairline;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(0, size.height * 0.5, size.width, size.height * 0.5),
      );
      canvas.drawRRect(rrect.shift(const Offset(0, -0.5)), bottomPaint);
      canvas.restore();
    }

    if (ringColor != null && ringColor!.a > 0) {
      final ringPaint = Paint()
        ..color = ringColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth;
      canvas.drawRRect(rrect.deflate(ringWidth / 2), ringPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InsetHighlightPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.ringWidth != ringWidth ||
        oldDelegate.innerGlowColor != innerGlowColor;
  }
}

/// Exact `--card-shadow` list from `src/index.css` lines 19 & 33.
List<BoxShadow> kCardShadows(KPalette p) {
  return <BoxShadow>[
    BoxShadow(color: p.cardRing, spreadRadius: KStroke.thin),
    if (p.cardShadowAmbient.a > 0)
      BoxShadow(
        color: p.cardShadowAmbient,
        offset: const Offset(0, 1),
        blurRadius: 2,
      ),
    if (p.cardShadowDrop.a > 0)
      BoxShadow(
        color: p.cardShadowDrop,
        offset: const Offset(0, 12),
        blurRadius: 32,
        spreadRadius: -12,
      ),
  ];
}

/// Reusable `.btn-ink` surface (`src/index.css` line 156): vertical gradient
/// from `p.btnInkTop` to `p.ink`, inset top highlight, and soft drop shadow.
class KInkSurface extends StatelessWidget {
  const KInkSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.pressed = false,
    this.focused = false,
    this.showShadow = true,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final bool pressed;
  final bool focused;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final radius = borderRadius ?? BorderRadius.circular(KRadius.pill);
    final topColor = pressed
        ? (Color.lerp(p.btnInkTop, p.surface, 0.22) ?? p.btnInkTop)
        : p.btnInkTop;
    final bottomColor = pressed
        ? (Color.lerp(p.ink, p.surface, 0.18) ?? p.ink)
        : p.ink;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ),
        border: focused
            ? Border.all(color: p.borderStrong, width: KStroke.focus)
            : null,
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: p.btnInkShadow,
                  offset: const Offset(0, 8),
                  blurRadius: 18,
                  spreadRadius: -8,
                ),
              ]
            : null,
      ),
      child: KInsetHighlight(
        borderRadius: radius,
        topColor: p.btnInkInsetTop,
        child: child,
      ),
    );
  }
}

/// Reusable `.hero` + `::before` spotlight surface (`src/index.css` lines
/// 157–159), shared for Phase 3 Home hero card and the Showpiece gallery.
class KHeroSurface extends StatelessWidget {
  const KHeroSurface({
    super.key,
    required this.child,
    this.borderRadius,
    this.padding = const EdgeInsets.all(KSpace.xl),
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final radius = borderRadius ?? BorderRadius.circular(KRadius.card);
    final align = cssLinearGradientAlignment(KGlassMetrics.heroGradientDegrees);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: align.begin,
          end: align.end,
          colors: [p.heroGradStart, p.heroGradMid, p.heroGradEnd],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: p.heroShadow,
            offset: const Offset(0, 24),
            blurRadius: 48,
            spreadRadius: -20,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          painter: _HeroSpotlightPainter(spotlight: p.heroSpotlight),
          foregroundPainter: _InsetHighlightPainter(
            borderRadius: radius,
            topColor: p.heroInsetTop,
            ringColor: p.heroInsetRing,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _HeroSpotlightPainter extends CustomPainter {
  const _HeroSpotlightPainter({required this.spotlight});

  final Color spotlight;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // radial-gradient(60% 55% at 85% -5%, rgba(255,255,255,.16), transparent 65%)
    final cx = size.width * 0.85;
    final cy = size.height * -0.05;
    final rx = size.width * 0.60;
    final ry = size.height * 0.55;
    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(1.0, ry / rx);
    final rect = Rect.fromCircle(center: Offset.zero, radius: rx);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [spotlight, spotlight.withValues(alpha: 0)],
        stops: const [0.0, 0.65],
      ).createShader(rect);
    canvas.drawCircle(Offset.zero, rx, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeroSpotlightPainter oldDelegate) =>
      oldDelegate.spotlight != spotlight;
}
