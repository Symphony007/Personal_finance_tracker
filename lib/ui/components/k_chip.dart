import 'package:flutter/services.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Variants for [KChip] per Koshya design system section 7.
enum KChipVariant { standard, selected, suggested }

/// Pill chip with a 44 dp visual pill centred inside a 48x48 dp tap target.
///
/// Animates fill/text colour (`fastIn` / `fastOut`), press scale (`0.97` on
/// touch-down), sparkle fade-in (`0.96 -> 1.0`) when suggested, and triggers
/// a light selection haptic on tap.
class KChip extends StatefulWidget {
  const KChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.onLongPress,
    this.variant = KChipVariant.standard,
    this.selected,
    this.leadingIcon,
    this.disabledReason,
    this.dashed = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final KChipVariant variant;

  /// Optional explicit selection override (e.g. `false` for an unselected
  /// [KChipVariant.suggested] chip that still keeps its sparkle + text cue).
  final bool? selected;
  final Widget? leadingIcon;
  final String? disabledReason;

  /// Renders a subtle dashed `silver` border with secondary text (used by the
  /// State C `"Needs category"` chip in the Add sheet).
  final bool dashed;

  @override
  State<KChip> createState() => _KChipState();
}

class _KChipState extends State<KChip> with SingleTickerProviderStateMixin {
  static const double _pressScale = 0.97;
  static const double _sparkleStartScale = 0.96;

  late final AnimationController _sparkleController;
  late final Animation<double> _sparkleOpacity;
  late final Animation<double> _sparkleScale;

  bool get _isSelected =>
      widget.selected ??
      (widget.variant == KChipVariant.selected ||
          widget.variant == KChipVariant.suggested);

  String get _displayLabel => widget.variant == KChipVariant.suggested
      ? 'Suggested: ${widget.label}'
      : widget.label;

  @override
  void initState() {
    super.initState();
    _sparkleController = AnimationController(
      vsync: this,
      duration: KMotion.fastIn,
    );
    _sparkleOpacity = CurvedAnimation(
      parent: _sparkleController,
      curve: KMotion.enter,
    );
    _sparkleScale = Tween<double>(
      begin: _sparkleStartScale,
      end: 1.0,
    ).animate(_sparkleOpacity);

    if (widget.variant == KChipVariant.suggested) {
      _sparkleController.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(KChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.variant == KChipVariant.suggested &&
        oldWidget.variant != KChipVariant.suggested) {
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      _sparkleController.duration = reduceMotion
          ? KMotion.reduceMotion
          : KMotion.fastIn;
      _sparkleController.forward(from: 0.0);
    } else if (widget.variant != KChipVariant.suggested) {
      _sparkleController.reset();
    }
  }

  @override
  void dispose() {
    _sparkleController.dispose();
    super.dispose();
  }

  ({Color bg, Color fg, Color border}) _colorsFor(
    KPalette p,
    KInteractiveVisualState state,
  ) {
    if (widget.dashed && !_isSelected) {
      return (
        bg: state.pressed ? p.silver : p.surfaceMuted,
        fg: p.textSecondary,
        border: state.focused ? p.ink : KColors.transparent,
      );
    }
    if (state.disabled) {
      return (bg: p.silver, fg: p.textSecondary, border: KColors.transparent);
    }
    if (_isSelected) {
      return (
        bg: state.pressed ? Color.lerp(p.ink, p.surface, 0.24)! : p.ink,
        fg: p.onInk,
        border: state.focused ? p.borderStrong : KColors.transparent,
      );
    }
    return (
      bg: state.pressed ? p.silver : p.surfaceMuted,
      fg: p.ink,
      border: state.focused
          ? p.ink
          : (widget.variant == KChipVariant.suggested
                ? p.borderStrong
                : KColors.transparent),
    );
  }

  void _handleTap() {
    final callback = widget.onPressed;
    if (callback == null) return;
    HapticFeedback.selectionClick();
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final isDisabled = widget.onPressed == null;
    final chip = Semantics(
      button: true,
      selected: _isSelected,
      enabled: !isDisabled,
      label: _displayLabel,
      hint: isDisabled ? widget.disabledReason : null,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: isDisabled ? null : _handleTap,
        onLongPress: isDisabled ? null : widget.onLongPress,
        pressScale: _pressScale,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final palette = _colorsFor(p, state);
          final colorDuration = state.reduceMotion
              ? KMotion.reduceMotion
              : (_isSelected || state.pressed
                    ? KMotion.fastIn
                    : KMotion.fastOut);
          final colorCurve = state.reduceMotion
              ? Curves.linear
              : (_isSelected || state.pressed ? KMotion.enter : KMotion.exit);

          return Center(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: palette.bg),
              duration: colorDuration,
              curve: colorCurve,
              builder: (context, animatedBg, _) {
                return TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: palette.fg),
                  duration: colorDuration,
                  curve: colorCurve,
                  builder: (context, animatedFg, _) {
                    final fg = animatedFg ?? palette.fg;
                    Widget? icon = widget.leadingIcon;
                    if (icon == null &&
                        widget.variant == KChipVariant.suggested) {
                      final sparkle = Icon(
                        LucideIcons300.sparkles,
                        color: fg,
                        size: KSpace.lg,
                      );
                      icon = state.reduceMotion
                          ? FadeTransition(
                              opacity: _sparkleOpacity,
                              child: sparkle,
                            )
                          : FadeTransition(
                              opacity: _sparkleOpacity,
                              child: ScaleTransition(
                                scale: _sparkleScale,
                                child: sparkle,
                              ),
                            );
                    }

                    final pill = Container(
                      constraints: const BoxConstraints(
                        minHeight: KGlassMetrics.chipVisualHeight,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.lg,
                        vertical: KSpace.xs,
                      ),
                      decoration: BoxDecoration(
                        color: animatedBg ?? palette.bg,
                        borderRadius: BorderRadius.circular(KRadius.pill),
                        border: widget.dashed && !_isSelected && !state.focused
                            ? null
                            : Border.all(
                                color: palette.border,
                                width: state.focused
                                    ? KStroke.focus
                                    : KStroke.hairline,
                              ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            IconTheme(
                              data: IconThemeData(color: fg, size: KSpace.lg),
                              child: icon,
                            ),
                            const SizedBox(width: KGlassMetrics.chipIconGap),
                          ],
                          Flexible(
                            child: Text(
                              _displayLabel,
                              maxLines: _displayLabel.contains(RegExp(r'\s'))
                                  ? null
                                  : 1,
                              softWrap: _displayLabel.contains(RegExp(r'\s')),
                              overflow: TextOverflow.clip,
                              style: KText.chip.copyWith(color: fg),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (widget.dashed && !_isSelected && !state.focused) {
                      return CustomPaint(
                        foregroundPainter: _DashedPillPainter(color: p.silver),
                        child: pill,
                      );
                    }
                    return pill;
                  },
                );
              },
            ),
          );
        },
      ),
    );

    if (!isDisabled ||
        widget.disabledReason == null ||
        widget.disabledReason!.isEmpty) {
      return chip;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        chip,
        const SizedBox(height: KSpace.xs),
        Text(
          widget.disabledReason!,
          style: KText.caption.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}

class _DashedPillPainter extends CustomPainter {
  const _DashedPillPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = KStroke.thin * 2; // 1 px border per spec
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const dashLen = 5.0;
    const gapLen = 4.0;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = dist + dashLen;
        canvas.drawPath(
          metric.extractPath(dist, next.clamp(0.0, metric.length)),
          paint,
        );
        dist = next + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPillPainter oldDelegate) =>
      oldDelegate.color != color;
}
