import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';
import 'package:koshya/domain/storage_error.dart';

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

/// Category selection state inside the Add/Edit transaction sheet.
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
    this.restoreIfArchived = false,
  });

  final String categoryId;
  final CategoryKind kind;
  final String name;
  final String? iconKey;
  final bool restoreIfArchived;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExistingCategorySelected &&
          other.categoryId == categoryId &&
          other.kind == kind &&
          other.name == name &&
          other.iconKey == iconKey &&
          other.restoreIfArchived == restoreIfArchived);

  @override
  int get hashCode =>
      Object.hash(categoryId, kind, name, iconKey, restoreIfArchived);
}

/// Pending new category (preset or custom) created ONLY when the transaction is
/// saved.
final class PendingNewCategorySelected extends SelectedCategory {
  const PendingNewCategorySelected({
    required this.name,
    required this.kind,
    this.iconKey = kDefaultCustomCategoryIconKey,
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

/// Maximum number of category chips shown directly under the note before
/// `"All categories"`.
const int kMaxQuickCategoryChips = 5;

/// Number of quick category chips filled from ready-made choices on a new
/// install (or while fewer than 4 active categories exist for that kind).
const int kInitialSpentPresetChips = 4;

/// Single item displayed in the quick category chip strip under the note.
sealed class QuickCategoryChipItem {
  const QuickCategoryChipItem();
}

final class QuickExistingCategoryChip extends QuickCategoryChipItem {
  const QuickExistingCategoryChip(this.category);

  final Category category;
}

final class QuickPresetCategoryChip extends QuickCategoryChipItem {
  const QuickPresetCategoryChip(this.preset);

  final CategoryPreset preset;
}

final class QuickPendingCustomCategoryChip extends QuickCategoryChipItem {
  const QuickPendingCustomCategoryChip({required this.name, this.iconKey});

  final String name;
  final String? iconKey;
}

/// Computes the quick category chips shown under the note (at most
/// [kMaxQuickCategoryChips]):
/// - Active categories of the current kind come first (in usage order: recent
///   then frequent then alphabetical).
/// - For **Spent** and **Received**, fills up to [kInitialSpentPresetChips]
///   total chips from ready-made choices not already matching an existing or
///   archived category of that kind.
/// - Ensures the currently selected category (including one picked from
///   `"All categories"`, an archived category on an edited record, or a custom
///   `+ New` category) always appears selected within the 5-chip cap.
List<QuickCategoryChipItem> buildQuickCategoryChips({
  required AddTransactionKind kind,
  required List<Category> activeCategories,
  required List<Category> allCategories,
  required SelectedCategory selected,
}) {
  final targetKind = kind.categoryKind;
  if (targetKind == null) return const <QuickCategoryChipItem>[];

  final isSpent = kind == AddTransactionKind.spent;
  final isReceived = kind == AddTransactionKind.received;
  final sameKindActive = activeCategories
      .where((c) => !c.isArchived && c.kind == targetKind)
      .toList(growable: false);
  final sameKindAll = allCategories
      .where((c) => c.kind == targetKind)
      .toList(growable: false);

  final items = <QuickCategoryChipItem>[];
  final shownCategoryIds = <String>{};
  final shownPresetKeys = <String>{};

  for (final cat in sameKindActive) {
    if (items.length >= kMaxQuickCategoryChips) break;
    if (shownCategoryIds.add(cat.id)) {
      items.add(QuickExistingCategoryChip(cat));
    }
  }

  if ((isSpent || isReceived) && items.length < kInitialSpentPresetChips) {
    final presets = isSpent
        ? availableSpentPresets(sameKindAll)
        : availableReceivedPresets(sameKindAll);
    for (final preset in presets) {
      if (items.length >= kInitialSpentPresetChips) break;
      if (shownPresetKeys.add(preset.nameKey)) {
        items.add(QuickPresetCategoryChip(preset));
      }
    }
  }

  // Ensure whatever is currently selected stays visible among the <= 5 chips.
  switch (selected) {
    case NoCategorySelected():
      break;
    case ExistingCategorySelected(:final categoryId):
      if (!shownCategoryIds.contains(categoryId)) {
        final match = sameKindAll.where((c) => c.id == categoryId).firstOrNull;
        if (match != null) {
          if (items.length >= kMaxQuickCategoryChips) {
            items[items.length - 1] = QuickExistingCategoryChip(match);
          } else {
            items.add(QuickExistingCategoryChip(match));
          }
        }
      }
    case PendingNewCategorySelected(:final name, :final iconKey):
      final pendingKey = normalizeCategoryNameKey(name);
      if (!shownPresetKeys.contains(pendingKey)) {
        final presetList = isSpent
            ? kSpentCategoryPresets
            : (isReceived
                  ? kReceivedCategoryPresets
                  : const <CategoryPreset>[]);
        final matchingPreset = presetList
            .where((p) => p.nameKey == pendingKey)
            .firstOrNull;
        final chipItem = matchingPreset != null
            ? QuickPresetCategoryChip(matchingPreset)
            : QuickPendingCustomCategoryChip(name: name, iconKey: iconKey);
        if (items.length >= kMaxQuickCategoryChips) {
          items[items.length - 1] = chipItem;
        } else {
          items.add(chipItem);
        }
      }
  }

  return List.unmodifiable(items);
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

  /// Optional inline feedback (for example `"Using existing 'Shopping'"`).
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
        selectedCategory is! NoCategorySelected;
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
      categoryNotice: categoryNotice != null
          ? categoryNotice()
          : this.categoryNotice,
      editingBaseline: editingBaseline ?? this.editingBaseline,
    );
  }
}

/// Pure, Flutter-free business logic for adding or editing a transaction.
///
/// Category selection is strictly manual: no suggestions, no auto-preselection,
/// and no keyword-hint learning. Categories (including ready-made Spent
/// choices) are created in the database only when Save commits.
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
    if (_state.isEditing) return;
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
  /// categories (transfers never carry a category, and category kinds stay
  /// separate).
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
  /// Never triggers category suggestions or automatic category changes.
  void setNote(String raw) {
    if (_state.isSaving) return;
    final singleLine = raw.replaceAll('\n', ' ').replaceAll('\r', ' ');
    final bounded = singleLine.length <= kMaxTransactionNoteLength
        ? singleLine
        : singleLine.substring(0, kMaxTransactionNoteLength);
    if (bounded == _state.note && _state.errorMessage == null) return;
    _emit(_state.copyWith(note: bounded, errorMessage: () => null));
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
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Explicitly selects an existing saved [category] without toggling it off.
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
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Toggles a ready-made choice (never persisted until Save).
  void togglePresetCategory(
    CategoryPreset preset, {
    required List<Category> categories,
  }) {
    if (_state.isSaving || _state.kind.categoryKind == null) return;
    final current = _state.selectedCategory;
    if (current is PendingNewCategorySelected &&
        normalizeCategoryNameKey(current.name) == preset.nameKey) {
      clearCategorySelection();
      return;
    }
    setCustomNewCategory(
      rawName: preset.name,
      categories: categories,
      iconKey: preset.iconKey,
    );
  }

  /// Explicitly selects a ready-made choice from the picker sheet.
  void selectPresetCategory(
    CategoryPreset preset, {
    required List<Category> categories,
  }) {
    if (_state.isSaving || _state.kind.categoryKind == null) return;
    setCustomNewCategory(
      rawName: preset.name,
      categories: categories,
      iconKey: preset.iconKey,
    );
  }

  /// Validates a user-entered new category name, reusing an existing
  /// same-kind category (including archived, with an explicit notice) if it
  /// matches by exact normalized key or clear equivalent alias. Custom
  /// categories default to `'tag'` unless the user explicitly chose another
  /// [iconKey].
  ({bool ok, String? error, Category? reusedExisting, String? notice})
  setCustomNewCategory({
    required String rawName,
    required List<Category> categories,
    String? iconKey,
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

    final existing = findDuplicateCategoryForName(
      rawName: trimmed,
      kind: targetKind,
      categories: categories,
      includeArchived: true,
    );

    if (existing != null) {
      final notice = existing.isArchived
          ? "Matches archived '${existing.name}' (will restore on Save)"
          : "Using existing '${existing.name}'";
      _emit(
        _state.copyWith(
          selectedCategory: ExistingCategorySelected(
            categoryId: existing.id,
            kind: existing.kind,
            name: existing.name,
            iconKey: existing.iconKey,
            restoreIfArchived: existing.isArchived,
          ),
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
          iconKey: iconKey ?? kDefaultCustomCategoryIconKey,
        ),
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
    return (ok: true, error: null, reusedExisting: null, notice: null);
  }

  /// Clears category selection back to "Needs category".
  void clearCategorySelection() {
    if (_state.isSaving) return;
    _emit(
      _state.copyWith(
        selectedCategory: const NoCategorySelected(),
        categoryNotice: () => null,
        errorMessage: () => null,
      ),
    );
  }

  /// Builds a [TransactionDraft] and validates it against domain rules.
  ({TransactionDraft? draft, NewCategoryInput? newCategory, String? error})
  buildValidatedDraft() {
    final amount = _state.validPositiveAmount;
    if (amount == null) {
      return (draft: null, newCategory: null, error: 'Enter an amount');
    }

    final accountId = _state.selectedAccountId;
    if (accountId == null || accountId.isEmpty) {
      return (draft: null, newCategory: null, error: 'Select an account');
    }

    if (_state.occurredOn.compareTo(kMinTransactionDate) < 0) {
      return (
        draft: null,
        newCategory: null,
        error: 'Choose a date from 1 Jan 2000 onward.',
      );
    }
    if (_state.occurredOn.compareTo(today) > 0) {
      return (
        draft: null,
        newCategory: null,
        error: 'Future dates are not allowed.',
      );
    }

    final isTransfer = _state.kind == AddTransactionKind.transfer;
    final toAccountId = isTransfer ? _state.toAccountId : null;
    if (isTransfer && (toAccountId == null || toAccountId == accountId)) {
      return (
        draft: null,
        newCategory: null,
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
        case ExistingCategorySelected(
          categoryId: final id,
          name: final name,
          iconKey: final iconKey,
          restoreIfArchived: final restoreIfArchived,
        ):
          if (restoreIfArchived) {
            categoryId = null;
            newCategory = NewCategoryInput(
              name: name,
              iconKey: iconKey ?? kDefaultCustomCategoryIconKey,
            );
          } else {
            categoryId = id;
            newCategory = null;
          }
        case PendingNewCategorySelected(:final name, :final iconKey):
          categoryId = null;
          newCategory = NewCategoryInput(
            name: name,
            iconKey: iconKey ?? kDefaultCustomCategoryIconKey,
          );
      }
    }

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
    );

    final errors = TransactionValidator.validateDraftShape(
      draft,
      newCategoryName: newCategory?.name,
    );
    if (errors.isNotEmpty) {
      return (
        draft: null,
        newCategory: null,
        error: describeTransactionValidationError(errors.first),
      );
    }

    return (draft: draft, newCategory: newCategory, error: null);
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
      );
      if (result is SaveTransactionFailure) {
        _emit(
          _state.copyWith(isSaving: false, errorMessage: () => result.message),
        );
      } else {
        _emit(_state.copyWith(isSaving: false, errorMessage: () => null));
      }
      return result;
    } catch (error) {
      final msg = describeStorageWriteError(
        error,
        fallback: 'Could not save transaction. Your entry is still here.',
      );
      _emit(_state.copyWith(isSaving: false, errorMessage: () => msg));
      return SaveTransactionFailure(const [], message: msg);
    }
  }

  void dispose() {
    _listeners.clear();
  }
}
