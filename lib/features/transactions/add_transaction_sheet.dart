import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/features/transactions/add_transaction_controller.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Result returned when the Add transaction sheet commits a record.
class AddTransactionSheetResult {
  const AddTransactionSheetResult({
    required this.transaction,
    required this.kind,
  });

  final Transaction transaction;
  final AddTransactionKind kind;
}

/// Opens the Add transaction modal bottom sheet and handles the post-save
/// Undo toast and focus restoration.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  FocusNode? returnFocusTo,
}) async {
  final txRepo = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(transactionRepositoryProvider);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  final result = await showModalBottomSheet<AddTransactionSheetResult>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: KColors.surface,
    barrierColor: KColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.sheet)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
      reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
      curve: reduceMotion ? Curves.linear : KMotion.enter,
      reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
    ),
    builder: (sheetContext) => const _AddTransactionSheetBody(),
  );

  if (returnFocusTo != null && returnFocusTo.canRequestFocus) {
    returnFocusTo.requestFocus();
  }

  if (result != null && context.mounted) {
    final amountLabel = result.transaction.amount.format();
    KToast.show(
      context,
      message: 'Added $amountLabel · ${result.kind.label}',
      undoLabel: 'Undo',
      onUndo: () {
        unawaited(txRepo.softDelete(result.transaction.id));
      },
    );
  }
}

class _AddTransactionSheetBody extends ConsumerStatefulWidget {
  const _AddTransactionSheetBody();

  @override
  ConsumerState<_AddTransactionSheetBody> createState() =>
      _AddTransactionSheetBodyState();
}

class _AddTransactionSheetBodyState
    extends ConsumerState<_AddTransactionSheetBody>
    with SingleTickerProviderStateMixin {
  final FocusNode _closeFocusNode = FocusNode();
  final FocusNode _noteFocusNode = FocusNode();
  final TextEditingController _noteController = TextEditingController();
  late final AnimationController _keypadController;
  late final Animation<double> _keypadFactor;

  bool _allowForcePop = false;
  bool _isConfirmingDiscard = false;
  bool _noteFocused = false;
  bool _keypadCollapsed = false;

  @override
  void initState() {
    super.initState();
    _keypadController = AnimationController(
      vsync: this,
      value: 1.0,
      duration: KMotion.baseIn,
      reverseDuration: KMotion.baseOut,
    );
    _keypadFactor = CurvedAnimation(
      parent: _keypadController,
      curve: KMotion.enter,
      reverseCurve: KMotion.exit,
    );
    _noteFocusNode.addListener(_handleNoteFocusChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _closeFocusNode.canRequestFocus) {
        _closeFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _noteFocusNode.removeListener(_handleNoteFocusChange);
    _noteFocusNode.dispose();
    _closeFocusNode.dispose();
    _noteController.dispose();
    _keypadController.dispose();
    super.dispose();
  }

  void _handleNoteFocusChange() {
    if (!mounted) return;
    setState(() {
      _noteFocused = _noteFocusNode.hasFocus;
    });
  }

  void _syncKeypadCollapse({
    required bool shouldCollapse,
    required bool reduceMotion,
  }) {
    final targetDuration = reduceMotion ? KMotion.reduceMotion : KMotion.baseIn;
    final targetReverse = reduceMotion ? KMotion.reduceMotion : KMotion.baseOut;
    if (_keypadController.duration != targetDuration) {
      _keypadController.duration = targetDuration;
    }
    if (_keypadController.reverseDuration != targetReverse) {
      _keypadController.reverseDuration = targetReverse;
    }

    if (shouldCollapse == _keypadCollapsed) return;
    _keypadCollapsed = shouldCollapse;

    if (reduceMotion) {
      _keypadController.value = shouldCollapse ? 0.0 : 1.0;
    } else if (shouldCollapse) {
      unawaited(_keypadController.reverse());
    } else {
      unawaited(_keypadController.forward());
    }
  }

  Future<void> _pickDate(AddTransactionState state) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final controller = ref.read(addTransactionControllerProvider.notifier);
    final logic = controller.logic;
    final today = logic.today;
    final minDate = logic.minDate;

    final initial = DateTime(
      state.occurredOn.year,
      state.occurredOn.month,
      state.occurredOn.day,
    );
    final first = DateTime(minDate.year, minDate.month, minDate.day);
    final last = DateTime(today.year, today.month, today.day);
    final safeInitial = initial.isAfter(last)
        ? last
        : (initial.isBefore(first) ? first : initial);

    final picked = await showDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: first,
      lastDate: last,
      helpText: 'Select date',
    );
    if (picked != null && mounted) {
      controller.setDate(LocalDate(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _handleSave() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final controller = ref.read(addTransactionControllerProvider.notifier);
    final kind = ref.read(addTransactionControllerProvider).kind;
    final result = await controller.save();
    if (!mounted) return;
    if (result is SaveTransactionSuccess) {
      _allowForcePop = true;
      Navigator.of(context).pop(
        AddTransactionSheetResult(transaction: result.transaction, kind: kind),
      );
    }
  }

  Future<void> _attemptDismiss(AddTransactionState state) async {
    if (_isConfirmingDiscard) return;
    if (state.isSaving) return;

    if (!state.hasUnsavedChanges) {
      _allowForcePop = true;
      Navigator.of(context).pop();
      return;
    }

    _isConfirmingDiscard = true;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final shouldDiscard = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: KColors.surface,
      barrierColor: KColors.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
        reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
        curve: reduceMotion ? Curves.linear : KMotion.enter,
        reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
      ),
      builder: (_) => const _DiscardEntrySheet(),
    );
    _isConfirmingDiscard = false;

    if (shouldDiscard == true && mounted) {
      _allowForcePop = true;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addTransactionControllerProvider);
    final controller = ref.read(addTransactionControllerProvider.notifier);
    final accountsAsync = ref.watch(accountsStreamProvider);
    final accounts = accountsAsync.asData?.value ?? const <Account>[];
    final sortedAccounts = _sortCashFirst(accounts);

    final media = MediaQuery.of(context);
    final reduceMotion = media.disableAnimations;
    final keyboardInset = media.viewInsets.bottom;
    final shouldCollapseKeypad = _noteFocused || keyboardInset > 0;
    _syncKeypadCollapse(
      shouldCollapse: shouldCollapseKeypad,
      reduceMotion: reduceMotion,
    );

    final maxSheetHeight = media.size.height * 0.94;
    final canPopWithoutPrompt =
        _allowForcePop || (!state.hasUnsavedChanges && !state.isSaving);

    return PopScope<AddTransactionSheetResult>(
      canPop: canPopWithoutPrompt,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_attemptDismiss(state));
        }
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              KSpace.xl,
              KSpace.md,
              KSpace.xl,
              KSpace.lg + keyboardInset,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Drag handle
                const _SheetDragHandle(),
                const SizedBox(height: KSpace.sm),

                // 2. Title & close (pinned above scrollable body)
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Add transaction',
                          style: KText.sectionTitle.copyWith(
                            color: KColors.ink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: KSpace.sm),
                    Focus(
                      focusNode: _closeFocusNode,
                      child: Semantics(
                        button: true,
                        label: 'Close',
                        excludeSemantics: true,
                        child: KInteractiveSurface(
                          onTap: () => unawaited(_attemptDismiss(state)),
                          minWidth: KSize.touchMin,
                          minHeight: KSize.touchMin,
                          borderRadius: BorderRadius.circular(KRadius.pill),
                          builder: (context, interactive) {
                            final bg = interactive.pressed
                                ? KColors.silver
                                : KColors.surfaceMuted;
                            return TweenAnimationBuilder<Color?>(
                              tween: ColorTween(end: bg),
                              duration: interactive.duration,
                              curve: interactive.curve,
                              builder: (context, animatedBg, _) {
                                return Container(
                                  width: KSize.touchMin,
                                  height: KSize.touchMin,
                                  decoration: BoxDecoration(
                                    color: animatedBg ?? bg,
                                    borderRadius: BorderRadius.circular(
                                      KRadius.pill,
                                    ),
                                    border: interactive.focused
                                        ? Border.all(
                                            color: KColors.ink,
                                            width: KStroke.focus,
                                          )
                                        : null,
                                  ),
                                  alignment: Alignment.center,
                                  child: const ExcludeSemantics(
                                    child: Icon(
                                      LucideIcons300.x,
                                      size: KSpace.xl,
                                      color: KColors.ink,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: KSpace.md),

                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 3. Segmented control (Spent / Received only in Phase 2 Step 1)
                        KSegmentedControl<AddTransactionKind>(
                          options: const [
                            KSegmentOption(
                              value: AddTransactionKind.spent,
                              label: 'Spent',
                            ),
                            KSegmentOption(
                              value: AddTransactionKind.received,
                              label: 'Received',
                            ),
                          ],
                          selectedValue: state.kind,
                          onChanged: state.isSaving ? null : controller.setKind,
                        ),
                        const SizedBox(height: KSpace.md),

                        // 4. Amount in hero style (instant update, no count-up)
                        Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: KAmountText(
                              amount: state.formattedAmount,
                              style: KAmountStyle.hero,
                              tone: state.kind == AddTransactionKind.spent
                                  ? KAmountTone.spent
                                  : KAmountTone.received,
                              textAlign: TextAlign.center,
                              animateChanges: false,
                            ),
                          ),
                        ),
                        const SizedBox(height: KSpace.md),

                        // 5. Date and account chips
                        Wrap(
                          spacing: KSpace.sm,
                          runSpacing: KSpace.sm,
                          children: [
                            KChip(
                              label: formatRelativeDateChip(
                                state.occurredOn,
                                controller.logic.today,
                              ),
                              leadingIcon: const ExcludeSemantics(
                                child: Icon(
                                  LucideIcons300.calendar,
                                  size: KSpace.lg,
                                ),
                              ),
                              onPressed: state.isSaving
                                  ? null
                                  : () => unawaited(_pickDate(state)),
                            ),
                            for (final account in sortedAccounts)
                              KChip(
                                label: account.name,
                                variant: state.selectedAccountId == account.id
                                    ? KChipVariant.selected
                                    : KChipVariant.standard,
                                leadingIcon: ExcludeSemantics(
                                  child: Icon(
                                    account.kind == AccountKind.cash
                                        ? LucideIcons300.banknote
                                        : LucideIcons300.smartphone,
                                    size: KSpace.lg,
                                  ),
                                ),
                                onPressed: state.isSaving
                                    ? null
                                    : () =>
                                          controller.selectAccount(account.id),
                              ),
                          ],
                        ),
                        const SizedBox(height: KSpace.md),

                        // 6. Description field
                        KTextField(
                          label: 'Description',
                          hintText: 'Add a note (optional)',
                          controller: _noteController,
                          focusNode: _noteFocusNode,
                          enabled: !state.isSaving,
                          maxLines: 1,
                          maxLength: kMaxTransactionNoteLength,
                          textInputAction: TextInputAction.done,
                          onChanged: controller.setNote,
                          onSubmitted: (_) {
                            _noteFocusNode.unfocus();
                          },
                        ),

                        // Error banner (keeps entered input intact, guideline U4)
                        if (state.errorMessage != null) ...[
                          const SizedBox(height: KSpace.sm),
                          Semantics(
                            liveRegion: true,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const ExcludeSemantics(
                                  child: Icon(
                                    LucideIcons300.circleAlert,
                                    size: KSpace.lg,
                                    color: KColors.destructive,
                                  ),
                                ),
                                const SizedBox(width: KSpace.xs),
                                Expanded(
                                  child: Text(
                                    state.errorMessage!,
                                    style: KText.secondary.copyWith(
                                      color: KColors.destructive,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: KSpace.md),

                        // 7. Save button
                        KButton(
                          label: state.isSaving ? 'Saving...' : 'Save',
                          variant: KButtonVariant.primary,
                          fullWidth: true,
                          onPressed: state.canSave
                              ? () => unawaited(_handleSave())
                              : null,
                          disabledReason: state.canSave
                              ? null
                              : state.saveDisabledReason,
                        ),

                        // 8. Custom amount keypad (collapses when description keyboard opens)
                        AnimatedBuilder(
                          animation: _keypadFactor,
                          builder: (context, child) {
                            final v = _keypadFactor.value;
                            if (v == 0.0) {
                              return const SizedBox.shrink();
                            }
                            return IgnorePointer(
                              ignoring: _keypadCollapsed,
                              child: ExcludeSemantics(
                                excluding: _keypadCollapsed,
                                child: ClipRect(
                                  child: Align(
                                    alignment: Alignment.topCenter,
                                    heightFactor: v,
                                    child: FadeTransition(
                                      opacity: _keypadFactor,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          top: KSpace.md,
                                        ),
                                        child: child,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                          child: KAmountKeypad(
                            enabled: !state.isSaving,
                            onKeyPressed: controller.pressKey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Account> _sortCashFirst(List<Account> accounts) {
    final eligible = accounts
        .where(
          (a) =>
              !a.isArchived &&
              (a.kind == AccountKind.cash || a.kind == AccountKind.upi),
        )
        .toList();
    eligible.sort((a, b) {
      if (a.kind == b.kind) return a.name.compareTo(b.name);
      return a.kind == AccountKind.cash ? -1 : 1;
    });
    return eligible;
  }
}

class _DiscardEntrySheet extends StatelessWidget {
  const _DiscardEntrySheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          KSpace.xl,
          KSpace.md,
          KSpace.xl,
          KSpace.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SheetDragHandle(),
            const SizedBox(height: KSpace.lg),
            Semantics(
              header: true,
              child: Text(
                'Discard this entry?',
                style: KText.sectionTitle.copyWith(color: KColors.ink),
              ),
            ),
            const SizedBox(height: KSpace.sm),
            Text(
              'The amount or note you entered will not be saved.',
              style: KText.secondary.copyWith(color: KColors.textSecondary),
            ),
            const SizedBox(height: KSpace.xl),
            KButton(
              label: 'Discard',
              variant: KButtonVariant.destructive,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: KSpace.sm),
            KButton(
              label: 'Keep editing',
              variant: KButtonVariant.secondary,
              fullWidth: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetDragHandle extends StatelessWidget {
  const _SheetDragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: Container(
          width: KSize.handleWidth,
          height: KSize.handleHeight,
          decoration: BoxDecoration(
            color: KColors.silver,
            borderRadius: BorderRadius.circular(KRadius.pill),
          ),
        ),
      ),
    );
  }
}
