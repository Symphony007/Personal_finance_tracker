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
/// The selected pill slides via transform only ([KMotion.baseIn],
/// [KMotion.standard]) and is interruptible mid-slide; label colours cross-fade
/// at [KMotion.fastIn]/[KMotion.fastOut]. Under reduce-motion, slides are
/// replaced by a fast fade (`KMotion.reduceMotion`).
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
        : KMotion.standard.transform(_slideController.value);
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
      duration: KMotion.baseIn,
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
        // Interrupt mid-flight from current interpolated position.
        _fromIndex = _currentIndex;
        _toIndex = nextIndex;
        _slideController.duration = KMotion.baseIn;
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

  @override
  Widget build(BuildContext context) {
    final isDisabled = widget.onChanged == null;
    final count = widget.options.length;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final track = Container(
      constraints: const BoxConstraints(minHeight: KSize.touchMin),
      padding: const EdgeInsets.all(KSpace.xs),
      decoration: BoxDecoration(
        color: isDisabled ? KColors.silver : KColors.surfaceMuted,
        borderRadius: BorderRadius.circular(KRadius.pill),
      ),
      child: count == 0
          ? const SizedBox.shrink()
          : LayoutBuilder(
              builder: (context, constraints) {
                final totalGap = KSpace.xs * (count - 1);
                final segmentWidth = ((constraints.maxWidth - totalGap) / count)
                    .clamp(0.0, double.infinity);
                final pillColor = isDisabled
                    ? KColors.surfaceMuted
                    : KColors.surface;

                return Stack(
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _slideController,
                        builder: (context, child) {
                          final dx = _currentIndex * (segmentWidth + KSpace.xs);
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Transform.translate(
                              offset: Offset(dx, 0),
                              child: SizedBox(
                                width: segmentWidth,
                                child: child,
                              ),
                            ),
                          );
                        },
                        child: AnimatedContainer(
                          key: const ValueKey('k_segmented_pill'),
                          duration: reduceMotion
                              ? KMotion.reduceMotion
                              : KMotion.fastIn,
                          curve: reduceMotion
                              ? Curves.linear
                              : KMotion.standard,
                          height: double.infinity,
                          decoration: BoxDecoration(
                            color: pillColor,
                            borderRadius: BorderRadius.circular(KRadius.pill),
                            border: Border.all(
                              color: KColors.hairline,
                              width: KStroke.hairline,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < count; i++) ...[
                          if (i > 0) const SizedBox(width: KSpace.xs),
                          Expanded(
                            child: _SegmentItem<T>(
                              option: widget.options[i],
                              selected:
                                  widget.options[i].value ==
                                  widget.selectedValue,
                              enabled: !isDisabled,
                              disabledReason: widget.disabledReason,
                              onTap: isDisabled
                                  ? null
                                  : () => _select(widget.options[i].value),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                );
              },
            ),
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
          style: KText.caption.copyWith(color: KColors.textSecondary),
        ),
      ],
    );
  }
}

class _SegmentItem<T> extends StatelessWidget {
  const _SegmentItem({
    required this.option,
    required this.selected,
    required this.enabled,
    required this.disabledReason,
    required this.onTap,
  });

  final KSegmentOption<T> option;
  final bool selected;
  final bool enabled;
  final String? disabledReason;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final Color fg;
          final Color border;
          final Color pressTint;
          if (state.disabled) {
            fg = KColors.textSecondary;
            border = KColors.transparent;
            pressTint = KColors.transparent;
          } else if (selected) {
            fg = KColors.ink;
            border = state.focused ? KColors.ink : KColors.transparent;
            pressTint = KColors.transparent;
          } else {
            fg = KColors.textSecondary;
            border = state.focused ? KColors.ink : KColors.transparent;
            pressTint = state.pressed
                ? KColors.surface.withValues(alpha: 0.45)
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
                constraints: const BoxConstraints(minHeight: KSize.iconCircle),
                padding: const EdgeInsets.symmetric(
                  horizontal: KSpace.md,
                  vertical: KSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: animatedTint ?? pressTint,
                  borderRadius: BorderRadius.circular(KRadius.pill),
                  border: Border.all(
                    color: border,
                    width: state.focused ? KStroke.focus : KStroke.hairline,
                  ),
                ),
                alignment: Alignment.center,
                child: AnimatedDefaultTextStyle(
                  duration: fadeDuration,
                  curve: fadeCurve,
                  style: (selected ? KText.rowTitle : KText.body).copyWith(
                    color: fg,
                  ),
                  child: Text(option.label, textAlign: TextAlign.center),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
