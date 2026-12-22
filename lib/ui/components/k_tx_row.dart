import 'package:koshya/ui/components/k_amount_text.dart';
import 'package:koshya/ui/components/k_category_tile.dart';
import 'package:koshya/ui/components/k_icon.dart';
import 'package:koshya/ui/components/k_interactive_surface.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Flat editorial transaction row ported 1:1 from `TxRow` in
/// `figma_src/ui.tsx` lines 201–214.
///
/// Zero horizontal padding (`px-0`, sits flush with screen margin `20 dp`),
/// `44x44` `rounded-[14px]` `15%`-tinted category tile, `min-h-[68px]`,
/// single optional badge (`"Needs category"` / `"Voided"`), `.lift` press
/// feedback (`scale 0.985` + tint), and `.hairline-in` (`left: 58px`, `0.5px`).
class KTxRow extends StatelessWidget {
  const KTxRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.amountTone,
    required this.iconName,
    this.categoryId,
    this.categoryName,
    this.badgeText,
    this.isTransfer = false,
    this.showDivider = true,
    this.onTap,
    this.semanticLabel,
  });

  final String title;
  final String subtitle;
  final String amountText;
  final KAmountTone amountTone;
  final String iconName;
  final String? categoryId;
  final String? categoryName;
  final String? badgeText;
  final bool isTransfer;
  final bool showDivider;
  final VoidCallback? onTap;
  final String? semanticLabel;

  static const double _liftScale = 0.985;
  static const double _minInlineTitleWidth = 100;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final Color hue = isTransfer
        ? (p.namedCategoryHues['Other'] ?? p.textSecondary)
        : (categoryName != null || categoryId != null)
        ? categoryHueForNameOrId(
            categoryName: categoryName,
            categoryId: categoryId,
            palette: p,
          )
        : (p.namedCategoryHues['Other'] ?? p.textSecondary);

    final amountWidget = isTransfer
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KIcon(
                'swap',
                size: KGlassMetrics.transferIconSize,
                color: p.textSecondary,
              ),
              const SizedBox(width: KSpace.xs),
              KAmountText(
                amount: amountText,
                tone: KAmountTone.transfer,
                animateChanges: false,
              ),
            ],
          )
        : KAmountText(
            amount: amountText,
            tone: amountTone,
            animateChanges: false,
          );

    Widget buildRow(KInteractiveVisualState state) {
      final textScaler = MediaQuery.textScalerOf(context);
      final textDirection = Directionality.of(context);
      final bg = state.pressed ? p.liftPressed : KColors.transparent;
      final duration = state.reduceMotion
          ? KMotion.reduceMotion
          : (state.pressed ? KMotion.rowLift : KMotion.fastOut);

      return TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: bg),
        duration: duration,
        curve: state.reduceMotion ? Curves.linear : KMotion.apple,
        builder: (context, animatedBg, _) {
          return Stack(
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: KSize.txRowMin),
                color: animatedBg ?? bg,
                padding: const EdgeInsets.symmetric(vertical: KSpace.md),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final amountPainter = TextPainter(
                      text: TextSpan(text: amountText, style: KText.rowAmount),
                      maxLines: 1,
                      textDirection: textDirection,
                      textScaler: textScaler,
                    )..layout();
                    final extraTransferW = isTransfer
                        ? KGlassMetrics.transferIconSize + KSpace.xs
                        : 0.0;
                    final neededAmountW = amountPainter.width + extraTransferW;
                    amountPainter.dispose();

                    final availableForTitle =
                        constraints.maxWidth -
                        KSize.txTile -
                        KSpace.md * 2 -
                        neededAmountW;
                    final stackAmount =
                        availableForTitle < _minInlineTitleWidth;

                    final subtitleRow = Wrap(
                      spacing: KSpace.sm,
                      runSpacing: KSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KText.secondary.copyWith(
                              color: p.textSecondary,
                            ),
                          ),
                        if (badgeText != null && badgeText!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: KSpace.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.surfaceMuted,
                              borderRadius: BorderRadius.circular(KRadius.pill),
                            ),
                            child: Text(
                              badgeText!,
                              maxLines: 1,
                              softWrap: false,
                              style: KText.badge.copyWith(color: p.ink),
                            ),
                          ),
                      ],
                    );

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: KSize.txTile,
                          height: KSize.txTile,
                          decoration: BoxDecoration(
                            color: hue.withValues(
                              alpha: KPalette.categoryTileFillAlpha,
                            ),
                            borderRadius: BorderRadius.circular(KRadius.tile),
                          ),
                          alignment: Alignment.center,
                          child: KIcon(
                            iconName,
                            size: KGlassMetrics.tileIconSize,
                            color: hue,
                          ),
                        ),
                        const SizedBox(width: KSpace.md),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: stackAmount ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: KText.rowTitle.copyWith(color: p.ink),
                              ),
                              if (subtitle.isNotEmpty ||
                                  (badgeText != null &&
                                      badgeText!.isNotEmpty)) ...[
                                const SizedBox(height: 2),
                                subtitleRow,
                              ],
                              if (stackAmount) ...[
                                const SizedBox(height: KSpace.xs),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: amountWidget,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!stackAmount) ...[
                          const SizedBox(width: KSpace.md),
                          amountWidget,
                        ],
                      ],
                    );
                  },
                ),
              ),
              if (showDivider)
                Positioned(
                  left: KGlassMetrics.hairlineInsetLeft,
                  right: 0,
                  bottom: 0,
                  height: KStroke.thin,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: p.hairline),
                  ),
                ),
            ],
          );
        },
      );
    }

    final defaultState = KInteractiveVisualState(
      pressed: false,
      focused: false,
      disabled: false,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      duration: KMotion.fastOut,
      curve: KMotion.apple,
    );

    if (onTap == null) {
      return Semantics(
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: buildRow(defaultState),
      );
    }

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: KInteractiveSurface(
        onTap: onTap,
        pressScale: _liftScale,
        minWidth: KSize.touchMin,
        minHeight: KSize.txRowMin,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) => buildRow(state),
      ),
    );
  }
}
