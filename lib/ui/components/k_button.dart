import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/components/k_surfaces.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Variants defined by the Koshya design system for [KButton].
enum KButtonVariant { primary, secondary, ghost, destructive }

/// Pill button built strictly from Koshya tokens.
///
/// Supports default, pressed (`0.98` scale + clear tonal shift on touch-down),
/// focused (animated focus ring), and disabled (fast cross-fade + optional
/// [disabledReason] per guideline U2).
class KButton extends StatelessWidget {
  const KButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KButtonVariant.primary,
    this.leadingIcon,
    this.disabledReason,
    this.showDisabledReasonText = true,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final KButtonVariant variant;
  final Widget? leadingIcon;
  final String? disabledReason;
  final bool showDisabledReasonText;
  final bool fullWidth;

  static const double _pressScale = 0.98;

  ({Color bg, Color fg, Color border}) _paletteFor(
    KPalette p,
    KInteractiveVisualState state,
  ) {
    if (state.disabled) {
      return switch (variant) {
        KButtonVariant.primary => (
          bg: Color.lerp(p.ink, p.surface, 0.42)!,
          fg: p.onInk,
          border: KColors.transparent,
        ),
        KButtonVariant.ghost => (
          bg: KColors.transparent,
          fg: p.textSecondary,
          border: KColors.transparent,
        ),
        _ => (bg: p.silver, fg: p.textSecondary, border: KColors.transparent),
      };
    }

    return switch (variant) {
      KButtonVariant.primary => (
        bg: state.pressed ? Color.lerp(p.ink, p.surface, 0.24)! : p.ink,
        fg: p.onInk,
        border: state.focused ? p.borderStrong : KColors.transparent,
      ),
      KButtonVariant.secondary => (
        bg: state.pressed ? p.silver : p.surfaceMuted,
        fg: p.ink,
        border: state.focused ? p.ink : KColors.transparent,
      ),
      KButtonVariant.ghost => (
        bg: state.pressed ? p.surfaceMuted : KColors.transparent,
        fg: p.ink,
        border: state.focused ? p.ink : KColors.transparent,
      ),
      KButtonVariant.destructive => (
        bg: state.pressed
            ? Color.lerp(p.destructive, p.ink, 0.22)!
            : p.destructive,
        fg: p.onInk,
        border: state.focused ? p.ink : KColors.transparent,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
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
          final palette = _paletteFor(p, state);
          final colorDuration = state.reduceMotion
              ? KMotion.reduceMotion
              : (state.disabled
                    ? KMotion.fastOut
                    : (state.pressed ? KMotion.fastIn : KMotion.fastOut));
          final colorCurve = state.reduceMotion
              ? Curves.linear
              : (state.pressed ? KMotion.enter : KMotion.exit);

          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: palette.bg),
            duration: colorDuration,
            curve: colorCurve,
            builder: (context, animatedBg, _) {
              return TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: palette.border),
                duration: colorDuration,
                curve: colorCurve,
                builder: (context, animatedBorder, _) {
                  return TweenAnimationBuilder<Color?>(
                    tween: ColorTween(end: palette.fg),
                    duration: colorDuration,
                    curve: colorCurve,
                    builder: (context, animatedFg, _) {
                      final fg = animatedFg ?? palette.fg;
                      final rowBody = Row(
                        mainAxisSize: fullWidth
                            ? MainAxisSize.max
                            : MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (leadingIcon != null) ...[
                            IconTheme(
                              data: IconThemeData(color: fg, size: KSpace.xl),
                              child: leadingIcon!,
                            ),
                            const SizedBox(width: KSpace.sm),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: label.contains(RegExp(r'\s'))
                                  ? null
                                  : 1,
                              softWrap: label.contains(RegExp(r'\s')),
                              overflow: TextOverflow.clip,
                              textAlign: TextAlign.center,
                              style: KText.button.copyWith(color: fg),
                            ),
                          ),
                        ],
                      );

                      final useInkSurface =
                          variant == KButtonVariant.primary && !state.disabled;
                      final useGlassSurface =
                          (variant == KButtonVariant.secondary) ||
                          (state.disabled &&
                              variant != KButtonVariant.ghost &&
                              variant != KButtonVariant.primary);
                      final pillRadius = BorderRadius.circular(KRadius.pill);
                      final contentBox = Container(
                        width: fullWidth ? double.infinity : null,
                        constraints: const BoxConstraints(
                          minWidth: KSize.touchMin,
                          minHeight: KSize.button,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.xxl,
                          vertical: KSpace.md,
                        ),
                        alignment: Alignment.center,
                        child: rowBody,
                      );

                      if (useInkSurface) {
                        return KInkSurface(
                          borderRadius: pillRadius,
                          pressed: state.pressed,
                          focused: state.focused,
                          child: contentBox,
                        );
                      }

                      if (useGlassSurface) {
                        return KGlassControlSurface(
                          borderRadius: pillRadius,
                          variant: state.disabled
                              ? KGlassControlVariant.disabled
                              : KGlassControlVariant.standard,
                          pressed: state.pressed,
                          focused: state.focused,
                          child: contentBox,
                        );
                      }

                      if (variant == KButtonVariant.ghost) {
                        return KGlassControlSurface(
                          borderRadius: pillRadius,
                          variant: KGlassControlVariant.subtle,
                          pressed: state.pressed,
                          focused: state.focused,
                          child: contentBox,
                        );
                      }

                      return Container(
                        width: fullWidth ? double.infinity : null,
                        constraints: const BoxConstraints(
                          minWidth: KSize.touchMin,
                          minHeight: KSize.button,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.xxl,
                          vertical: KSpace.md,
                        ),
                        decoration: BoxDecoration(
                          color: animatedBg ?? palette.bg,
                          borderRadius: pillRadius,
                          border: Border.all(
                            color: animatedBorder ?? palette.border,
                            width: state.focused
                                ? KStroke.focus
                                : KStroke.hairline,
                          ),
                        ),
                        child: rowBody,
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );

    if (!isDisabled ||
        !showDisabledReasonText ||
        disabledReason == null ||
        disabledReason!.isEmpty) {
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
          style: KText.caption.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}
