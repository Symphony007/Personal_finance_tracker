import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';
import 'package:koshya/domain/suggester/suggester.dart';

/// Entry direction supported by the Add/Edit transaction sheet.
enum AddTransactionKind {
  spent,
  received,
  transfer;

  TransactionType get transactionType => switch (this) {
    AddTransactionKind.spent => TransactionType.expense,
    AddTransactionKind.received => TransactionType.income,
    AddTransactionKind.transfer => TransactionType.transfer,
  };

  /// `null` for transfers (transfers never have a category).
  CategoryKind? get categoryKind => switch (this) {
    AddTransactionKind.spent => CategoryKind.expense,
    AddTransactionKind.received => CategoryKind.income,
    AddTransactionKind.transfer => null,
  };

  String get label => switch (this) {
    AddTransactionKind.spent => 'Spent',
    AddTransactionKind.received => 'Received',
    AddTransactionKind.transfer => 'Transfer',
  };
}

/// Category selection state inside the Add transaction sheet.
sealed class SelectedCategory {
  const SelectedCategory();
}

/// Transaction will be saved with `categoryId = null` ("Needs category").
final class NoCategorySelected extends SelectedCategory {
  const NoCategorySelected();

  @override
  bool operator ==(Object other) => other is NoCategorySelected;

  @override
  int get hashCode => (NoCategorySelected).hashCode;
}

/// Transaction will reuse an existing saved category row.
final class ExistingCategorySelected extends SelectedCategory {
  const ExistingCategorySelected({
    required this.categoryId,
    required this.kind,
    required this.name,
    this.iconKey,
  });

  final String categoryId;
  final CategoryKind kind;
  final String name;
  final String? iconKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExistingCategorySelected &&
          other.categoryId == categoryId &&
          other.kind == kind &&
          other.name == name &&
          other.iconKey == iconKey);

  @override
  int get hashCode => Object.hash(categoryId, kind, name, iconKey);
}

/// Pending new category that will be created ONLY when the transaction is saved.
final class PendingNewCategorySelected extends SelectedCategory {
  const PendingNewCategorySelected({
    required this.name,
    required this.kind,
    this.iconKey,
  });

  final String name;
  final CategoryKind kind;
  final String? iconKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingNewCategorySelected &&
          other.name == name &&
          other.kind == kind &&
          other.iconKey == iconKey);

  @override
  int get hashCode => Object.hash(name, kind, iconKey);
}

/// Earliest date accepted by the transaction date picker and validator.
final LocalDate kMinTransactionDate = LocalDate(2000, 1, 1);

/// Maximum character length allowed for transaction notes/descriptions.
const int kMaxTransactionNoteLength = 120;

const _monthAbbreviations = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats [date] relative to [today] (`Today`, `Yesterday`, or `14 Nov`).
///
/// Includes the 4-digit year only when [date.year] differs from [today.year].
String formatRelativeDateChip(LocalDate date, LocalDate today) {
  if (date == today) return 'Today';
  if (date == today.addDays(-1)) return 'Yesterday';
  final month = _monthAbbreviations[date.month - 1];
  if (date.year == today.year) {
    return '${date.day} $month';
  }
  return '${date.day} $month ${date.year}';
}

/// Formats positive integer [paise] into raw keypad input digits (no commas,
/// no rupee symbol, omits trailing `.00` for whole rupees).
String formatAmountInputFromPaise(int paise) {
  if (paise <= 0) return '';
  final rupees = paise ~/ 100;
  final rem = paise % 100;
  if (rem == 0) return '$rupees';
  return '$rupees.${rem.toString().padLeft(2, '0')}';
}

/// Snapshot of an existing confirmed transaction being edited, used for dirty
/// checks and preserving immutable fields (`id`, `createdAt`, `occurredTime`,
/// `source`, `status`).
class AddTransactionEditBaseline {
  const AddTransactionEditBaseline({
    required this.id,
    required this.status,
    required this.source,
    required this.kind,
    required this.amountPaise,
    required this.occurredOn,
    this.occurredTime,
    required this.accountId,
    this.toAccountId,
    required this.note,
    required this.originalCategoryId,
    required this.originalCategory,
  });

  final String id;
  final TransactionStatus status;
  final TransactionSource source;
  final AddTransactionKind kind;
  final int amountPaise;
  final LocalDate occurredOn;
  final LocalTime? occurredTime;
  final String accountId;
  final String? toAccountId;
  final String note;
  final String? originalCategoryId;
  final SelectedCategory originalCategory;
}

/// Immutable state for adding or editing a Spent, Received, or Transfer record.
class AddTransactionState {
  const AddTransactionState({
    this.amountInput = '',
    this.kind = AddTransactionKind.spent,
    required this.occurredOn,
    this.selectedAccountId,
    this.toAccountId,
    this.note = '',
    this.isSaving = false,
    this.errorMessage,
    this.userPickedAccount = false,
    this.selectedCategory = const NoCategorySelected(),
    this.suggestion = const NoSuggestion(),
    this.autoPreselectedCategoryId,
    this.userLockedCategory = false,
    this.editedSuggestedNewName,
    this.categoryNotice,
    this.editingBaseline,
  });

  final String amountInput;
  final AddTransactionKind kind;
  final LocalDate occurredOn;
  final String? selectedAccountId;
  final String? toAccountId;
  final String note;
  final bool isSaving;
  final String? errorMessage;
  final bool userPickedAccount;

  final SelectedCategory selectedCategory;
  final CategorySuggestion suggestion;

  /// Category ID automatically preselected by a clear [ExistingCategorySuggestion].
  ///
  /// Kept even after the user changes/clears their pick so Save can report it
  /// as `rejectedCategoryId` (within the same kind).
  final String? autoPreselectedCategoryId;

  /// True once the user manually chooses, edits, or clears a category in this
  /// sheet session, blocking further automatic selection changes.
  final bool userLockedCategory;

  /// User-edited display name overriding a [NewCategorySuggestion]'s default name.
  final String? editedSuggestedNewName;

  /// Optional inline feedback (for example `"Using existing 'Food'"`).
  final String? categoryNotice;

  /// Non-null when editing an existing transaction instead of creating a new one.
  final AddTransactionEditBaseline? editingBaseline;

  /// True when the sheet is editing an existing transaction.
  bool get isEditing => editingBaseline != null;

  /// Parses [amountInput] via [Money.parse].
  MoneyParseResult get parsedAmount => Money.parse(amountInput);

  /// Returns the parsed positive [Money] amount, or `null` if zero/empty/invalid.
  Money? get validPositiveAmount {
    final result = parsedAmount;
    if (result is MoneyParseSuccess && result.value.paise > 0) {
      return result.value;
    }
    return null;
  }

  /// Live Indian-grouped display string including the rupee symbol.
  String get formattedAmount =>
      AmountKeypad.formatLive(amountInput, includeRupeeSymbol: true);

  /// True when the user has unsaved input (add mode) or changed any field from
  /// [editingBaseline] (edit mode).
  bool get hasUnsavedChanges {
    final baseline = editingBaseline;
    if (baseline != null) {
      final parsed = parsedAmount;
      final currentPaise = parsed is MoneyParseSuccess
          ? parsed.value.paise
          : -1;
      return currentPaise != baseline.amountPaise ||
          kind != baseline.kind ||
          occurredOn != baseline.occurredOn ||
          selectedAccountId != baseline.accountId ||
          toAccountId != baseline.toAccountId ||
          note.trim() != baseline.note.trim() ||
          selectedCategory != baseline.originalCategory;
    }
    return amountInput.isNotEmpty ||
        note.trim().isNotEmpty ||
        (userLockedCategory && selectedCategory is! NoCategorySelected);
  }

  /// True when all inputs satisfy submission constraints.
  bool get canSave {
    if (isSaving || validPositiveAmount == null || selectedAccountId == null) {
      return false;
    }
    if (kind == AddTransactionKind.transfer) {
      return toAccountId != null && toAccountId != selectedAccountId;
    }
    return true;
  }

  /// Plain-language reason shown when Save is disabled (guideline U2).
  String? get saveDisabledReason {
    if (isSaving) return null;
    if (validPositiveAmount == null) return 'Enter an amount';
    if (selectedAccountId == null) return 'Select an account';
    if (kind == AddTransactionKind.transfer &&
        (toAccountId == null || toAccountId == selectedAccountId)) {
      return 'Choose a different destination account';
    }
    return null;
  }

  /// Effective category ID to decrement when an auto-preselected (add mode) or
  /// original saved category (edit mode) was changed or cleared.
  String? get rejectedCategoryIdForSave {
    final baseline = editingBaseline;
    if (baseline != null) {
      final oldId = baseline.originalCategoryId;
      if (oldId == null) return null;
      final current = selectedCategory;
      if (current is ExistingCategorySelected && current.categoryId == oldId) {
        return null;
      }
      return oldId;
    }
    final preselectedId = autoPreselectedCategoryId;
    if (preselectedId == null) return null;
    final current = selectedCategory;
    if (current is ExistingCategorySelected &&
        current.categoryId == preselectedId) {
      return null;
    }
    return preselectedId;
  }

  /// Effective display name for an active [NewCategorySuggestion].
  String? get effectiveSuggestedNewName {
    final s = suggestion;
    if (s is! NewCategorySuggestion) return null;
    return editedSuggestedNewName ?? s.name;
  }

  AddTransactionState copyWith({
    String? amountInput,
    AddTransactionKind? kind,
    LocalDate? occurredOn,
    String? Function()? selectedAccountId,
    String? Function()? toAccountId,
    String? note,
    bool? isSaving,
    String? Function()? errorMessage,
    bool? userPickedAccount,
    SelectedCategory? selectedCategory,
    CategorySuggestion? suggestion,
    String? Function()? autoPreselectedCategoryId,
    bool? userLockedCategory,
    String? Function()? editedSuggestedNewName,
    String? Function()? categoryNotice,
    AddTransactionEditBaseline? editingBaseline,
  }) {
    return AddTransactionState(
      amountInput: amountInput ?? this.amountInput,
      kind: kind ?? this.kind,
      occurredOn: occurredOn ?? this.occurredOn,
      selectedAccountId: selectedAccountId != null
          ? selectedAccountId()
          : this.selectedAccountId,
      toAccountId: toAccountId != null ? toAccountId() : this.toAccountId,
      note: note ?? this.note,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      userPickedAccount: userPickedAccount ?? this.userPickedAccount,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      suggestion: suggestion ?? this.suggestion,
      autoPreselectedCategoryId: autoPreselectedCategoryId != null
          ? autoPreselectedCategoryId()
          : this.autoPreselectedCategoryId,
      userLockedCategory: userLockedCategory ?? this.userLockedCategory,
      editedSuggestedNewName: editedSuggestedNewName != null
          ? editedSuggestedNewName()
          : this.editedSuggestedNewName,
      categoryNotice: categoryNotice != null
          ? categoryNotice()
          : this.categoryNotice,
      editingBaseline: editingBaseline ?? this.editingBaseline,
    );
  }
}

/// Pure, Flutter-free business logic for adding or editing a transaction.
///
/// Manages keypad edits, Spend/Receive toggle, date bounds (`2000-01-01` to
/// `clock.today()`), Cash/UPI default account resolution, category selection &
/// suggestion rules (through [CategorySuggester] only), draft validation, and
/// atomic repository persistence.
class AddTransactionLogic {
  AddTransactionLogic({
    required this.transactionRepository,
    required Clock clock,
    List<Account> initialAccounts = const [],
    Transaction? initialMostRecentTransaction,
    AddTransactionKind initialKind = AddTransactionKind.spent,
    Transaction? editingTransaction,
    Category? editingCategory,
  }) : _clock = clock,
       _state = _buildInitialState(
         clock: clock,
         initialAccounts: initialAccounts,
         initialMostRecentTransaction: initialMostRecentTransaction,
         initialKind: initialKind,
         editingTransaction: editingTransaction,
         editingCategory: editingCategory,
       );

  static AddTransactionState _buildInitialState({
    required Clock clock,
    required List<Account> initialAccounts,
    required Transaction? initialMostRecentTransaction,
    required AddTransactionKind initialKind,
    required Transaction? editingTransaction,
    required Category? editingCategory,
  }) {
    if (editingTransaction != null) {
      final kind = switch (editingTransaction.type) {
        TransactionType.income => AddTransactionKind.received,
        TransactionType.transfer => AddTransactionKind.transfer,
        _ => AddTransactionKind.spent,
      };
      final catKind = kind.categoryKind;
      final selectedCategory =
          catKind != null &&
              editingCategory != null &&
              editingCategory.id == editingTransaction.categoryId &&
              editingCategory.kind == catKind
          ? ExistingCategorySelected(
              categoryId: editingCategory.id,
              kind: editingCategory.kind,
              name: editingCategory.name,
              iconKey: editingCategory.iconKey,
            )
          : const NoCategorySelected();
      final baseline = AddTransactionEditBaseline(
        id: editingTransaction.id,
        status: editingTransaction.status,
        source: editingTransaction.source,
        kind: kind,
        amountPaise: editingTransaction.amount.paise,
        occurredOn: editingTransaction.occurredOn,
        occurredTime: editingTransaction.occurredTime,
        accountId: editingTransaction.accountId,
        toAccountId: editingTransaction.toAccountId,
        note: editingTransaction.note,
        originalCategoryId: editingTransaction.categoryId,
        originalCategory: selectedCategory,
      );
      return AddTransactionState(
        amountInput: formatAmountInputFromPaise(
          editingTransaction.amount.paise,
        ),
        kind: kind,
        occurredOn: editingTransaction.occurredOn,
        selectedAccountId: editingTransaction.accountId,
        toAccountId: editingTransaction.toAccountId,
        note: editingTransaction.note,
        userPickedAccount: true,
        selectedCategory: selectedCategory,
        userLockedCategory: true,
        editingBaseline: baseline,
      );
    }

    final defaultFrom = resolveDefaultAccountId(
      accounts: initialAccounts,
      mostRecentTransaction: initialMostRecentTransaction,
    );
    final defaultTo = initialKind == AddTransactionKind.transfer
        ? resolveDefaultToAccountId(
            accounts: initialAccounts,
            fromAccountId: defaultFrom,
          )
        : null;
    return AddTransactionState(
      kind: initialKind,
      occurredOn: clock.today(),
      selectedAccountId: defaultFrom,
      toAccountId: defaultTo,
    );
  }

  final TransactionRepository transactionRepository;
  final Clock _clock;
  final Set<void Function(AddTransactionState)> _listeners = {};
  AddTransactionState _state;

  AddTransactionState get state => _state;

  LocalDate get today => _clock.today();
  LocalDate get minDate => kMinTransactionDate;
  LocalDate get maxDate => _clock.today();

  void addListener(void Function(AddTransactionState) listener) {
    _listeners.add(listener);
  }

  void removeListener(void Function(AddTransactionState) listener) {
    _listeners.remove(listener);
  }

  void _emit(AddTransactionState next) {
    _state = next;
    for (final listener in List<void Function(AddTransactionState)>.from(
      _listeners,
    )) {
      listener(_state);
    }
  }

  /// Resolves the initial/default account ID from [accounts] and
  /// [mostRecentTransaction].
  static String? resolveDefaultAccountId({
    required List<Account> accounts,
    Transaction? mostRecentTransaction,
  }) {
    final eligible = accounts
        .where(
          (a) =>
              !a.isArchived &&
              (a.kind == AccountKind.cash || a.kind == AccountKind.upi),
        )
        .toList();
    if (eligible.isEmpty) return null;

    if (mostRecentTransaction != null) {
      for (final account in eligible) {
        if (account.id == mostRecentTransaction.accountId) {
          return account.id;
        }
      }
    }

    for (final account in eligible) {
      if (account.kind == AccountKind.cash) {
        return account.id;
      }
    }
    return eligible.first.id;
  }

  /// Resolves a default destination account different from [fromAccountId].
  static String? resolveDefaultToAccountId({
    required List<Account> accounts,
    required String? fromAccountId,
  }) {
    final eligible = accounts
        .where(
          (a) =>
              !a.isArchived &&
              (a.kind == AccountKind.cash || a.kind == AccountKind.upi) &&
              a.id != fromAccountId,
        )
        .toList();
    if (eligible.isEmpty) return null;
    return eligible.first.id;
  }

  /// Updates the default selected account when repository streams load or
  /// refresh, without overriding an explicit user choice.
  void applyContextDefaults({
    required List<Account> accounts,
    Transaction? mostRecentTransaction,
  }) {
    final eligibleIds = accounts
        .where(
          (a) =>
              !a.isArchived &&
              (a.kind == AccountKind.cash || a.kind == AccountKind.upi),
        )
        .map((a) => a.id)
        .toSet();

    final currentStillValid =
        _state.selectedAccountId != null &&
        eligibleIds.contains(_state.selectedAccountId);

    var nextFrom = _state.selectedAccountId;
    if (!(_state.userPickedAccount && currentStillValid)) {
      nextFrom = resolveDefaultAccountId(
        accounts: accounts,
        mostRecentTransaction: mostRecentTransaction,
      );
    }
    var nextTo = _state.toAccountId;
    if (_state.kind == AddTransactionKind.transfer &&
        (nextTo == null ||
            nextTo == nextFrom ||
            !eligibleIds.contains(nextTo))) {
      nextTo = resolveDefaultToAccountId(
        accounts: accounts,
        fromAccountId: nextFrom,
      );
    }
    if (nextFrom != _state.selectedAccountId || nextTo != _state.toAccountId) {
      _emit(
        _state.copyWith(
          selectedAccountId: () => nextFrom,
          toAccountId: () => nextTo,
        ),
      );
    }
  }

  /// Applies a single keypad press via [AmountKeypad.applyKey].
  void pressKey(AmountKeypadKey key) {
    if (_state.isSaving) return;
    final nextAmount = AmountKeypad.applyKey(_state.amountInput, key);
    if (nextAmount == _state.amountInput && _state.errorMessage == null) {
      return;
    }
    _emit(_state.copyWith(amountInput: nextAmount, errorMessage: () => null));
  }

  /// Switches between Spent, Received, and Transfer, clearing incompatible
  /// categories and suggestions (transfers never carry a category).
  void setKind(AddTransactionKind kind, {List<Account> accounts = const []}) {
    if (_state.isSaving || _state.kind == kind) return;
    final targetKind = kind.categoryKind;
    final selected = _state.selectedCategory;
    final shouldClearSelection = targetKind == null
        ? selected is! NoCategorySelected
        : switch (selected) {
            NoCategorySelected() => false,
            ExistingCategorySelected(:final kind) => kind != targetKind,
            PendingNewCategorySelected(:final kind) => kind != targetKind,
          };
    final nextTo = kind == AddTransactionKind.transfer
        ? ((_state.toAccountId != null &&
                  _state.toAccountId != _state.selectedAccountId)
              ? _state.toAccountId
              : resolveDefaultToAccountId(
                  accounts: accounts,
                  fromAccountId: _state.selectedAccountId,
                ))
        : null;
    _emit(
      _state.copyWith(
        kind: kind,
        toAccountId: () => nextTo,
        selectedCategory: shouldClearSelection
            ? const NoCategorySelected()
            : selected,
        autoPreselectedCategoryId: () => null,
        suggestion: const NoSuggestion(),
        editedSuggestedNewName: () => null,
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Selects the transfer destination account (must differ from source).
  void selectToAccount(String accountId) {
    if (_state.isSaving) return;
    _emit(
      _state.copyWith(toAccountId: () => accountId, errorMessage: () => null),
    );
  }

  /// Swaps transfer source and destination accounts.
  void swapTransferAccounts() {
    if (_state.isSaving ||
        _state.kind != AddTransactionKind.transfer ||
        _state.toAccountId == null) {
      return;
    }
    final oldFrom = _state.selectedAccountId;
    final oldTo = _state.toAccountId;
    _emit(
      _state.copyWith(
        selectedAccountId: () => oldTo,
        toAccountId: () => oldFrom,
        userPickedAccount: true,
        errorMessage: () => null,
      ),
    );
  }

  /// Sets [occurredOn] if it falls within `[kMinTransactionDate, today]`.
  bool setDate(LocalDate date) {
    if (_state.isSaving) return false;
    final upperBound = today;
    if (date.compareTo(kMinTransactionDate) < 0) {
      _emit(
        _state.copyWith(
          errorMessage: () => 'Choose a date from 1 Jan 2000 onward.',
        ),
      );
      return false;
    }
    if (date.compareTo(upperBound) > 0) {
      _emit(
        _state.copyWith(errorMessage: () => 'Future dates are not allowed.'),
      );
      return false;
    }
    _emit(_state.copyWith(occurredOn: date, errorMessage: () => null));
    return true;
  }

  /// Selects an account explicitly as chosen by the user.
  void selectAccount(String accountId) {
    if (_state.isSaving) return;
    _emit(
      _state.copyWith(
        selectedAccountId: () => accountId,
        userPickedAccount: true,
        errorMessage: () => null,
      ),
    );
  }

  /// Updates the free-text description, truncated to [kMaxTransactionNoteLength].
  void setNote(String raw) {
    if (_state.isSaving) return;
    final singleLine = raw.replaceAll('\n', ' ').replaceAll('\r', ' ');
    final bounded = singleLine.length <= kMaxTransactionNoteLength
        ? singleLine
        : singleLine.substring(0, kMaxTransactionNoteLength);
    if (bounded == _state.note && _state.errorMessage == null) return;
    _emit(_state.copyWith(note: bounded, errorMessage: () => null));
  }

  /// Applies a [CategorySuggestion] produced via the [CategorySuggester]
  /// interface.
  ///
  /// When [AddTransactionState.userLockedCategory] is already true, only the
  /// displayed suggestion updates; the user's manual selection is never changed.
  void applySuggestion({
    required CategorySuggestion suggestion,
    required List<Category> categories,
  }) {
    final currentKind = _state.kind.categoryKind;
    if (currentKind == null) return;
    final prevSuggestion = _state.suggestion;
    final keepEditedName =
        prevSuggestion is NewCategorySuggestion &&
        suggestion is NewCategorySuggestion &&
        normalizeCategoryNameKey(prevSuggestion.name) ==
            normalizeCategoryNameKey(suggestion.name);

    final nextEditedName = keepEditedName
        ? _state.editedSuggestedNewName
        : null;

    if (_state.userLockedCategory) {
      _emit(
        _state.copyWith(
          suggestion: suggestion,
          editedSuggestedNewName: () => nextEditedName,
        ),
      );
      return;
    }

    switch (suggestion) {
      case ExistingCategorySuggestion(:final categoryId, :final isClear):
        final match = categories
            .where(
              (c) =>
                  !c.isArchived && c.kind == currentKind && c.id == categoryId,
            )
            .firstOrNull;
        if (match == null) {
          _emit(
            _state.copyWith(
              suggestion: const NoSuggestion(),
              selectedCategory: const NoCategorySelected(),
              autoPreselectedCategoryId: () => null,
              editedSuggestedNewName: () => null,
            ),
          );
          return;
        }
        if (isClear) {
          _emit(
            _state.copyWith(
              suggestion: suggestion,
              selectedCategory: ExistingCategorySelected(
                categoryId: match.id,
                kind: match.kind,
                name: match.name,
                iconKey: match.iconKey,
              ),
              autoPreselectedCategoryId: () => match.id,
              editedSuggestedNewName: () => null,
              categoryNotice: () => null,
            ),
          );
        } else {
          _emit(
            _state.copyWith(
              suggestion: suggestion,
              selectedCategory: const NoCategorySelected(),
              autoPreselectedCategoryId: () => null,
              editedSuggestedNewName: () => null,
            ),
          );
        }

      case NewCategorySuggestion(:final name, :final iconKey, :final isClear):
        final resolvedName = nextEditedName ?? name;
        if (isClear) {
          _emit(
            _state.copyWith(
              suggestion: suggestion,
              selectedCategory: PendingNewCategorySelected(
                name: resolvedName,
                kind: currentKind,
                iconKey: iconKey,
              ),
              autoPreselectedCategoryId: () => null,
              editedSuggestedNewName: () => nextEditedName,
              categoryNotice: () => null,
            ),
          );
        } else {
          _emit(
            _state.copyWith(
              suggestion: suggestion,
              selectedCategory: const NoCategorySelected(),
              autoPreselectedCategoryId: () => null,
              editedSuggestedNewName: () => nextEditedName,
            ),
          );
        }

      case NoSuggestion():
        _emit(
          _state.copyWith(
            suggestion: suggestion,
            selectedCategory: const NoCategorySelected(),
            autoPreselectedCategoryId: () => null,
            editedSuggestedNewName: () => null,
          ),
        );
    }
  }

  /// Manually selects (or toggles off) an existing saved [category].
  void toggleExistingCategory(Category category) {
    if (_state.isSaving || category.kind != _state.kind.categoryKind) return;
    final current = _state.selectedCategory;
    if (current is ExistingCategorySelected &&
        current.categoryId == category.id) {
      clearCategorySelection();
      return;
    }
    _emit(
      _state.copyWith(
        selectedCategory: ExistingCategorySelected(
          categoryId: category.id,
          kind: category.kind,
          name: category.name,
          iconKey: category.iconKey,
        ),
        userLockedCategory: true,
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Explicitly selects an existing saved [category] (for example from the All
  /// picker sheet) without toggling it off if already selected.
  void selectExistingCategory(Category category) {
    if (_state.isSaving || category.kind != _state.kind.categoryKind) return;
    _emit(
      _state.copyWith(
        selectedCategory: ExistingCategorySelected(
          categoryId: category.id,
          kind: category.kind,
          name: category.name,
          iconKey: category.iconKey,
        ),
        userLockedCategory: true,
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Manually selects (or toggles off) a [NewCategorySuggestion] chip.
  ///
  /// Runs a duplicate check via [suggester] first so an existing category is
  /// reused instead of proposing a near-duplicate.
  void toggleSuggestedNewCategory(
    NewCategorySuggestion suggestion, {
    required List<Category> categories,
    CategorySuggester? suggester,
  }) {
    if (_state.isSaving) return;
    final displayName = _state.editedSuggestedNewName ?? suggestion.name;
    final current = _state.selectedCategory;
    if (current is PendingNewCategorySelected &&
        normalizeCategoryNameKey(current.name) ==
            normalizeCategoryNameKey(displayName)) {
      clearCategorySelection();
      return;
    }

    setCustomOrEditedNewCategory(
      rawName: displayName,
      categories: categories,
      suggester: suggester,
      iconKey: suggestion.iconKey,
      fromSuggestedEdit: _state.editedSuggestedNewName != null,
    );
  }

  /// Validates a user-entered new or edited category name, reusing an existing
  /// non-archived same-kind category if it matches by normalised key, alias,
  /// or near-duplicate rules.
  ({bool ok, String? error, Category? reusedExisting, String? notice})
  setCustomOrEditedNewCategory({
    required String rawName,
    required List<Category> categories,
    CategorySuggester? suggester,
    String? iconKey,
    bool fromSuggestedEdit = false,
  }) {
    final trimmed = rawName.trim();
    final nameKey = normalizeCategoryNameKey(trimmed);
    if (trimmed.isEmpty || nameKey.isEmpty) {
      return (
        ok: false,
        error: 'Enter a category name.',
        reusedExisting: null,
        notice: null,
      );
    }

    final targetKind = _state.kind.categoryKind;
    if (targetKind == null) {
      return (
        ok: false,
        error: 'Transfers cannot have a category.',
        reusedExisting: null,
        notice: null,
      );
    }
    final existing = findMatchingCategoryForName(
      rawName: trimmed,
      kind: targetKind,
      categories: categories,
      suggester: suggester,
    );

    if (existing != null) {
      final notice = "Using existing '${existing.name}'";
      _emit(
        _state.copyWith(
          selectedCategory: ExistingCategorySelected(
            categoryId: existing.id,
            kind: existing.kind,
            name: existing.name,
            iconKey: existing.iconKey,
          ),
          userLockedCategory: true,
          categoryNotice: () => notice,
          errorMessage: () => null,
        ),
      );
      return (ok: true, error: null, reusedExisting: existing, notice: notice);
    }

    _emit(
      _state.copyWith(
        selectedCategory: PendingNewCategorySelected(
          name: trimmed,
          kind: targetKind,
          iconKey: iconKey,
        ),
        editedSuggestedNewName: fromSuggestedEdit
            ? () => trimmed
            : () => _state.editedSuggestedNewName,
        userLockedCategory: true,
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
    return (ok: true, error: null, reusedExisting: null, notice: null);
  }

  /// Pure helper for live duplicate preview inside the `+ New` / Edit sheet.
  static Category? findMatchingCategoryForName({
    required String rawName,
    required CategoryKind kind,
    required List<Category> categories,
    CategorySuggester? suggester,
  }) {
    final nameKey = normalizeCategoryNameKey(rawName);
    if (nameKey.isEmpty) return null;

    for (final c in categories) {
      if (!c.isArchived && c.kind == kind && c.nameKey == nameKey) {
        return c;
      }
    }
    return suggester?.findExistingMatch(
      name: rawName,
      kind: kind,
      categories: categories,
    );
  }

  /// Clears category selection back to "Needs category" and locks auto-changes
  /// for the remainder of this sheet session.
  void clearCategorySelection() {
    if (_state.isSaving) return;
    _emit(
      _state.copyWith(
        selectedCategory: const NoCategorySelected(),
        userLockedCategory: true,
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Builds a [TransactionDraft] and validates it against domain rules.
  ({
    TransactionDraft? draft,
    NewCategoryInput? newCategory,
    String? rejectedCategoryId,
    String? error,
  })
  buildValidatedDraft() {
    final amount = _state.validPositiveAmount;
    if (amount == null) {
      return (
        draft: null,
        newCategory: null,
        rejectedCategoryId: null,
        error: 'Enter an amount',
      );
    }

    final accountId = _state.selectedAccountId;
    if (accountId == null || accountId.isEmpty) {
      return (
        draft: null,
        newCategory: null,
        rejectedCategoryId: null,
        error: 'Select an account',
      );
    }

    if (_state.occurredOn.compareTo(kMinTransactionDate) < 0) {
      return (
        draft: null,
        newCategory: null,
        rejectedCategoryId: null,
        error: 'Choose a date from 1 Jan 2000 onward.',
      );
    }
    if (_state.occurredOn.compareTo(today) > 0) {
      return (
        draft: null,
        newCategory: null,
        rejectedCategoryId: null,
        error: 'Future dates are not allowed.',
      );
    }

    final isTransfer = _state.kind == AddTransactionKind.transfer;
    final toAccountId = isTransfer ? _state.toAccountId : null;
    if (isTransfer && (toAccountId == null || toAccountId == accountId)) {
      return (
        draft: null,
        newCategory: null,
        rejectedCategoryId: null,
        error: 'Choose a different destination account for a transfer.',
      );
    }

    final selected = _state.selectedCategory;
    final String? categoryId;
    final NewCategoryInput? newCategory;
    if (isTransfer) {
      categoryId = null;
      newCategory = null;
    } else {
      switch (selected) {
        case NoCategorySelected():
          categoryId = null;
          newCategory = null;
        case ExistingCategorySelected(categoryId: final id):
          categoryId = id;
          newCategory = null;
        case PendingNewCategorySelected(:final name, :final iconKey):
          categoryId = null;
          newCategory = NewCategoryInput(name: name, iconKey: iconKey);
      }
    }

    final rejectedCategoryId = isTransfer
        ? null
        : _state.rejectedCategoryIdForSave;

    final baseline = _state.editingBaseline;
    final draft = TransactionDraft(
      id: baseline?.id,
      type: _state.kind.transactionType,
      status: baseline?.status ?? TransactionStatus.confirmed,
      amount: amount,
      occurredOn: _state.occurredOn,
      occurredTime: baseline?.occurredTime,
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      note: _state.note.trim(),
      source: baseline?.source ?? TransactionSource.manual,
      rejectedCategoryId: rejectedCategoryId,
    );

    final errors = TransactionValidator.validateDraftShape(
      draft,
      newCategoryName: newCategory?.name,
    );
    if (errors.isNotEmpty) {
      return (
        draft: null,
        newCategory: null,
        rejectedCategoryId: null,
        error: describeTransactionValidationError(errors.first),
      );
    }

    return (
      draft: draft,
      newCategory: newCategory,
      rejectedCategoryId: rejectedCategoryId,
      error: null,
    );
  }

  /// Validates and atomically persists the transaction (and any pending new
  /// category). Preserves all entered fields on failure.
  Future<SaveTransactionResult> save() async {
    if (_state.isSaving) {
      return const SaveTransactionFailure(
        [],
        message: 'Save already in progress.',
      );
    }

    final built = buildValidatedDraft();
    if (built.draft == null) {
      final msg = built.error ?? 'Could not save transaction.';
      _emit(_state.copyWith(errorMessage: () => msg));
      return SaveTransactionFailure(const [], message: msg);
    }

    _emit(_state.copyWith(isSaving: true, errorMessage: () => null));
    try {
      final result = await transactionRepository.saveTransaction(
        built.draft!,
        newCategory: built.newCategory,
        rejectedCategoryId: built.rejectedCategoryId,
      );
      if (result is SaveTransactionFailure) {
        _emit(
          _state.copyWith(isSaving: false, errorMessage: () => result.message),
        );
      } else {
        _emit(_state.copyWith(isSaving: false, errorMessage: () => null));
      }
      return result;
    } catch (_) {
      const msg = 'Could not save transaction. Your entry is still here.';
      _emit(_state.copyWith(isSaving: false, errorMessage: () => msg));
      return const SaveTransactionFailure([], message: msg);
    }
  }

  void dispose() {
    _listeners.clear();
  }
}
