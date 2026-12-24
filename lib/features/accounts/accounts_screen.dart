import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/account_balances.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Accounts screen (More → Accounts) using Koshya's v5 flat editorial layout.
class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.more.routePath);
    }
  }

  Future<void> _openAddSheet(BuildContext context, WidgetRef ref) async {
    final created = await showKoshyaSheet<Account>(
      context,
      builder: (_) => _AccountEditorSheet(
        accountRepo: ref.read(accountRepositoryProvider),
        activeCount: ref.read(accountsOverviewProvider).active.length,
      ),
    );
    if (created != null && context.mounted) {
      KToast.show(context, message: 'Added ${created.name}');
    }
  }

  Future<void> _openEditSheet(
    BuildContext context,
    WidgetRef ref,
    AccountBalance item,
    int activeCount,
  ) async {
    final message = await showKoshyaSheet<String>(
      context,
      builder: (_) => _AccountEditorSheet(
        accountRepo: ref.read(accountRepositoryProvider),
        existing: item,
        activeCount: activeCount,
      ),
    );
    if (message != null && context.mounted) {
      KToast.show(context, message: message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final overview = ref.watch(accountsOverviewProvider);
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;
    final total = overview.totalActiveBalance;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(
            title: 'Accounts',
            onBack: () => _goBack(context),
            trailing: Semantics(
              button: true,
              label: 'Add account',
              excludeSemantics: true,
              child: KInteractiveSurface(
                onTap: () => unawaited(_openAddSheet(context, ref)),
                minWidth: KSize.touchMin,
                minHeight: KSize.touchMin,
                borderRadius: BorderRadius.circular(KRadius.pill),
                builder: (context, state) => SizedBox(
                  width: KSize.touchMin,
                  height: KSize.touchMin,
                  child: KGlassControlSurface(
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    pressed: state.pressed,
                    focused: state.focused,
                    child: Center(
                      child: KIcon('plus', size: KSpace.xl, color: p.ink),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: KSpace.xxl),
          Text(
            'Total balance',
            style: KText.secondary.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: KSpace.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: KAmountText(
                amount: total.format(),
                tone: total.isNegative
                    ? KAmountTone.spent
                    : KAmountTone.transfer,
                colorOverride: total.isNegative ? p.destructive : p.ink,
                style: KAmountStyle.addHero,
                textAlign: TextAlign.left,
                animateChanges: false,
              ),
            ),
          ),
          const SizedBox(height: KSpace.xs),
          Text(
            'Opening balances plus income, refunds, and transfers minus expenses.',
            style: KText.secondary.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: KSpace.xxl),
          Semantics(
            header: true,
            child: Text(
              'Active accounts',
              style: KText.dateHeader.copyWith(color: p.textSecondary),
            ),
          ),
          const SizedBox(height: KSpace.sm),
          if (overview.active.isEmpty)
            const KEmptyState(
              icon: KIcon('bank', size: KSpace.xxl),
              title: 'No active accounts',
              message: 'Add a Cash or UPI account to track balances.',
            )
          else
            KGlassControlSurface(
              borderRadius: BorderRadius.circular(KRadius.card),
              padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < overview.active.length; i++)
                    _AccountRow(
                      item: overview.active[i],
                      showDivider: i < overview.active.length - 1,
                      onTap: () => unawaited(
                        _openEditSheet(
                          context,
                          ref,
                          overview.active[i],
                          overview.active.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (overview.archived.isNotEmpty) ...[
            const SizedBox(height: KSpace.xxl),
            Semantics(
              header: true,
              child: Text(
                'Archived',
                style: KText.dateHeader.copyWith(color: p.textSecondary),
              ),
            ),
            const SizedBox(height: KSpace.sm),
            KGlassControlSurface(
              borderRadius: BorderRadius.circular(KRadius.card),
              padding: const EdgeInsets.symmetric(horizontal: KSpace.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < overview.archived.length; i++)
                    _AccountRow(
                      item: overview.archived[i],
                      showDivider: i < overview.archived.length - 1,
                      archived: true,
                      onTap: () => unawaited(
                        _openEditSheet(
                          context,
                          ref,
                          overview.archived[i],
                          overview.active.length,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: KSpace.xxl),
          KButton(
            label: 'Add account',
            variant: KButtonVariant.primary,
            leadingIcon: const KIcon('plus', size: KSpace.lg),
            fullWidth: true,
            onPressed: () => unawaited(_openAddSheet(context, ref)),
          ),
        ],
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.item,
    required this.showDivider,
    required this.onTap,
    this.archived = false,
  });

  final AccountBalance item;
  final bool showDivider;
  final VoidCallback onTap;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final account = item.account;
    final kindLabel = account.kind == AccountKind.cash ? 'Cash' : 'UPI';
    final balanceText = item.balance.format();
    final isLargeText = MediaQuery.textScalerOf(context).scale(1.0) > 1.3;

    final body = Semantics(
      button: true,
      label:
          '${account.name}, $kindLabel${archived ? ', archived' : ''}, balance $balanceText',
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onTap,
        minWidth: KSize.touchMin,
        minHeight: KSize.input,
        borderRadius: BorderRadius.circular(KRadius.input),
        builder: (context, state) {
          final balanceColor = archived
              ? p.textSecondary
              : (item.balance.isNegative ? p.destructive : p.ink);
          return Container(
            constraints: const BoxConstraints(minHeight: KSize.input),
            padding: const EdgeInsets.symmetric(vertical: KSpace.md),
            decoration: BoxDecoration(
              color: state.pressed ? p.liftPressed : KColors.transparent,
              borderRadius: BorderRadius.circular(KRadius.input),
              border: state.focused
                  ? Border.all(color: p.ink, width: KStroke.focus)
                  : null,
            ),
            child: Row(
              children: [
                KCategoryTile(
                  iconName: account.kind == AccountKind.cash
                      ? 'wallet'
                      : 'bank',
                  size: KSize.txTile,
                  isMuted: archived,
                ),
                const SizedBox(width: KSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        style: KText.rowTitle.copyWith(
                          color: archived ? p.textSecondary : p.ink,
                        ),
                      ),
                      Text(
                        archived ? '$kindLabel · Archived' : kindLabel,
                        style: KText.secondary.copyWith(color: p.textSecondary),
                      ),
                      if (isLargeText) ...[
                        const SizedBox(height: KSpace.xs),
                        Text(
                          balanceText,
                          style: KText.rowAmount.copyWith(color: balanceColor),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isLargeText) ...[
                  const SizedBox(width: KSpace.sm),
                  Text(
                    balanceText,
                    maxLines: 1,
                    softWrap: false,
                    style: KText.rowAmount.copyWith(color: balanceColor),
                  ),
                ],
                const SizedBox(width: KSpace.xs),
                KIcon(
                  'right',
                  size: KGlassMetrics.searchIconSize,
                  color: p.textSecondary,
                ),
              ],
            ),
          );
        },
      ),
    );

    if (!showDivider) return body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        body,
        Divider(
          height: KStroke.thin,
          thickness: KStroke.thin,
          color: p.hairline,
        ),
      ],
    );
  }
}

class _AccountEditorSheet extends StatefulWidget {
  const _AccountEditorSheet({
    required this.accountRepo,
    required this.activeCount,
    this.existing,
  });

  final AccountRepository accountRepo;
  final int activeCount;
  final AccountBalance? existing;

  @override
  State<_AccountEditorSheet> createState() => _AccountEditorSheetState();
}

class _AccountEditorSheetState extends State<_AccountEditorSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _openingController;
  late AccountKind _kind;
  String? _error;
  bool _busy = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing?.account;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _openingController = TextEditingController(
      text: existing == null || existing.openingBalance.isZero
          ? ''
          : existing.openingBalance
                .format(includeRupeeSymbol: false)
                .replaceAll(',', ''),
    );
    _kind = existing?.kind ?? AccountKind.cash;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter an account name.');
      return;
    }
    final parsed = parseOpeningBalanceInput(_openingController.text);
    if (parsed is MoneyParseFailure) {
      setState(() => _error = parsed.message);
      return;
    }
    final opening = (parsed as MoneyParseSuccess).value;

    setState(() {
      _busy = true;
      _error = null;
    });
    final AccountActionResult res;
    try {
      if (_isEditing) {
        res = await widget.accountRepo.updateAccount(
          id: widget.existing!.account.id,
          name: name,
          openingBalance: opening,
        );
      } else {
        res = await widget.accountRepo.createAccount(
          name: name,
          kind: _kind,
          openingBalance: opening,
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not save account. Your details are still here.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res case AccountActionFailure(:final message)) {
      setState(() {
        _busy = false;
        _error = message;
      });
      return;
    }
    if (_isEditing) {
      Navigator.of(context).pop('Saved $name');
    } else {
      Navigator.of(context).pop((res as AccountActionSuccess).account);
    }
  }

  Future<void> _toggleArchive() async {
    final existing = widget.existing?.account;
    if (existing == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final AccountActionResult res;
    try {
      res = existing.isArchived
          ? await widget.accountRepo.unarchiveAccount(existing.id)
          : await widget.accountRepo.archiveAccount(existing.id);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not update account. Nothing was changed.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res case AccountActionFailure(:final message)) {
      setState(() {
        _busy = false;
        _error = message;
      });
      return;
    }
    Navigator.of(context).pop(
      existing.isArchived
          ? 'Restored ${existing.name}'
          : 'Archived ${existing.name}',
    );
  }

  Future<void> _deleteUnused() async {
    final existing = widget.existing?.account;
    if (existing == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final AccountActionResult res;
    try {
      res = await widget.accountRepo.deleteAccountIfUnused(existing.id);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not delete account. Nothing was changed.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res case AccountActionFailure(:final message)) {
      setState(() {
        _busy = false;
        _error = message;
      });
      return;
    }
    Navigator.of(context).pop('Deleted ${existing.name}');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final existing = widget.existing;
    final isArchived = existing?.account.isArchived ?? false;
    final isLastActive = !isArchived && widget.activeCount <= 1;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return KSheet(
      onClose: () {
        if (!_busy) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.xs,
            KSpace.xl,
            KSpace.xxl + viewInsetsBottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _isEditing ? 'Edit account' : 'Add account',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.lg),
                if (!_isEditing) ...[
                  KSegmentedControl<AccountKind>(
                    options: const [
                      KSegmentOption(value: AccountKind.cash, label: 'Cash'),
                      KSegmentOption(value: AccountKind.upi, label: 'UPI'),
                    ],
                    selectedValue: _kind,
                    onChanged: _busy
                        ? null
                        : (next) => setState(() => _kind = next),
                  ),
                  const SizedBox(height: KSpace.lg),
                ] else ...[
                  Text(
                    'Type: ${existing!.account.kind == AccountKind.cash ? 'Cash' : 'UPI'}',
                    style: KText.secondary.copyWith(color: p.textSecondary),
                  ),
                  const SizedBox(height: KSpace.md),
                ],
                KTextField(
                  label: 'Account name',
                  hintText: _kind == AccountKind.cash
                      ? 'e.g. Wallet Cash'
                      : 'e.g. HDFC UPI',
                  controller: _nameController,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: KSpace.md),
                KTextField(
                  label: 'Opening balance',
                  hintText: '0 (use − for negative)',
                  controller: _openingController,
                  enabled: !_busy,
                  errorText: _error,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => unawaited(_save()),
                ),
                const SizedBox(height: KSpace.xl),
                KButton(
                  label: _busy ? 'Saving...' : 'Save',
                  fullWidth: true,
                  onPressed: _busy ? null : () => unawaited(_save()),
                ),
                if (_isEditing) ...[
                  const SizedBox(height: KSpace.md),
                  KButton(
                    label: isArchived ? 'Restore account' : 'Archive account',
                    variant: KButtonVariant.secondary,
                    fullWidth: true,
                    disabledReason: isLastActive
                        ? 'Keep at least one active account'
                        : null,
                    onPressed: _busy || isLastActive
                        ? null
                        : () => unawaited(_toggleArchive()),
                  ),
                  if (existing!.canDelete && !isLastActive) ...[
                    const SizedBox(height: KSpace.sm),
                    KButton(
                      label: 'Delete unused account',
                      variant: KButtonVariant.destructive,
                      fullWidth: true,
                      onPressed: _busy
                          ? null
                          : () => unawaited(_deleteUnused()),
                    ),
                  ] else if (!existing.canDelete) ...[
                    const SizedBox(height: KSpace.sm),
                    Text(
                      'This account has ${existing.transactionCount} record${existing.transactionCount == 1 ? '' : 's'} and can only be archived.',
                      style: KText.caption.copyWith(color: p.textSecondary),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
