import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Variants defined by the Koshya design system for [KButton].
enum KButtonVariant { primary, secondary, ghost, destructive }

/// Pill button built strictly from Koshya tokens.
///
/// Supports default, pressed (`0.98` scale), focused (visible ring), and
/// disabled (with optional [disabledReason] explanation per guideline U2) states.
class KButton extends StatelessWidget {
  const KButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KButtonVariant.primary,
    this.leadingIcon,
    this.disabledReason,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final KButtonVariant variant;
  final Widget? leadingIcon;
  final String? disabledReason;
  final bool fullWidth;

  static const double _pressScale = 0.98;

  ({Color bg, Color fg, Color border}) _colorsFor(
    KInteractiveVisualState state,
  ) {
    if (state.disabled) {
      return switch (variant) {
        KButtonVariant.ghost => (
          bg: KColors.transparent,
          fg: KColors.textSecondary,
          border: state.focused ? KColors.ink : KColors.transparent,
        ),
        _ => (
          bg: KColors.silver,
          fg: KColors.textSecondary,
          border: KColors.transparent,
        ),
      };
    }

    final base = switch (variant) {
      KButtonVariant.primary => (
        bg: state.pressed ? KColors.ink.withValues(alpha: 0.86) : KColors.ink,
        fg: KColors.onInk,
        border: state.focused ? KColors.borderStrong : KColors.transparent,
      ),
      KButtonVariant.secondary => (
        bg: state.pressed ? KColors.silver : KColors.surfaceMuted,
        fg: KColors.ink,
        border: state.focused ? KColors.ink : KColors.transparent,
      ),
      KButtonVariant.ghost => (
        bg: state.pressed ? KColors.surfaceMuted : KColors.transparent,
        fg: KColors.ink,
        border: state.focused ? KColors.ink : KColors.transparent,
      ),
      KButtonVariant.destructive => (
        bg: state.pressed
            ? KColors.destructive.withValues(alpha: 0.86)
            : KColors.destructive,
        fg: KColors.onInk,
        border: state.focused ? KColors.ink : KColors.transparent,
      ),
    };
    return base;
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null;
    final button = Semantics(
      button: true,
      enabled: !isDisabled,
      label: label,
      hint: isDisabled ? disabledReason : null,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onPressed,
        pressScale: _pressScale,
        minWidth: KSize.touchMin,
        minHeight: KSize.button,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) {
          final palette = _colorsFor(state);
          return Container(
            width: fullWidth ? double.infinity : null,
            constraints: const BoxConstraints(
              minWidth: KSize.touchMin,
              minHeight: KSize.button,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.xl,
              vertical: KSpace.md,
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
              mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leadingIcon != null) ...[
                  IconTheme(
                    data: IconThemeData(color: palette.fg, size: KSpace.xl),
                    child: leadingIcon!,
                  ),
                  const SizedBox(width: KSpace.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: KText.rowTitle.copyWith(color: palette.fg),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (!isDisabled || disabledReason == null || disabledReason!.isEmpty) {
      return button;
    }

    return Column(
      crossAxisAlignment: fullWidth
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: KSpace.xs),
        Text(
          disabledReason!,
          style: KText.caption.copyWith(color: KColors.textSecondary),
        ),
      ],
    );
  }
}
