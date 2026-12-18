import 'package:koshya/ui/components/k_button.dart';
import 'package:koshya/ui/components/k_placeholder_icon.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Calm empty-state block matching design system section 7.
class KEmptyState extends StatelessWidget {
  const KEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.actionDisabledReason,
  });

  final String title;
  final String message;
  final Widget? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? actionDisabledReason;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(KSpace.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: KSize.input,
            height: KSize.input,
            decoration: BoxDecoration(
              color: KColors.surfaceMuted,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
            alignment: Alignment.center,
            child: IconTheme(
              data: const IconThemeData(color: KColors.ink, size: KSpace.xl),
              child:
                  icon ??
                  const KPlaceholderIcon(
                    kind: KPlaceholderIconKind.tag,
                    color: KColors.ink,
                  ),
            ),
          ),
          const SizedBox(height: KSpace.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: KText.rowTitle.copyWith(color: KColors.ink),
          ),
          const SizedBox(height: KSpace.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: KText.secondary.copyWith(color: KColors.textSecondary),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: KSpace.xl),
            KButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: KButtonVariant.secondary,
              disabledReason: actionDisabledReason,
            ),
          ],
        ],
      ),
    );
  }
}
