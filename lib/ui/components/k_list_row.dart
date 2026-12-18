import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/components/k_placeholder_icon.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic tone for [KListRow.trailingAmount].
enum KAmountTone { spent, received, transfer }

/// Transaction or settings list row matching design system section 7.
///
/// Renders as a single merged semantic node for TalkBack (guideline A2) and
/// uses a smooth fill tint on touch-down/release with no Material ripple.
class KListRow extends StatelessWidget {
  const KListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.trailingAmount,
    this.amountTone = KAmountTone.spent,
    this.leadingIcon,
    this.trailingBadge,
    this.showDivider = false,
    this.onTap,
    this.enabled = true,
    this.disabledReason,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;
  final String? trailingAmount;
  final KAmountTone amountTone;
  final Widget? leadingIcon;
  final String? trailingBadge;
  final bool showDivider;
  final VoidCallback? onTap;
  final bool enabled;
  final String? disabledReason;
  final String? semanticLabel;

  Color _amountColor(bool isDisabled) {
    if (isDisabled) return KColors.textSecondary;
    return switch (amountTone) {
      KAmountTone.spent => KColors.ink,
      KAmountTone.received => KColors.received,
      KAmountTone.transfer => KColors.textSecondary,
    };
  }

  String _defaultSemanticLabel(bool isDisabled) {
    final parts = <String>[title];
    if (subtitle != null && subtitle!.isNotEmpty) parts.add(subtitle!);
    if (trailingBadge != null && trailingBadge!.isNotEmpty) {
      parts.add(trailingBadge!);
    }
    if (trailingAmount != null && trailingAmount!.isNotEmpty) {
      parts.add(trailingAmount!);
    }
    if (isDisabled && disabledReason != null && disabledReason!.isNotEmpty) {
      parts.add(disabledReason!);
    }
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final isDisabled = !enabled;
    final hasTap = enabled && onTap != null;
    final effectiveLabel = semanticLabel ?? _defaultSemanticLabel(isDisabled);

    Widget content(KInteractiveVisualState state) {
      final targetBg = state.disabled
          ? KColors.surfaceMuted
          : (state.pressed ? KColors.surfaceMuted : KColors.transparent);
      final titleColor = state.disabled ? KColors.textSecondary : KColors.ink;

      return TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: targetBg),
        duration: state.duration,
        curve: state.curve,
        builder: (context, animatedBg, _) {
          return Container(
            constraints: const BoxConstraints(minHeight: KSize.listRowMin),
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.lg,
              vertical: KSpace.md,
            ),
            decoration: BoxDecoration(
              color: animatedBg ?? targetBg,
              border: state.focused
                  ? Border.all(color: KColors.ink, width: KStroke.focus)
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: KSize.iconCircle,
                  height: KSize.iconCircle,
                  decoration: BoxDecoration(
                    color: state.disabled
                        ? KColors.silver
                        : KColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                  ),
                  alignment: Alignment.center,
                  child: IconTheme(
                    data: IconThemeData(color: titleColor, size: KSpace.xl),
                    child:
                        leadingIcon ??
                        KPlaceholderIcon(
                          kind: KPlaceholderIconKind.tag,
                          color: titleColor,
                        ),
                  ),
                ),
                const SizedBox(width: KSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: KText.rowTitle.copyWith(color: titleColor),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: KSpace.xs),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: KText.secondary.copyWith(
                            color: KColors.textSecondary,
                          ),
                        ),
                      ],
                      if (isDisabled &&
                          disabledReason != null &&
                          disabledReason!.isNotEmpty) ...[
                        const SizedBox(height: KSpace.xs),
                        Text(
                          disabledReason!,
                          style: KText.caption.copyWith(
                            color: KColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailingAmount != null || trailingBadge != null) ...[
                  const SizedBox(width: KSpace.md),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (trailingAmount != null)
                        Text(
                          trailingAmount!,
                          textAlign: TextAlign.right,
                          style: KText.rowAmount.copyWith(
                            color: _amountColor(state.disabled),
                          ),
                        ),
                      if (trailingBadge != null &&
                          trailingBadge!.isNotEmpty) ...[
                        if (trailingAmount != null)
                          const SizedBox(height: KSpace.xs),
                        Text(
                          trailingBadge!,
                          style: KText.caption.copyWith(
                            color: _amountColor(state.disabled),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      );
    }

    final rowBody = Semantics(
      button: hasTap,
      enabled: enabled,
      label: effectiveLabel,
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: hasTap ? onTap : null,
        minWidth: KSize.touchMin,
        minHeight: KSize.listRowMin,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) => content(state),
      ),
    );

    if (!showDivider) return rowBody;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        rowBody,
        const Divider(indent: KSpace.lg, endIndent: KSpace.lg),
      ],
    );
  }
}
