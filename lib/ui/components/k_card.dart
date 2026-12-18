import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Raised white surface card with a 1 px hairline border and zero shadow.
///
/// When tappable, shows a fill tint fading in on touch-down (`fastIn`) and out
/// on release (`fastOut`), with no Material ripples or large `Opacity` layers.
class KCard extends StatelessWidget {
  const KCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(KSpace.lg),
    this.onTap,
    this.semanticLabel,
    this.enabled = true,
    this.disabledReason,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool enabled;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    if (onTap == null && enabled) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: KColors.surface,
          borderRadius: BorderRadius.circular(KRadius.card),
          border: Border.all(color: KColors.hairline, width: KStroke.hairline),
        ),
        child: child,
      );
    }

    final isDisabled = !enabled || onTap == null;
    final interactiveCard = Semantics(
      button: true,
      enabled: !isDisabled,
      label: semanticLabel,
      hint: isDisabled ? disabledReason : null,
      child: KInteractiveSurface(
        onTap: isDisabled ? null : onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.card),
        builder: (context, state) {
          final targetBg = state.disabled
              ? KColors.surfaceMuted
              : (state.pressed ? KColors.surfaceMuted : KColors.surface);
          final targetBorder = state.focused ? KColors.ink : KColors.hairline;

          return TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: targetBg),
            duration: state.duration,
            curve: state.curve,
            builder: (context, animatedBg, _) {
              return Container(
                width: double.infinity,
                padding: padding,
                decoration: BoxDecoration(
                  color: animatedBg ?? targetBg,
                  borderRadius: BorderRadius.circular(KRadius.card),
                  border: Border.all(
                    color: targetBorder,
                    width: state.focused ? KStroke.focus : KStroke.hairline,
                  ),
                ),
                child: child,
              );
            },
          );
        },
      ),
    );

    if (!isDisabled || disabledReason == null || disabledReason!.isEmpty) {
      return interactiveCard;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        interactiveCard,
        const SizedBox(height: KSpace.xs),
        Text(
          disabledReason!,
          style: KText.caption.copyWith(color: KColors.textSecondary),
        ),
      ],
    );
  }
}
