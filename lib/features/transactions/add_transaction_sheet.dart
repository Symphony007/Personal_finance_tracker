import 'dart:async';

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
  static const int _maxQuickCategoryChips = 5;

  final FocusNode _closeFocusNode = FocusNode();
  final FocusNode _noteFocusNode = FocusNode();
  final TextEditingController _noteController = TextEditingController();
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
      if (mounted && _closeFocusNode.canRequestFocus) {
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
    FocusManager.instance.primaryFocus?.unfocus();
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final suggester = ref.read(categorySuggesterProvider).asData?.value;

    final entered = await showCategoryNameSheet(
      context,
      title: 'New category',
      kind: state.kind.categoryKind,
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
    FocusManager.instance.primaryFocus?.unfocus();
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final suggester = ref.read(categorySuggesterProvider).asData?.value;
    final initial = state.editedSuggestedNewName ?? suggestion.name;

    final entered = await showCategoryNameSheet(
      context,
      title: 'Edit category name',
      initialName: initial,
      kind: state.kind.categoryKind,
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
    FocusManager.instance.primaryFocus?.unfocus();
    final selectedId = switch (state.selectedCategory) {
      ExistingCategorySelected(:final categoryId) => categoryId,
      _ => null,
    };

    final choice = await showAllCategoriesPickerSheet(
      context,
      categories: sameKindCategories,
      selectedCategoryId: selectedId,
      kind: state.kind.categoryKind,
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
    final categoryKind = state.kind.categoryKind;
    final usageAsync = ref.watch(categoryUsageStreamProvider(categoryKind));
    final allCategoriesAsync = ref.watch(categoriesStreamProvider);

    final accounts = accountsAsync.asData?.value ?? const <Account>[];
    final sortedAccounts = _sortCashFirst(accounts);

    final usageList = usageAsync.asData?.value ?? const <CategoryUsage>[];
    final fallbackCategories = (allCategoriesAsync.asData?.value ?? const [])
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
    final verticalPadding = KSpace.md + KSpace.lg + media.padding.bottom;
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

    final headerRow = Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              'Add transaction',
              style: KText.sectionTitle.copyWith(color: context.kColors.ink),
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
                    ? context.kColors.silver
                    : context.kColors.surfaceMuted;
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
                        child: Icon(
                          LucideIcons300.x,
                          size: KSpace.xl,
                          color: context.kColors.ink,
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
                        : const EdgeInsets.only(bottom: KSpace.md),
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

    return PopScope<AddTransactionSheetResult>(
      canPop: canPopWithoutPrompt,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_attemptDismiss(state));
        }
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: KGlass(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(KRadius.sheet),
          ),
          solidFallbackColor: context.kColors.surface,
          fillTop: context.kColors.glassSheetFillTop,
          fillBottom: context.kColors.glassSheetFillBottom,
          showShadow: true,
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

                  // 2. Title & close (pinned above scrollable body unless viewport is very tight)
                  if (!scrollHeaderWithForm) ...[
                    headerRow,
                    const SizedBox(height: KSpace.md),
                  ],

                  // Scrollable form body (keeps Save pinned above keyboard on short screens)
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (scrollHeaderWithForm) ...[
                            headerRow,
                            const SizedBox(height: KSpace.md),
                          ],
                          Column(
                            key: const ValueKey<String>('add_tx_form_body'),
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 3. Segmented control (Spent / Received)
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
                                onChanged: state.isSaving
                                    ? null
                                    : controller.setKind,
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
                                    colorOverride:
                                        state.validPositiveAmount == null
                                        ? context.kColors.silver
                                        : null,
                                    textAlign: TextAlign.center,
                                    animateChanges: false,
                                  ),
                                ),
                              ),
                              const SizedBox(height: KSpace.md),

                              // 5 (Figma order). Custom amount keypad between
                              // hero amount and chips; collapses when description
                              // takes focus or the system keyboard opens.
                              if (!useCompactOrder) keypadWidget,

                              // 6. Date and account chips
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
                                      variant:
                                          state.selectedAccountId == account.id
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
                                          : () => controller.selectAccount(
                                              account.id,
                                            ),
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
                              const SizedBox(height: KSpace.md),

                              // 7. Category row (States A, B, C)
                              _buildCategoryRow(
                                state: state,
                                controller: controller,
                                activeCategories: activeCategories,
                              ),

                              // Compact fallback order (e.g. 320x640 at 2.0x):
                              // keypad sits below the category row inside the
                              // scroll view so Save stays pinned at the bottom.
                              if (useCompactOrder) keypadWidget,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Error banner (keeps entered input intact, guideline U4)
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: KSpace.sm),
                    Semantics(
                      liveRegion: true,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              LucideIcons300.circleAlert,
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
                  ],
                  const SizedBox(height: KSpace.md),

                  // 9. Save button (always pinned and visible above keyboard)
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
                ],
              ),
            ),
          ),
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

    final chips = <Widget>[];
    final shownIds = <String>{};

    // State C: suggestion chip always goes first with icon + text cue.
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
              return Container(
                width: KSize.touchMin,
                height: KSize.touchMin,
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
                  child: Icon(
                    LucideIcons300.pencil,
                    size: KSpace.lg,
                    color: context.kColors.ink,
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
          leadingIcon: const ExcludeSemantics(
            child: Icon(LucideIcons300.tag, size: KSpace.lg),
          ),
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
          leadingIcon: ExcludeSemantics(
            child: Icon(iconForCategoryKey(cat.iconKey), size: KSpace.lg),
          ),
          onPressed: state.isSaving
              ? null
              : () => controller.toggleExistingCategory(cat),
        ),
      );
    }

    // Ensure a selected category picked from "All" stays visible as a chip.
    if (selectedExistingId != null && !shownIds.contains(selectedExistingId)) {
      final selectedCat = activeCategories
          .where((c) => c.id == selectedExistingId)
          .firstOrNull;
      if (selectedCat != null) {
        chips.add(
          KChip(
            label: selectedCat.name,
            variant: KChipVariant.selected,
            leadingIcon: ExcludeSemantics(
              child: Icon(
                iconForCategoryKey(selectedCat.iconKey),
                size: KSpace.lg,
              ),
            ),
            onPressed: state.isSaving
                ? null
                : () => controller.toggleExistingCategory(selectedCat),
          ),
        );
      }
    }

    if (activeCategories.isNotEmpty) {
      chips.add(
        KChip(
          label: 'All',
          onPressed: state.isSaving
              ? null
              : () =>
                    unawaited(_openAllCategoriesSheet(state, activeCategories)),
        ),
      );
    }

    chips.add(
      KChip(
        label: '+ New',
        onPressed: state.isSaving
            ? null
            : () => unawaited(_openNewCategorySheet(state)),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: KSpace.sm,
          runSpacing: KSpace.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Category',
              style: KText.secondary.copyWith(
                color: context.kColors.textSecondary,
              ),
            ),
            if (isStateA || selected is NoCategorySelected)
              Text(
                'Needs category',
                style: KText.caption.copyWith(
                  color: context.kColors.textSecondary,
                ),
              ),
          ],
        ),
        if (state.categoryNotice != null) ...[
          const SizedBox(height: KSpace.xs),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    LucideIcons300.info,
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
        ],
        const SizedBox(height: KSpace.xs),
        Wrap(
          spacing: KSpace.sm,
          runSpacing: KSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: chips,
        ),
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

class _DiscardEntrySheet extends StatelessWidget {
  const _DiscardEntrySheet();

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
                  'Discard this entry?',
                  style: KText.sectionTitle.copyWith(
                    color: context.kColors.ink,
                  ),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              Text(
                'The amount or note you entered will not be saved.',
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
    );
  }
}
