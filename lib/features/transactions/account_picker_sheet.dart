import 'package:koshya/domain/models/models.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the shared scrollable modal account picker sheet used by Add/Edit
/// transaction and Add/Edit refund flows.
Future<String?> showAccountPickerSheet(
  BuildContext context, {
  required String title,
  required List<Account> accounts,
  required String? selectedId,
  String? disabledId,
}) {
  return showKoshyaSheet<String>(
    context,
    builder: (_) => _AccountPickerSheet(
      title: title,
      accounts: accounts,
      selectedId: selectedId,
      disabledId: disabledId,
    ),
  );
}

class _AccountPickerSheet extends StatelessWidget {
  const _AccountPickerSheet({
    required this.title,
    required this.accounts,
    required this.selectedId,
    this.disabledId,
  });

  final String title;
  final List<Account> accounts;
  final String? selectedId;
  final String? disabledId;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: KText.sectionTitle.copyWith(color: p.ink),
                ),
              ),
              const SizedBox(height: KSpace.md),
              for (var i = 0; i < accounts.length; i++)
                Builder(
                  builder: (_) {
                    final account = accounts[i];
                    final isSelected = account.id == selectedId;
                    final isDisabled = account.id == disabledId;
                    return Semantics(
                      button: true,
                      enabled: !isDisabled,
                      selected: isSelected,
                      label: account.name,
                      excludeSemantics: true,
                      child: KInteractiveSurface(
                        onTap: isDisabled
                            ? null
                            : () => Navigator.of(context).pop(account.id),
                        minWidth: KSize.touchMin,
                        minHeight: KSize.input,
                        builder: (context, state) => KGlassControlSurface(
                          borderRadius: BorderRadius.circular(KRadius.input),
                          variant: isDisabled
                              ? KGlassControlVariant.disabled
                              : (isSelected
                                    ? KGlassControlVariant.selected
                                    : KGlassControlVariant.subtle),
                          pressed: state.pressed,
                          focused: state.focused,
                          strongRing: isSelected,
                          padding: const EdgeInsets.symmetric(
                            horizontal: KSpace.sm,
                            vertical: KSpace.md,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: KSize.input - KSpace.xl,
                            ),
                            child: Row(
                              children: [
                                KCategoryTile(
                                  iconName: account.kind == AccountKind.cash
                                      ? 'wallet'
                                      : 'bank',
                                  size: KSize.iconCircle,
                                  selected: isSelected,
                                  disabled: isDisabled,
                                ),
                                const SizedBox(width: KSpace.md),
                                Expanded(
                                  child: Text(
                                    account.name,
                                    style: KText.input.copyWith(
                                      color: isDisabled
                                          ? p.textSecondary
                                          : p.ink,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  KIcon('check', size: KSpace.xl, color: p.ink),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
