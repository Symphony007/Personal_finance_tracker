import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Option item for [KSegmentedControl].
class KSegmentOption<T> {
  const KSegmentOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Short-choice segmented control matching design system section 7.
///
/// Segments size proportionally to their content (keeping a 48 dp minimum
/// height and full-width track) and never wrap labels mid-word. When all labels
/// cannot fit on a single horizontal line at the current viewport width and text
/// scale, the control automatically falls back to a vertical stacked layout.
/// The selected pill slides via compositor transform only ([KMotion.baseIn],
/// [KMotion.standard]) and is interruptible mid-slide.
class KSegmentedControl<T> extends StatefulWidget {
  const KSegmentedControl({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
    this.disabledReason,
  });

  final List<KSegmentOption<T>> options;
  final T selectedValue;
  final ValueChanged<T>? onChanged;
  final String? disabledReason;

  @override
  State<KSegmentedControl<T>> createState() => _KSegmentedControlState<T>();
}

class _KSegmentedControlState<T> extends State<KSegmentedControl<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideController;
  late double _fromIndex;
  late double _toIndex;
  bool _reduceMotionActive = false;

  int _selectedIndex() {
    final idx = widget.options.indexWhere(
      (o) => o.value == widget.selectedValue,
    );
    return idx < 0 ? 0 : idx;
  }

  double get _currentIndex {
    final t = _reduceMotionActive
        ? 1.0
        : KMotion.apple.transform(_slideController.value);
    return _fromIndex + (_toIndex - _fromIndex) * t;
  }

  @override
  void initState() {
    super.initState();
    final initial = _selectedIndex().toDouble();
    _fromIndex = initial;
    _toIndex = initial;
    _slideController = AnimationController(
      vsync: this,
      duration: KMotion.segmentSlide,
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotionActive = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(KSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIndex = _selectedIndex().toDouble();
    if (nextIndex != _toIndex) {
      _reduceMotionActive = MediaQuery.disableAnimationsOf(context);
      if (_reduceMotionActive) {
        _fromIndex = nextIndex;
        _toIndex = nextIndex;
        _slideController.value = 1.0;
      } else {
        _fromIndex = _currentIndex;
        _toIndex = nextIndex;
        _slideController.duration = KMotion.segmentSlide;
        _slideController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  void _select(T value) {
    final onChanged = widget.onChanged;
    if (onChanged == null || value == widget.selectedValue) return;
    HapticFeedback.selectionClick();
    onChanged(value);
  }

  _SegmentLayout _computeLayout(BuildContext context, double maxWidth) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final count = widget.options.length;
    final measuredWidths = <double>[];
    var maxTextHeight = 0.0;

    for (final option in widget.options) {
      final painter = TextPainter(
        text: TextSpan(text: option.label, style: KText.segment),
        maxLines: 1,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout();
      measuredWidths.add(painter.width.ceilToDouble());
      if (painter.height > maxTextHeight) {
        maxTextHeight = painter.height;
      }
      painter.dispose();
    }

    const horizontalChrome = KSpace.sm * 2;
    final minWidths = [
      for (final w in measuredWidths)
        math.max(KSize.touchMin, w + horizontalChrome),
    ];
    final maxMinWidth = minWidths.reduce(math.max);
    final totalMinWidth = minWidths.fold<double>(0.0, (sum, w) => sum + w);
    final equalWidth = count > 0 ? maxWidth / count : 0.0;
    final useEqualWidths = equalWidth >= maxMinWidth;
    final visualRowHeight = math.max(
      KGlassMetrics.segmentedThumbHeight,
      maxTextHeight + KSpace.sm,
    );
    final stacked = totalMinWidth > maxWidth;

    if (stacked) {
      final stackedHeight = math.max(KSize.touchMin, maxTextHeight + KSpace.md);
      return _SegmentLayout(
        stacked: true,
        rowHeight: stackedHeight,
        segmentWidths: List<double>.filled(count, maxWidth),
        segmentLefts: List<double>.filled(count, 0.0),
      );
    }

    if (useEqualWidths) {
      final widths = List<double>.filled(count, equalWidth);
      final lefts = [for (var i = 0; i < count; i++) i * equalWidth];
      return _SegmentLayout(
        stacked: false,
        rowHeight: visualRowHeight,
        segmentWidths: widths,
        segmentLefts: lefts,
      );
    }

    final extra = maxWidth - totalMinWidth;
    final extraPerSegment = extra / count;
    final widths = [for (final w in minWidths) w + extraPerSegment];
    final lefts = <double>[];
    var cursor = 0.0;
    for (var i = 0; i < count; i++) {
      lefts.add(cursor);
      cursor += widths[i];
    }

    return _SegmentLayout(
      stacked: false,
      rowHeight: visualRowHeight,
      segmentWidths: widths,
      segmentLefts: lefts,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final isDisabled = widget.onChanged == null;
    final count = widget.options.length;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final track = count == 0
        ? Container(
            constraints: const BoxConstraints(minHeight: KSize.touchMin),
            padding: const EdgeInsets.all(KSpace.xs),
            decoration: BoxDecoration(
              color: isDisabled ? p.silver : p.surfaceMuted,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final innerWidth = math.max(
                0.0,
                constraints.maxWidth - KSpace.xs * 2,
              );
              final layout = _computeLayout(context, innerWidth);
              final pillColor = isDisabled ? p.surfaceMuted : p.thumb;
              final maxPillWidth = layout.segmentWidths.reduce(math.max);
              final trackRadius = layout.stacked ? KRadius.sheet : KRadius.pill;

              final pillWidget = AnimatedContainer(
                key: const ValueKey('k_segmented_pill'),
                duration: reduceMotion ? KMotion.reduceMotion : KMotion.fastIn,
                curve: reduceMotion ? Curves.linear : KMotion.apple,
                height: layout.rowHeight,
                decoration: BoxDecoration(
                  color: pillColor,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  boxShadow: isDisabled
                      ? null
                      : [
                          BoxShadow(
                            color: p.thumbShadow,
                            offset: const Offset(0, 2),
                            blurRadius: 8,
                          ),
                          BoxShadow(
                            color: p.thumbRing,
                            spreadRadius: KStroke.thin,
                          ),
                        ],
                ),
              );

              final visualTrackHeight = layout.stacked
                  ? (layout.rowHeight * count +
                        KSpace.xs * (count - 1) +
                        KSpace.xs * 2)
                  : layout.rowHeight + KSpace.xs * 2;
              final outerHeight = layout.stacked
                  ? visualTrackHeight
                  : math.max(KSize.touchMin, visualTrackHeight);
              final trackInsetY = (outerHeight - visualTrackHeight) / 2;

              return SizedBox(
                height: outerHeight,
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: trackInsetY,
                      height: visualTrackHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: isDisabled ? p.silver : p.surfaceMuted,
                          borderRadius: BorderRadius.circular(trackRadius),
                        ),
                      ),
                    ),
                    Positioned(
                      top: trackInsetY + KSpace.xs,
                      left: KSpace.xs,
                      child: AnimatedBuilder(
                        animation: _slideController,
                        builder: (context, child) {
                          final index = _currentIndex.clamp(
                            0.0,
                            (count - 1).toDouble(),
                          );
                          final lower = index.floor();
                          final upper = index.ceil();
                          final frac = index - lower;

                          if (layout.stacked) {
                            final dy = index * (layout.rowHeight + KSpace.xs);
                            return Transform.translate(
                              offset: Offset(0, dy),
                              child: SizedBox(width: innerWidth, child: child),
                            );
                          }

                          final dx =
                              layout.segmentLefts[lower] +
                              (layout.segmentLefts[upper] -
                                      layout.segmentLefts[lower]) *
                                  frac;
                          final w =
                              layout.segmentWidths[lower] +
                              (layout.segmentWidths[upper] -
                                      layout.segmentWidths[lower]) *
                                  frac;
                          final scaleX = maxPillWidth > 0
                              ? (w / maxPillWidth)
                              : 1.0;

                          return Transform.translate(
                            offset: Offset(dx, 0),
                            child: Transform.scale(
                              scaleX: scaleX,
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                width: maxPillWidth,
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: pillWidget,
                      ),
                    ),
                    Positioned.fill(
                      left: KSpace.xs,
                      right: KSpace.xs,
                      top: layout.stacked ? KSpace.xs : 0,
                      bottom: layout.stacked ? KSpace.xs : 0,
                      child: layout.stacked
                          ? Column(
                              key: const ValueKey('k_segmented_stacked'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (var i = 0; i < count; i++) ...[
                                  if (i > 0) const SizedBox(height: KSpace.xs),
                                  SizedBox(
                                    width: innerWidth,
                                    height: layout.rowHeight,
                                    child: _SegmentItem<T>(
                                      option: widget.options[i],
                                      selected:
                                          widget.options[i].value ==
                                          widget.selectedValue,
                                      enabled: !isDisabled,
                                      rowHeight: layout.rowHeight,
                                      disabledReason: widget.disabledReason,
                                      onTap: isDisabled
                                          ? null
                                          : () => _select(
                                              widget.options[i].value,
                                            ),
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Row(
                              key: const ValueKey('k_segmented_row'),
                              children: [
                                for (var i = 0; i < count; i++)
                                  SizedBox(
                                    width: layout.segmentWidths[i],
                                    height: outerHeight,
                                    child: _SegmentItem<T>(
                                      option: widget.options[i],
                                      selected:
                                          widget.options[i].value ==
                                          widget.selectedValue,
                                      enabled: !isDisabled,
                                      rowHeight: layout.rowHeight,
                                      disabledReason: widget.disabledReason,
                                      onTap: isDisabled
                                          ? null
                                          : () => _select(
                                              widget.options[i].value,
                                            ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ],
                ),
              );
            },
          );

    if (!isDisabled ||
        widget.disabledReason == null ||
        widget.disabledReason!.isEmpty) {
      return track;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        track,
        const SizedBox(height: KSpace.xs),
        Text(
          widget.disabledReason!,
          style: KText.caption.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}

class _SegmentLayout {
  const _SegmentLayout({
    required this.stacked,
    required this.rowHeight,
    required this.segmentWidths,
    required this.segmentLefts,
  });

  final bool stacked;
  final double rowHeight;
  final List<double> segmentWidths;
  final List<double> segmentLefts;
}

class _SegmentItem<T> extends StatelessWidget {
  const _SegmentItem({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.rowHeight,
    required this.disabledReason,
    required this.onTap,
  });

  final KSegmentOption<T> option;
  final bool selected;
  final bool enabled;
  final double rowHeight;
  final String? disabledReason;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: option.label,
      hint: enabled ? null : disabledReason,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: math.max(KSize.touchMin, rowHeight),
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final Color fg;
          final Color border;
          final Color pressTint;
          if (state.disabled) {
            fg = p.textSecondary;
            border = KColors.transparent;
            pressTint = KColors.transparent;
          } else if (selected) {
            fg = p.ink;
            border = state.focused ? p.ink : KColors.transparent;
            pressTint = KColors.transparent;
          } else {
            fg = p.textSecondary;
            border = state.focused ? p.ink : KColors.transparent;
            pressTint = state.pressed
                ? p.surface.withValues(alpha: 0.45)
                : KColors.transparent;
          }

          final fadeDuration = state.reduceMotion
              ? KMotion.reduceMotion
              : (selected ? KMotion.fastIn : KMotion.fastOut);
          final fadeCurve = state.reduceMotion
              ? Curves.linear
              : (selected ? KMotion.enter : KMotion.exit);

          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: pressTint),
            duration: state.duration,
            curve: state.curve,
            builder: (context, animatedTint, _) {
              return Container(
                height: rowHeight,
                padding: const EdgeInsets.symmetric(horizontal: KSpace.xs),
                decoration: BoxDecoration(
                  color: animatedTint ?? pressTint,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  border: border.a > 0
                      ? Border.all(
                          color: border,
                          width: state.focused
                              ? KStroke.focus
                              : KStroke.hairline,
                        )
                      : null,
                ),
                alignment: Alignment.center,
                child: AnimatedDefaultTextStyle(
                  duration: fadeDuration,
                  curve: fadeCurve,
                  style: KText.segment.copyWith(color: fg),
                  child: Text(
                    option.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
