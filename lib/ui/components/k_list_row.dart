import 'package:koshya/ui/components/k_amount_text.dart';
import 'package:koshya/ui/components/k_category_tile.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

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
    this.categoryId,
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
  final String? categoryId;
  final String? trailingBadge;
  final bool showDivider;
  final VoidCallback? onTap;
  final bool enabled;
  final String? disabledReason;
  final String? semanticLabel;

  Color _amountColor(KPalette p, bool isDisabled) {
    if (isDisabled) return p.textSecondary;
    return switch (amountTone) {
      KAmountTone.spent => p.ink,
      KAmountTone.received => p.received,
      KAmountTone.transfer => p.textSecondary,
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
    final p = context.kColors;
    final isDisabled = !enabled;
    final hasTap = enabled && onTap != null;
    final effectiveLabel = semanticLabel ?? _defaultSemanticLabel(isDisabled);

    Widget content(KInteractiveVisualState state) {
      final targetBg = state.disabled
          ? p.surfaceMuted
          : (state.pressed ? p.surfaceMuted : KColors.transparent);
      final titleColor = state.disabled ? p.textSecondary : p.ink;

      final hasTrailing =
          trailingAmount != null ||
          (trailingBadge != null && trailingBadge!.isNotEmpty);
      final stackTrailing =
          hasTrailing && MediaQuery.textScalerOf(context).scale(1.0) > 1.3;

      Widget trailingBlock({required CrossAxisAlignment alignment}) {
        return Column(
          crossAxisAlignment: alignment,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (trailingAmount != null)
              KAmountText(
                amount: trailingAmount!,
                tone: amountTone,
                enabled: !state.disabled,
              ),
            if (trailingBadge != null && trailingBadge!.isNotEmpty) ...[
              if (trailingAmount != null) const SizedBox(height: KSpace.xs),
              Text(
                trailingBadge!,
                style: KText.caption.copyWith(
                  color: _amountColor(p, state.disabled),
                ),
              ),
            ],
          ],
        );
      }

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
                  ? Border.all(color: p.ink, width: KStroke.focus)
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                KCategoryTile(
                  size: KSize.iconCircle,
                  isMuted: categoryId == null,
                  disabled: state.disabled,
                  icon: leadingIcon ?? const KIcon('tag'),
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
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                      if (isDisabled &&
                          disabledReason != null &&
                          disabledReason!.isNotEmpty) ...[
                        const SizedBox(height: KSpace.xs),
                        Text(
                          disabledReason!,
                          style: KText.caption.copyWith(color: p.textSecondary),
                        ),
                      ],
                      if (stackTrailing) ...[
                        const SizedBox(height: KSpace.xs),
                        trailingBlock(alignment: CrossAxisAlignment.start),
                      ],
                    ],
                  ),
                ),
                if (hasTrailing && !stackTrailing) ...[
                  const SizedBox(width: KSpace.md),
                  trailingBlock(alignment: CrossAxisAlignment.end),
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
