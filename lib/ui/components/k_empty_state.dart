import 'package:koshya/ui/components/k_button.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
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
    final p = context.kColors;
    return Padding(
      padding: const EdgeInsets.all(KSpace.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: KSize.input,
            height: KSize.input,
            decoration: BoxDecoration(
              color: p.surfaceMuted,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
            alignment: Alignment.center,
            child: IconTheme(
              data: IconThemeData(color: p.textSecondary, size: KSpace.xxl),
              child:
                  icon ??
                  Icon(LucideIcons300.tag, color: p.textSecondary),
            ),
          ),
          const SizedBox(height: KSpace.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: KText.emptyTitle.copyWith(color: p.ink),
          ),
          const SizedBox(height: KSpace.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: KText.body.copyWith(color: p.textSecondary),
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
