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
    final radius = BorderRadius.circular(KRadius.card);
    if (onTap == null && enabled) {
      return KGlassControlSurface(
        borderRadius: radius,
        padding: padding,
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
          return SizedBox(
            width: double.infinity,
            child: KGlassControlSurface(
              borderRadius: radius,
              variant: state.disabled
                  ? KGlassControlVariant.disabled
                  : KGlassControlVariant.standard,
              pressed: state.pressed,
              focused: state.focused,
              padding: padding,
              child: child,
            ),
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
          style: KText.caption.copyWith(color: context.kColors.textSecondary),
        ),
      ],
    );
  }
}
