import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/components/k_placeholder_icon.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Variants for [KChip] per Koshya design system section 7.
enum KChipVariant { standard, selected, suggested }

/// Pill chip with a 40 dp visual pill centred inside a 48x48 dp tap target.
class KChip extends StatelessWidget {
  const KChip({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KChipVariant.standard,
    this.leadingIcon,
    this.disabledReason,
  });

  final String label;
  final VoidCallback? onPressed;
  final KChipVariant variant;
  final Widget? leadingIcon;
  final String? disabledReason;

  bool get _isSelected =>
      variant == KChipVariant.selected || variant == KChipVariant.suggested;

  String get _displayLabel =>
      variant == KChipVariant.suggested ? 'Suggested: $label' : label;

  ({Color bg, Color fg, Color border}) _colorsFor(
    KInteractiveVisualState state,
  ) {
    if (state.disabled) {
      return (
        bg: KColors.silver,
        fg: KColors.textSecondary,
        border: KColors.transparent,
      );
    }
    if (_isSelected) {
      return (
        bg: state.pressed ? KColors.ink.withValues(alpha: 0.86) : KColors.ink,
        fg: KColors.onInk,
        border: state.focused ? KColors.borderStrong : KColors.transparent,
      );
    }
    return (
      bg: state.pressed ? KColors.silver : KColors.surfaceMuted,
      fg: KColors.ink,
      border: state.focused ? KColors.ink : KColors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null;
    final chip = Semantics(
      button: true,
      selected: _isSelected,
      enabled: !isDisabled,
      label: _displayLabel,
      hint: isDisabled ? disabledReason : null,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onPressed,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final palette = _colorsFor(state);
          final icon =
              leadingIcon ??
              (variant == KChipVariant.suggested
                  ? KPlaceholderIcon(
                      kind: KPlaceholderIconKind.sparkle,
                      color: palette.fg,
                      size: KSpace.lg,
                    )
                  : null);

          return Center(
            widthFactor: 1.0,
            heightFactor: 1.0,
            child: Container(
              constraints: const BoxConstraints(minHeight: KSize.iconCircle),
              padding: const EdgeInsets.symmetric(
                horizontal: KSpace.lg,
                vertical: KSpace.sm,
              ),
              decoration: BoxDecoration(
                color: palette.bg,
                borderRadius: BorderRadius.circular(KRadius.pill),
                border: Border.all(
                  color: palette.border,
                  width: state.focused ? KStroke.focus : KStroke.hairline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    IconTheme(
                      data: IconThemeData(color: palette.fg, size: KSpace.lg),
                      child: icon,
                    ),
                    const SizedBox(width: KSpace.xs),
                  ],
                  Flexible(
                    child: Text(
                      _displayLabel,
                      style: KText.secondary.copyWith(color: palette.fg),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (!isDisabled || disabledReason == null || disabledReason!.isEmpty) {
      return chip;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        chip,
        const SizedBox(height: KSpace.xs),
        Text(
          disabledReason!,
          style: KText.caption.copyWith(color: KColors.textSecondary),
        ),
      ],
    );
  }
}
