import 'package:koshya/ui/components/k_button.dart';
import 'package:koshya/ui/components/k_surfaces.dart';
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
    final p = context.kColors;
    final hasIcon = icon != null;
    return Padding(
      padding: hasIcon
          ? const EdgeInsets.all(KSpace.xxl)
          : const EdgeInsets.symmetric(
              horizontal: KSpace.xxl,
              vertical: KSpace.xxxl,
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasIcon) ...[
            SizedBox(
              width: KSize.input,
              height: KSize.input,
              child: KGlassControlSurface(
                borderRadius: BorderRadius.circular(KRadius.pill),
                child: Center(
                  child: IconTheme(
                    data: IconThemeData(
                      color: p.textSecondary,
                      size: KSpace.xxl,
                    ),
                    child: icon!,
                  ),
                ),
              ),
            ),
            const SizedBox(height: KSpace.lg),
          ],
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
