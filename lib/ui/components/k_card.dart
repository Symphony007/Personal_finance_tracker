import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/components/k_surfaces.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Opaque surface card with exact `--card-shadow` ring/elevation from
/// `src/index.css` lines 19 & 33 and `KRadius.card = 22`.
///
/// Stays opaque (`p.surface`) so text and scrolling rows never lose contrast
/// over the ambient glow.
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
    final p = context.kColors;
    final radius = BorderRadius.circular(KRadius.card);
    if (onTap == null && enabled) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: radius,
          boxShadow: kCardShadows(p),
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
        borderRadius: radius,
        builder: (context, state) {
          final targetBg = state.disabled
              ? p.surfaceMuted
              : (state.pressed ? p.surfaceMuted : p.surface);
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
                  borderRadius: radius,
                  border: state.focused
                      ? Border.all(color: p.ink, width: KStroke.focus)
                      : null,
                  boxShadow: state.focused ? null : kCardShadows(p),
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
          style: KText.caption.copyWith(color: p.textSecondary),
        ),
      ],
    );
  }
}
