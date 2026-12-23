import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/add_transaction_controller.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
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

/// Opens the Add/Edit transaction modal bottom sheet and handles the post-save
/// toast and focus restoration.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  FocusNode? returnFocusTo,
  AddTransactionKind initialKind = AddTransactionKind.spent,
  Transaction? editingTransaction,
  Category? editingCategory,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final txRepo = container.read(transactionRepositoryProvider);
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final isEditing = editingTransaction != null;
  final seed = AddTransactionSeed(
    initialKind: isEditing
        ? switch (editingTransaction.type) {
            TransactionType.income => AddTransactionKind.received,
            TransactionType.transfer => AddTransactionKind.transfer,
            _ => AddTransactionKind.spent,
          }
        : initialKind,
    editingTransaction: editingTransaction,
    editingCategory: editingCategory,
  );

  final result = await showModalBottomSheet<AddTransactionSheetResult>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: KColors.transparent,
    barrierColor: context.kColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(KRadius.sheet)),
    ),
    sheetAnimationStyle: AnimationStyle(
      duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
      reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
      curve: reduceMotion ? Curves.linear : KMotion.apple,
      reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
    ),
    builder: (sheetContext) => ProviderScope(
      overrides: [
        addTransactionSeedProvider.overrideWithValue(seed),
        addTransactionControllerProvider.overrideWith(
          AddTransactionController.new,
        ),
      ],
      child: _AddTransactionSheetBody(
        initialNote: editingTransaction?.note ?? '',
      ),
    ),
  );

  if (returnFocusTo != null && returnFocusTo.canRequestFocus) {
    returnFocusTo.requestFocus();
  }

  if (result != null && context.mounted) {
    if (isEditing) {
      KToast.show(context, message: 'Saved');
    } else {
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
}

class _AddTransactionSheetBody extends ConsumerStatefulWidget {
  const _AddTransactionSheetBody({this.initialNote = ''});

  final String initialNote;

  @override
  ConsumerState<_AddTransactionSheetBody> createState() =>
      _AddTransactionSheetBodyState();
}

class _AddTransactionSheetBodyState
    extends ConsumerState<_AddTransactionSheetBody>
    with SingleTickerProviderStateMixin {
  static const int _maxQuickCategoryChips = 5;

  final FocusNode _closeFocusNode = FocusNode();
  final FocusNode _noteFocusNode = FocusNode();
  late final TextEditingController _noteController = TextEditingController(
    text: widget.initialNote,
  );
  late final AnimationController _keypadController;
  late final Animation<double> _keypadFactor;

  bool _allowForcePop = false;
  bool _isConfirmingDiscard = false;
  bool _noteFocused = false;
  bool _keypadCollapsed = false;
  bool _didInitKeypadState = false;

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
      if (!mounted) return;
      if (_closeFocusNode.canRequestFocus) {
        _closeFocusNode.requestFocus();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitKeypadState) {
      _didInitKeypadState = true;
      final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
      if (keyboardInset > 0) {
        _keypadCollapsed = true;
        _keypadController.value = 0.0;
      }
    }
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
    required bool keyboardOpen,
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

    if (keyboardOpen && shouldCollapse) {
      // Drop keypad immediately when the system keyboard claims vertical space
      // so frame 1 never overflows on short screens or 200% text scale.
      _keypadCollapsed = true;
      if (_keypadController.value != 0.0) {
        _keypadController.value = 0.0;
      }
      return;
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

  Future<void> _openNewCategorySheet(AddTransactionState state) async {
    final categoryKind = state.kind.categoryKind;
    if (categoryKind == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final suggester = ref.read(categorySuggesterProvider).asData?.value;

    final entered = await showCategoryNameSheet(
      context,
      title: 'New category',
      kind: categoryKind,
      existingCategories: categories,
      suggester: suggester,
    );
    if (entered != null && mounted) {
      ref
          .read(addTransactionControllerProvider.notifier)
          .applyCustomOrEditedNewCategory(entered);
    }
  }

  Future<void> _openEditSuggestedNameSheet(
    AddTransactionState state,
    NewCategorySuggestion suggestion,
  ) async {
    final categoryKind = state.kind.categoryKind;
    if (categoryKind == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final suggester = ref.read(categorySuggesterProvider).asData?.value;
    final initial = state.editedSuggestedNewName ?? suggestion.name;

    final entered = await showCategoryNameSheet(
      context,
      title: 'Edit category name',
      initialName: initial,
      kind: categoryKind,
      existingCategories: categories,
      suggester: suggester,
    );
    if (entered != null && mounted) {
      ref
          .read(addTransactionControllerProvider.notifier)
          .applyCustomOrEditedNewCategory(
            entered,
            iconKey: suggestion.iconKey,
            fromSuggestedEdit: true,
          );
    }
  }

  Future<void> _openAllCategoriesSheet(
    AddTransactionState state,
    List<Category> sameKindCategories,
  ) async {
    final categoryKind = state.kind.categoryKind;
    if (categoryKind == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final selectedId = switch (state.selectedCategory) {
      ExistingCategorySelected(:final categoryId) => categoryId,
      _ => null,
    };

    final choice = await showAllCategoriesPickerSheet(
      context,
      categories: sameKindCategories,
      selectedCategoryId: selectedId,
      kind: categoryKind,
    );
    if (choice == null || !mounted) return;
    final controller = ref.read(addTransactionControllerProvider.notifier);
    switch (choice) {
      case PickerAllCategoriesChoice():
        break;
      case PickerNoneChoice():
        controller.clearCategorySelection();
      case PickerCategoryChoice(:final category):
        controller.selectExistingCategory(category);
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
      backgroundColor: KColors.transparent,
      barrierColor: context.kColors.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
        reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
        curve: reduceMotion ? Curves.linear : KMotion.apple,
        reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
      ),
      builder: (_) => _DiscardEntrySheet(isEditing: state.isEditing),
    );
    _isConfirmingDiscard = false;

    if (shouldDiscard == true && mounted) {
      _allowForcePop = true;
      Navigator.of(context).pop();
    }
  }

  Future<void> _pickAccount({
    required String title,
    required List<Account> choices,
    required String? selectedId,
    required String? disabledId,
    required ValueChanged<String> onSelected,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final pickedId = await showKoshyaSheet<String>(
      context,
      builder: (_) => _AccountPickerSheet(
        title: title,
        accounts: choices,
        selectedId: selectedId,
        disabledId: disabledId,
      ),
    );
    if (pickedId != null && mounted) {
      onSelected(pickedId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addTransactionControllerProvider);
    final controller = ref.read(addTransactionControllerProvider.notifier);
    final accountsAsync = ref.watch(accountsStreamProvider);
    final allAccountsAsync = ref.watch(allAccountsStreamProvider);
    final categoryKind = state.kind.categoryKind;
    final usageList = categoryKind == null
        ? const <CategoryUsage>[]
        : (ref.watch(categoryUsageStreamProvider(categoryKind)).asData?.value ??
              const <CategoryUsage>[]);
    final allCategoriesAsync = ref.watch(categoriesStreamProvider);

    final accounts = accountsAsync.asData?.value ?? const <Account>[];
    final allAccounts = allAccountsAsync.asData?.value ?? accounts;
    final sortedAccounts = _sortCashFirst(accounts);
    final allAccountsById = {for (final a in allAccounts) a.id: a};
    final cashAccounts = sortedAccounts
        .where((a) => a.kind == AccountKind.cash)
        .toList(growable: false);
    final upiAccounts = sortedAccounts
        .where((a) => a.kind == AccountKind.upi)
        .toList(growable: false);

    final fallbackCategories = categoryKind == null
        ? const <Category>[]
        : (allCategoriesAsync.asData?.value ?? const <Category>[])
              .where((c) => !c.isArchived && c.kind == categoryKind)
              .toList(growable: false);
    final activeCategories = usageList.isNotEmpty
        ? usageList.map((u) => u.category).toList(growable: false)
        : fallbackCategories;

    final media = MediaQuery.of(context);
    final reduceMotion = media.disableAnimations;
    final keyboardInset = media.viewInsets.bottom;
    final keyboardOpen = keyboardInset > 0;
    final shouldCollapseKeypad = _noteFocused || keyboardOpen;
    _syncKeypadCollapse(
      shouldCollapse: shouldCollapseKeypad,
      keyboardOpen: keyboardOpen,
      reduceMotion: reduceMotion,
    );

    final maxSheetHeight = media.size.height * 0.94;
    final targetSheetHeight =
        media.size.height * KGlassMetrics.sheetHeightFraction;
    final verticalPadding =
        KGlassMetrics.handleBarHeight +
        KGlassMetrics.bottomHomePad +
        media.viewPadding.bottom;
    final baseAvailableHeight = maxSheetHeight - verticalPadding;
    final availableSheetHeight = baseAvailableHeight - keyboardInset;
    final textScale = media.textScaler.scale(1.0);
    // On short + large-text sheets (e.g. 320x640 at 2.0x), fall back to the
    // compact order (form fields before keypad, keypad inside scroll view) so
    // the chips/description/category stay reachable above Save without overflow.
    final useCompactOrder =
        baseAvailableHeight < 560 ||
        (textScale > 1.5 && baseAvailableHeight < 660);
    // On very short viewports (e.g. 320x640 with keyboard open), let the title
    // row scroll with the form so the user still has room above Save.
    final scrollHeaderWithForm = availableSheetHeight < 420;
    final canPopWithoutPrompt =
        _allowForcePop || (!state.hasUnsavedChanges && !state.isSaving);

    final bottomPad = keyboardOpen
        ? KSpace.lg + keyboardInset
        : math.max(
            KGlassMetrics.bottomHomePad,
            media.viewPadding.bottom + KSpace.md,
          );

    final headerRow = Padding(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
      child: SizedBox(
        height: KSize.txTile,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  state.isEditing ? 'Edit transaction' : 'Add transaction',
                  style: KText.sectionTitle.copyWith(
                    color: context.kColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(width: KSpace.sm),
            SizedBox(
              width: KSize.txTile,
              height: KSize.txTile,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: -(KSize.touchMin - KSize.txTile) / 2,
                    top: -(KSize.touchMin - KSize.txTile) / 2,
                    width: KSize.touchMin,
                    height: KSize.touchMin,
                    child: Focus(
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
                                ? context.kColors.silver
                                : context.kColors.surfaceMuted;
                            return TweenAnimationBuilder<Color?>(
                              tween: ColorTween(end: bg),
                              duration: interactive.duration,
                              curve: interactive.curve,
                              builder: (context, animatedBg, _) {
                                return Center(
                                  child: Container(
                                    width: KSize.txTile,
                                    height: KSize.txTile,
                                    decoration: BoxDecoration(
                                      color: animatedBg ?? bg,
                                      borderRadius: BorderRadius.circular(
                                        KRadius.pill,
                                      ),
                                      border: interactive.focused
                                          ? Border.all(
                                              color: context.kColors.ink,
                                              width: KStroke.focus,
                                            )
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: ExcludeSemantics(
                                      child: KIcon(
                                        'x',
                                        size: KSpace.xl,
                                        color: context.kColors.ink,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final keypadWidget = AnimatedBuilder(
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
                    padding: useCompactOrder
                        ? const EdgeInsets.only(top: KSpace.md)
                        : EdgeInsets.zero,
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
    );

    final bareAmount = state.formattedAmount.startsWith('\u20B9')
        ? state.formattedAmount.substring(1)
        : state.formattedAmount;
    final heroPrefix = switch (state.kind) {
      AddTransactionKind.spent => '\u2212\u20B9',
      AddTransactionKind.received => '+\u20B9',
      AddTransactionKind.transfer => '\u20B9',
    };
    final heroSemantic = state.validPositiveAmount == null
        ? '0 rupees'
        : switch (state.kind) {
            AddTransactionKind.spent => 'Minus $bareAmount rupees',
            AddTransactionKind.received => 'Plus $bareAmount rupees',
            AddTransactionKind.transfer => 'Transfer $bareAmount rupees',
          };

    final sheetBody = Column(
      mainAxisSize: useCompactOrder || keyboardOpen
          ? MainAxisSize.min
          : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Drag handle (32 dp tall bar per spec: 40x4 centered)
        const _SheetDragHandle(),

        // 2. Title & close (pinned above scrollable body unless viewport is very tight)
        if (!scrollHeaderWithForm) ...[
          headerRow,
          const SizedBox(height: KSpace.md - 2),
        ],

        // Scrollable form body (keeps Save pinned above keyboard on short screens)
        Flexible(
          fit: useCompactOrder || keyboardOpen ? FlexFit.loose : FlexFit.tight,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (scrollHeaderWithForm) ...[
                  headerRow,
                  const SizedBox(height: KSpace.md - 2),
                ],
                Column(
                  key: const ValueKey<String>('add_tx_form_body'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 3. Segmented control (Spent / Received / Transfer)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.xl,
                      ),
                      child: KSegmentedControl<AddTransactionKind>(
                        options: const [
                          KSegmentOption(
                            value: AddTransactionKind.spent,
                            label: 'Spent',
                          ),
                          KSegmentOption(
                            value: AddTransactionKind.received,
                            label: 'Received',
                          ),
                          KSegmentOption(
                            value: AddTransactionKind.transfer,
                            label: 'Transfer',
                          ),
                        ],
                        selectedValue: state.kind,
                        onChanged: state.isSaving ? null : controller.setKind,
                      ),
                    ),

                    // 4. Amount in 48/72 hero style (instant update, no count-up)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.xl,
                      ),
                      child: Transform.translate(
                        offset: const Offset(0, -2),
                        child: SizedBox(
                          height: KGlassMetrics.addHeroHeight,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: KAmountText(
                                prefix: heroPrefix,
                                amount: bareAmount,
                                semanticLabel: heroSemantic,
                                style: KAmountStyle.addHero,
                                tone: switch (state.kind) {
                                  AddTransactionKind.spent => KAmountTone.spent,
                                  AddTransactionKind.received =>
                                    KAmountTone.received,
                                  AddTransactionKind.transfer =>
                                    KAmountTone.transfer,
                                },
                                colorOverride: state.validPositiveAmount == null
                                    ? context.kColors.silver
                                    : null,
                                textAlign: TextAlign.center,
                                animateChanges: false,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 5 (Figma order). Custom borderless keypad between hero
                    // amount and chips; collapses when description takes focus
                    // or the system keyboard opens.
                    if (!useCompactOrder)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.xl,
                        ),
                        child: keypadWidget,
                      ),

                    // 6. Date and account chips (single horizontal row)
                    if (!useCompactOrder) const SizedBox(height: KSpace.md - 2),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.xl,
                      ),
                      child: Row(
                        children: [
                          KChip(
                            label: formatRelativeDateChip(
                              state.occurredOn,
                              controller.logic.today,
                            ),
                            leadingIcon: const ExcludeSemantics(
                              child: KIcon('calendar', size: KSpace.lg),
                            ),
                            onPressed: state.isSaving
                                ? null
                                : () => unawaited(_pickDate(state)),
                          ),
                          if (state.kind == AddTransactionKind.transfer) ...[
                            const SizedBox(width: KSpace.sm),
                            KChip(
                              label:
                                  'From: ${allAccountsById[state.selectedAccountId]?.name ?? 'Select'}',
                              variant: state.selectedAccountId != null
                                  ? KChipVariant.selected
                                  : KChipVariant.standard,
                              onPressed: state.isSaving
                                  ? null
                                  : () => unawaited(
                                      _pickAccount(
                                        title: 'From account',
                                        choices: sortedAccounts,
                                        selectedId: state.selectedAccountId,
                                        disabledId: state.toAccountId,
                                        onSelected: controller.selectAccount,
                                      ),
                                    ),
                            ),
                            Semantics(
                              button: true,
                              enabled:
                                  !state.isSaving && state.toAccountId != null,
                              label: 'Swap accounts',
                              excludeSemantics: true,
                              child: KInteractiveSurface(
                                onTap:
                                    state.isSaving || state.toAccountId == null
                                    ? null
                                    : controller.swapTransferAccounts,
                                minWidth: KSize.touchMin,
                                minHeight: KSize.touchMin,
                                borderRadius: BorderRadius.circular(
                                  KRadius.pill,
                                ),
                                builder: (context, interactive) => Center(
                                  child: KIcon(
                                    'swap',
                                    size: KSpace.lg,
                                    color: context.kColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            KChip(
                              label:
                                  'To: ${allAccountsById[state.toAccountId]?.name ?? 'Select'}',
                              variant: state.toAccountId != null
                                  ? KChipVariant.selected
                                  : KChipVariant.standard,
                              onPressed: state.isSaving
                                  ? null
                                  : () => unawaited(
                                      _pickAccount(
                                        title: 'To account',
                                        choices: sortedAccounts,
                                        selectedId: state.toAccountId,
                                        disabledId: state.selectedAccountId,
                                        onSelected: controller.selectToAccount,
                                      ),
                                    ),
                            ),
                          ] else ...[
                            for (final kindGroup in [
                              (
                                kind: AccountKind.cash,
                                label: 'Cash',
                                list: cashAccounts,
                              ),
                              (
                                kind: AccountKind.upi,
                                label: 'UPI',
                                list: upiAccounts,
                              ),
                            ])
                              if (kindGroup.list.isNotEmpty) ...[
                                const SizedBox(width: KSpace.sm),
                                Builder(
                                  builder: (_) {
                                    final selectedAcc =
                                        allAccountsById[state
                                            .selectedAccountId];
                                    final isSelectedKind =
                                        selectedAcc?.kind == kindGroup.kind;
                                    final hasMultiple =
                                        kindGroup.list.length > 1;
                                    final chipLabel = isSelectedKind
                                        ? selectedAcc!.name
                                        : (hasMultiple
                                              ? kindGroup.label
                                              : kindGroup.list.first.name);
                                    return KChip(
                                      label: chipLabel,
                                      variant: isSelectedKind
                                          ? KChipVariant.selected
                                          : KChipVariant.standard,
                                      leadingIcon: hasMultiple
                                          ? const ExcludeSemantics(
                                              child: KIcon(
                                                'down',
                                                size: KSpace.lg,
                                              ),
                                            )
                                          : null,
                                      onPressed: state.isSaving
                                          ? null
                                          : () {
                                              if (hasMultiple) {
                                                unawaited(
                                                  _pickAccount(
                                                    title:
                                                        'Choose ${kindGroup.label} account',
                                                    choices: kindGroup.list,
                                                    selectedId:
                                                        state.selectedAccountId,
                                                    disabledId: null,
                                                    onSelected: controller
                                                        .selectAccount,
                                                  ),
                                                );
                                              } else {
                                                controller.selectAccount(
                                                  kindGroup.list.first.id,
                                                );
                                              }
                                            },
                                    );
                                  },
                                ),
                              ],
                            if (state.selectedAccountId != null &&
                                allAccountsById[state.selectedAccountId]
                                        ?.isArchived ==
                                    true) ...[
                              const SizedBox(width: KSpace.sm),
                              KChip(
                                label: allAccountsById[state.selectedAccountId]!
                                    .name,
                                variant: KChipVariant.selected,
                                onPressed: null,
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: KSpace.md - 2),

                    // 7. Description field (placeholder-only per owner v4 override)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: KSpace.xl,
                      ),
                      child: KTextField(
                        label: 'What was this for?',
                        hintText: 'What was this for?',
                        hideLabel: true,
                        compactHeight: true,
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
                    ),
                    const SizedBox(height: KSpace.lg),

                    // 8. Category row (hidden for transfers)
                    if (state.kind != AddTransactionKind.transfer)
                      _buildCategoryRow(
                        state: state,
                        controller: controller,
                        activeCategories: activeCategories,
                      ),

                    // Compact fallback order (e.g. 320x640 at 2.0x): keypad
                    // sits below the category row inside the scroll view so
                    // Save stays pinned at the bottom.
                    if (useCompactOrder)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: KSpace.xl,
                        ),
                        child: keypadWidget,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Error banner (keeps entered input intact, guideline U4)
        if (state.errorMessage != null) ...[
          const SizedBox(height: KSpace.sm),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: KIcon(
                      'x',
                      size: KSpace.lg,
                      color: context.kColors.destructive,
                    ),
                  ),
                  const SizedBox(width: KSpace.xs),
                  Expanded(
                    child: Text(
                      state.errorMessage!,
                      style: KText.secondary.copyWith(
                        color: context.kColors.destructive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        // 9. Save button (pinned at y=765 on 393x852, bottom pad 34)
        Padding(
          padding: EdgeInsets.fromLTRB(
            KSpace.xl,
            KSpace.sm,
            KSpace.xl,
            bottomPad,
          ),
          child: KButton(
            label: state.isSaving ? 'Saving...' : 'Save',
            variant: KButtonVariant.primary,
            fullWidth: true,
            showDisabledReasonText: false,
            onPressed: state.canSave ? () => unawaited(_handleSave()) : null,
            disabledReason: state.canSave ? null : state.saveDisabledReason,
          ),
        ),
      ],
    );

    return PopScope<AddTransactionSheetResult>(
      canPop: canPopWithoutPrompt,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_attemptDismiss(state));
        }
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: useCompactOrder || keyboardOpen
              ? 0
              : math.min(targetSheetHeight, maxSheetHeight),
          maxHeight: useCompactOrder || keyboardOpen
              ? maxSheetHeight
              : math.min(targetSheetHeight, maxSheetHeight),
        ),
        child: KGlass(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(KRadius.sheet),
          ),
          solidFallbackColor: context.kColors.surface,
          fillTop: context.kColors.glassSheetFillTop,
          fillBottom: context.kColors.glassSheetFillBottom,
          showShadow: true,
          child: SafeArea(top: false, bottom: false, child: sheetBody),
        ),
      ),
    );
  }

  Widget _buildCategoryRow({
    required AddTransactionState state,
    required AddTransactionController controller,
    required List<Category> activeCategories,
  }) {
    final suggestion = state.suggestion;
    final selected = state.selectedCategory;
    final selectedExistingId = selected is ExistingCategorySelected
        ? selected.categoryId
        : null;
    final selectedPending = selected is PendingNewCategorySelected
        ? selected
        : null;

    Category? suggestedExistingCat;
    if (suggestion is ExistingCategorySuggestion) {
      suggestedExistingCat = activeCategories
          .where((c) => c.id == suggestion.categoryId)
          .firstOrNull;
    }
    final suggestedNew = suggestion is NewCategorySuggestion
        ? suggestion
        : null;
    final suggestedNewName = state.effectiveSuggestedNewName;
    final hasVisibleSuggestion =
        suggestedExistingCat != null || suggestedNew != null;

    // State A: zero saved categories for this kind and no suggestion.
    final isStateA =
        activeCategories.isEmpty &&
        !hasVisibleSuggestion &&
        selectedPending == null;
    // State C (uncategorised): saved categories exist, user typed a note, and
    // no category/suggestion is selected (matches `dark_07_add_sheet_C`).
    final showNeedsChip =
        activeCategories.isNotEmpty &&
        !hasVisibleSuggestion &&
        selected is NoCategorySelected &&
        state.note.trim().isNotEmpty;

    final chips = <Widget>[];
    final shownIds = <String>{};

    if (showNeedsChip) {
      chips.add(
        KChip(
          label: 'Needs category',
          dashed: true,
          onPressed: state.isSaving ? null : controller.clearCategorySelection,
        ),
      );
    }

    // State C (suggested): suggestion chip goes first with icon + text cue.
    if (suggestedExistingCat != null) {
      final isSelected = selectedExistingId == suggestedExistingCat.id;
      shownIds.add(suggestedExistingCat.id);
      chips.add(
        KChip(
          label: suggestedExistingCat.name,
          variant: KChipVariant.suggested,
          selected: isSelected,
          onPressed: state.isSaving
              ? null
              : () => controller.toggleExistingCategory(suggestedExistingCat!),
        ),
      );
    } else if (suggestedNew != null && suggestedNewName != null) {
      final isSelected =
          selectedPending != null &&
          selectedPending.name.toLowerCase() == suggestedNewName.toLowerCase();
      chips.add(
        KChip(
          label: suggestedNewName,
          variant: KChipVariant.suggested,
          selected: isSelected,
          onPressed: state.isSaving
              ? null
              : () => controller.toggleSuggestedNewCategory(suggestedNew),
          onLongPress: state.isSaving
              ? null
              : () =>
                    unawaited(_openEditSuggestedNameSheet(state, suggestedNew)),
        ),
      );
      chips.add(
        Semantics(
          button: true,
          enabled: !state.isSaving,
          label: 'Edit suggested category name',
          excludeSemantics: true,
          child: KInteractiveSurface(
            onTap: state.isSaving
                ? null
                : () => unawaited(
                    _openEditSuggestedNameSheet(state, suggestedNew),
                  ),
            minWidth: KSize.touchMin,
            minHeight: KSize.touchMin,
            borderRadius: BorderRadius.circular(KRadius.pill),
            builder: (context, interactive) {
              final bg = interactive.pressed
                  ? context.kColors.silver
                  : context.kColors.surfaceMuted;
              return Center(
                child: Container(
                  width: KGlassMetrics.chipVisualHeight,
                  height: KGlassMetrics.chipVisualHeight,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(KRadius.pill),
                    border: interactive.focused
                        ? Border.all(
                            color: context.kColors.ink,
                            width: KStroke.focus,
                          )
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: ExcludeSemantics(
                    child: KIcon(
                      'pencil',
                      size: KSpace.lg,
                      color: context.kColors.ink,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    // If user entered a custom pending new category distinct from any suggestion.
    if (selectedPending != null &&
        (suggestedNewName == null ||
            selectedPending.name.toLowerCase() !=
                suggestedNewName.toLowerCase())) {
      chips.add(
        KChip(
          label: selectedPending.name,
          variant: KChipVariant.selected,
          onPressed: state.isSaving ? null : controller.clearCategorySelection,
        ),
      );
    }

    // State B chips: up to 5 recent/frequent non-archived categories of current kind.
    for (final cat in activeCategories) {
      if (shownIds.length >=
          _maxQuickCategoryChips + (suggestedExistingCat != null ? 1 : 0)) {
        break;
      }
      if (!shownIds.add(cat.id)) continue;
      final isSelected = selectedExistingId == cat.id;
      chips.add(
        KChip(
          label: cat.name,
          variant: isSelected ? KChipVariant.selected : KChipVariant.standard,
          onPressed: state.isSaving
              ? null
              : () => controller.toggleExistingCategory(cat),
        ),
      );
    }

    // Ensure a selected category picked from "All categories" stays visible as a chip.
    if (selectedExistingId != null && !shownIds.contains(selectedExistingId)) {
      final selectedCat = activeCategories
          .where((c) => c.id == selectedExistingId)
          .firstOrNull;
      if (selectedCat != null) {
        chips.add(
          KChip(
            label: selectedCat.name,
            variant: KChipVariant.selected,
            onPressed: state.isSaving
                ? null
                : () => controller.toggleExistingCategory(selectedCat),
          ),
        );
      }
    }

    // Show "All categories" chip whenever categories exist (honest empty state
    // when zero categories exist; deviation noted in CONFORMANCE_REPORT.md).
    if (activeCategories.isNotEmpty) {
      chips.add(
        KChip(
          label: 'All categories',
          onPressed: state.isSaving
              ? null
              : () =>
                    unawaited(_openAllCategoriesSheet(state, activeCategories)),
        ),
      );
    }

    chips.add(
      KChip(
        label: 'New',
        leadingIcon: const ExcludeSemantics(
          child: KIcon('plus', size: KSpace.lg),
        ),
        onPressed: state.isSaving
            ? null
            : () => unawaited(_openNewCategorySheet(state)),
      ),
    );

    final helperLine = isStateA
        ? (state.kind == AddTransactionKind.spent
              ? 'Categories appear as you add expenses'
              : 'Categories appear as you add income')
        : (showNeedsChip ? 'You can categorise this later' : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
          child: Text(
            'CATEGORY',
            style: KText.caption.copyWith(
              letterSpacing: 0.6,
              color: context.kColors.textSecondary,
            ),
          ),
        ),
        if (state.categoryNotice != null) ...[
          const SizedBox(height: KSpace.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
            child: Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: KIcon(
                      'sparkle',
                      size: KSpace.lg,
                      color: context.kColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: KSpace.xs),
                  Expanded(
                    child: Text(
                      state.categoryNotice!,
                      style: KText.caption.copyWith(
                        color: context.kColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: KSpace.sm - 2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
          child: Row(
            children: [
              for (var i = 0; i < chips.length; i++) ...[
                if (i > 0) const SizedBox(width: KSpace.sm),
                chips[i],
              ],
            ],
          ),
        ),
        if (helperLine != null) ...[
          const SizedBox(height: KSpace.sm - 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
            child: Text(
              helperLine,
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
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

class _AccountPickerSheet extends StatelessWidget {
  const _AccountPickerSheet({
    required this.title,
    required this.accounts,
    required this.selectedId,
    required this.disabledId,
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
              for (var i = 0; i < accounts.length; i++) ...[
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
                        builder: (context, state) => Container(
                          constraints: const BoxConstraints(
                            minHeight: KSize.input,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: KSpace.md,
                          ),
                          decoration: BoxDecoration(
                            color: state.pressed
                                ? p.surfaceMuted
                                : KColors.transparent,
                            border: i == 0
                                ? null
                                : Border(
                                    top: BorderSide(
                                      color: p.hairline,
                                      width: KStroke.thin,
                                    ),
                                  ),
                          ),
                          child: Row(
                            children: [
                              KIcon(
                                account.kind == AccountKind.cash
                                    ? 'wallet'
                                    : 'bank',
                                size: KSpace.xl,
                                color: isDisabled ? p.textSecondary : p.ink,
                              ),
                              const SizedBox(width: KSpace.md),
                              Expanded(
                                child: Text(
                                  account.name,
                                  style: KText.input.copyWith(
                                    color: isDisabled ? p.textSecondary : p.ink,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                KIcon('check', size: KSpace.xl, color: p.ink),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DiscardEntrySheet extends StatelessWidget {
  const _DiscardEntrySheet({required this.isEditing});

  final bool isEditing;

  @override
  Widget build(BuildContext context) {
    return KGlass(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(KRadius.sheet),
      ),
      solidFallbackColor: context.kColors.surface,
      fillTop: context.kColors.glassSheetFillTop,
      fillBottom: context.kColors.glassSheetFillBottom,
      child: SafeArea(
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
                  isEditing ? 'Discard changes?' : 'Discard this entry?',
                  style: KText.sectionTitle.copyWith(
                    color: context.kColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              Text(
                isEditing
                    ? 'The changes you made will not be saved.'
                    : 'The amount or note you entered will not be saved.',
                style: KText.secondary.copyWith(
                  color: context.kColors.textSecondary,
                ),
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
      ),
    );
  }
}

class _SheetDragHandle extends StatelessWidget {
  const _SheetDragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: KGlassMetrics.handleBarHeight,
        child: Center(
          child: Container(
            width: KSize.handleWidth,
            height: KSize.handleHeight,
            decoration: BoxDecoration(
              color: context.kColors.silver,
              borderRadius: BorderRadius.circular(KRadius.pill),
            ),
          ),
        ),
      ),
    );
  }
}
