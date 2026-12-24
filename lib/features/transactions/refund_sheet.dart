import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/storage_error.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Add/Edit refund modal sheet for [originalExpense].
Future<void> showRefundSheet(
  BuildContext context, {
  required Transaction originalExpense,
  required List<Transaction> existingRefunds,
  Transaction? editingRefund,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final txRepo = container.read(transactionRepositoryProvider);
  final accounts =
      container.read(accountsStreamProvider).asData?.value ?? const <Account>[];
  final allAccounts =
      container.read(allAccountsStreamProvider).asData?.value ?? accounts;
  final today = container.read(clockProvider).today();

  final otherConfirmedPaise = existingRefunds
      .where((r) => !r.isDeleted && r.isConfirmed && r.id != editingRefund?.id)
      .fold<int>(0, (s, r) => s + r.amount.paise);
  final maxRefundablePaise = originalExpense.amount.paise - otherConfirmedPaise;

  final saved = await showKoshyaSheet<Transaction>(
    context,
    builder: (_) => _RefundSheet(
      txRepo: txRepo,
      originalExpense: originalExpense,
      editingRefund: editingRefund,
      maxRefundablePaise: maxRefundablePaise,
      activeAccounts: accounts,
      allAccounts: allAccounts,
      today: today,
    ),
  );
  if (saved == null || !context.mounted) return;
  if (editingRefund != null) {
    KToast.show(context, message: 'Saved refund');
  } else {
    KToast.show(
      context,
      message: 'Added refund ${saved.amount.format()}',
      undoLabel: 'Undo',
      onUndo: () {
        unawaited(txRepo.softDelete(saved.id));
      },
    );
  }
}

class _RefundSheet extends StatefulWidget {
  const _RefundSheet({
    required this.txRepo,
    required this.originalExpense,
    required this.maxRefundablePaise,
    required this.activeAccounts,
    required this.allAccounts,
    required this.today,
    this.editingRefund,
  });

  final TransactionRepository txRepo;
  final Transaction originalExpense;
  final Transaction? editingRefund;
  final int maxRefundablePaise;
  final List<Account> activeAccounts;
  final List<Account> allAccounts;
  final LocalDate today;

  @override
  State<_RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState extends State<_RefundSheet> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late LocalDate _date;
  String? _accountId;
  String? _error;
  bool _busy = false;

  bool get _isEditing => widget.editingRefund != null;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingRefund;
    final initialPaise = edit?.amount.paise ?? widget.maxRefundablePaise;
    _amountController = TextEditingController(
      text: formatAmountInputFromPaise(initialPaise),
    );
    _noteController = TextEditingController(text: edit?.note ?? '');

    final expenseDate = widget.originalExpense.occurredOn;
    if (edit != null) {
      _date = edit.occurredOn;
    } else {
      _date = widget.today < expenseDate ? expenseDate : widget.today;
    }

    if (edit != null) {
      _accountId = edit.accountId;
    } else if (widget.activeAccounts.any(
      (a) => a.id == widget.originalExpense.accountId,
    )) {
      _accountId = widget.originalExpense.accountId;
    } else {
      _accountId = widget.activeAccounts.firstOrNull?.id;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final minDate = widget.originalExpense.occurredOn;
    final maxDate = widget.today < minDate ? minDate : widget.today;
    final safeInitial = _date < minDate
        ? minDate
        : (_date > maxDate ? maxDate : _date);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(
        safeInitial.year,
        safeInitial.month,
        safeInitial.day,
      ),
      firstDate: DateTime(minDate.year, minDate.month, minDate.day),
      lastDate: DateTime(maxDate.year, maxDate.month, maxDate.day),
      helpText: 'Refund date',
    );
    if (picked != null && mounted) {
      setState(() {
        _date = LocalDate(picked.year, picked.month, picked.day);
        _error = null;
      });
    }
  }

  Future<void> _pickAccountFromList(String title, List<Account> choices) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final pickedId = await showKoshyaSheet<String>(
      context,
      builder: (_) => _RefundAccountPickerSheet(
        title: title,
        accounts: choices,
        selectedId: _accountId,
      ),
    );
    if (pickedId != null && mounted) {
      setState(() {
        _accountId = pickedId;
        _error = null;
      });
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    final parsed = Money.parse(_amountController.text);
    if (parsed is MoneyParseFailure) {
      setState(() => _error = parsed.message);
      return;
    }
    final amount = (parsed as MoneyParseSuccess).value;
    if (amount.paise <= 0) {
      setState(() => _error = 'Enter a refund amount greater than zero.');
      return;
    }
    if (amount.paise > widget.maxRefundablePaise) {
      setState(
        () => _error =
            'Refund cannot exceed ${Money.fromPaise(widget.maxRefundablePaise).format()}.',
      );
      return;
    }
    if (_date < widget.originalExpense.occurredOn) {
      setState(
        () =>
            _error = 'Refund date cannot be before the original expense date.',
      );
      return;
    }
    final accountId = _accountId;
    if (accountId == null) {
      setState(() => _error = 'Select a receiving account.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final edit = widget.editingRefund;
    final draft = TransactionDraft(
      id: edit?.id,
      type: TransactionType.refund,
      status: edit?.status ?? TransactionStatus.confirmed,
      amount: amount,
      occurredOn: _date,
      occurredTime: edit?.occurredTime,
      accountId: accountId,
      refundOfId: widget.originalExpense.id,
      note: _noteController.text.trim(),
      source: edit?.source ?? TransactionSource.manual,
    );
    final SaveTransactionResult res;
    try {
      res = await widget.txRepo.saveTransaction(draft);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = describeStorageWriteError(
          error,
          fallback: 'Could not save refund. Your entry is still here.',
        );
      });
      return;
    }
    if (!mounted) return;
    if (res case SaveTransactionFailure(:final message)) {
      setState(() {
        _busy = false;
        _error = message;
      });
      return;
    }
    Navigator.of(context).pop((res as SaveTransactionSuccess).transaction);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final allById = {for (final a in widget.allAccounts) a.id: a};
    final cashList = widget.activeAccounts
        .where((a) => a.kind == AccountKind.cash)
        .toList(growable: false);
    final upiList = widget.activeAccounts
        .where((a) => a.kind == AccountKind.upi)
        .toList(growable: false);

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
                    _isEditing ? 'Edit refund' : 'Add refund',
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
                const SizedBox(height: KSpace.xs),
                Text(
                  'Max refundable: ${Money.fromPaise(widget.maxRefundablePaise).format()} · reduces Spent under original category',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.lg),
                KTextField(
                  label: 'Refund amount',
                  hintText: '0',
                  controller: _amountController,
                  numeric: true,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: KSpace.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      KChip(
                        label: formatRelativeDateChip(_date, widget.today),
                        leadingIcon: const ExcludeSemantics(
                          child: KIcon('calendar', size: KSpace.lg),
                        ),
                        onPressed: _busy ? null : () => unawaited(_pickDate()),
                      ),
                      for (final group in [
                        (kind: AccountKind.cash, label: 'Cash', list: cashList),
                        (kind: AccountKind.upi, label: 'UPI', list: upiList),
                      ])
                        if (group.list.isNotEmpty) ...[
                          const SizedBox(width: KSpace.sm),
                          Builder(
                            builder: (_) {
                              final selAcc = allById[_accountId];
                              final isSelKind = selAcc?.kind == group.kind;
                              final multi = group.list.length > 1;
                              final chipLabel = isSelKind
                                  ? selAcc!.name
                                  : (multi
                                        ? group.label
                                        : group.list.first.name);
                              return KChip(
                                label: chipLabel,
                                variant: isSelKind
                                    ? KChipVariant.selected
                                    : KChipVariant.standard,
                                leadingIcon: multi
                                    ? const ExcludeSemantics(
                                        child: KIcon('down', size: KSpace.lg),
                                      )
                                    : null,
                                onPressed: _busy
                                    ? null
                                    : () {
                                        if (multi) {
                                          unawaited(
                                            _pickAccountFromList(
                                              'Receiving ${group.label} account',
                                              group.list,
                                            ),
                                          );
                                        } else {
                                          setState(() {
                                            _accountId = group.list.first.id;
                                            _error = null;
                                          });
                                        }
                                      },
                              );
                            },
                          ),
                        ],
                    ],
                  ),
                ),
                const SizedBox(height: KSpace.md),
                KTextField(
                  label: 'Note (optional)',
                  hintText: 'e.g. Partial return',
                  controller: _noteController,
                  enabled: !_busy,
                  errorText: _error,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => unawaited(_save()),
                ),
                const SizedBox(height: KSpace.xl),
                KButton(
                  label: _busy ? 'Saving...' : 'Save refund',
                  fullWidth: true,
                  onPressed: _busy ? null : () => unawaited(_save()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RefundAccountPickerSheet extends StatelessWidget {
  const _RefundAccountPickerSheet({
    required this.title,
    required this.accounts,
    required this.selectedId,
  });

  final String title;
  final List<Account> accounts;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KSheet(
      onClose: () => Navigator.of(context).pop(),
      child: SafeArea(
        top: false,
        child: Padding(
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
                Semantics(
                  button: true,
                  selected: accounts[i].id == selectedId,
                  label: accounts[i].name,
                  excludeSemantics: true,
                  child: KInteractiveSurface(
                    onTap: () => Navigator.of(context).pop(accounts[i].id),
                    minWidth: KSize.touchMin,
                    minHeight: KSize.input,
                    builder: (context, state) {
                      final isSelected = accounts[i].id == selectedId;
                      return KGlassControlSurface(
                        borderRadius: BorderRadius.circular(KRadius.input),
                        variant: isSelected
                            ? KGlassControlVariant.selected
                            : KGlassControlVariant.subtle,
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
                                iconName: accounts[i].kind == AccountKind.cash
                                    ? 'wallet'
                                    : 'bank',
                                size: KSize.iconCircle,
                                selected: isSelected,
                              ),
                              const SizedBox(width: KSpace.md),
                              Expanded(
                                child: Text(
                                  accounts[i].name,
                                  style: KText.input.copyWith(color: p.ink),
                                ),
                              ),
                              if (isSelected)
                                KIcon('check', size: KSpace.xl, color: p.ink),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
