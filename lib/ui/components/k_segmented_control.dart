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
class KSegmentedControl<T> extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isDisabled = onChanged == null;

    final track = Container(
      constraints: const BoxConstraints(minHeight: KSize.touchMin),
      padding: const EdgeInsets.all(KSpace.xs),
      decoration: BoxDecoration(
        color: isDisabled ? KColors.silver : KColors.surfaceMuted,
        borderRadius: BorderRadius.circular(KRadius.pill),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: KSpace.xs),
            Expanded(
              child: _SegmentItem<T>(
                option: options[i],
                selected: options[i].value == selectedValue,
                enabled: !isDisabled,
                disabledReason: disabledReason,
                onTap: isDisabled ? null : () => onChanged!(options[i].value),
              ),
            ),
          ],
        ],
      ),
    );

    if (!isDisabled || disabledReason == null || disabledReason!.isEmpty) {
      return track;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        track,
        const SizedBox(height: KSpace.xs),
        Text(
          disabledReason!,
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
          final Color bg;
          final Color fg;
          final Color border;
          if (state.disabled) {
            bg = selected ? KColors.surfaceMuted : KColors.transparent;
            fg = KColors.textSecondary;
            border = selected ? KColors.hairline : KColors.transparent;
          } else if (selected) {
            bg = state.pressed ? KColors.canvas : KColors.surface;
            fg = KColors.ink;
            border = state.focused ? KColors.ink : KColors.hairline;
          } else {
            bg = state.pressed
                ? KColors.surface.withValues(alpha: 0.5)
                : KColors.transparent;
            fg = KColors.textSecondary;
            border = state.focused ? KColors.ink : KColors.transparent;
          }

          return Container(
            constraints: const BoxConstraints(minHeight: KSize.iconCircle),
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.md,
              vertical: KSpace.sm,
            ),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(KRadius.pill),
              border: Border.all(
                color: border,
                width: state.focused ? KStroke.focus : KStroke.hairline,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              option.label,
              textAlign: TextAlign.center,
              style: (selected ? KText.rowTitle : KText.body).copyWith(
                color: fg,
              ),
            ),
          );
        },
      ),
    );
  }
}
