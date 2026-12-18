import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/clock.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';

/// Entry direction supported by the Phase 2 Add transaction sheet.
enum AddTransactionKind {
  spent,
  received;

  TransactionType get transactionType => switch (this) {
    AddTransactionKind.spent => TransactionType.expense,
    AddTransactionKind.received => TransactionType.income,
  };

  String get label => switch (this) {
    AddTransactionKind.spent => 'Spent',
    AddTransactionKind.received => 'Received',
  };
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

/// Immutable state for adding a Spent or Received transaction.
class AddTransactionState {
  const AddTransactionState({
    this.amountInput = '',
    this.kind = AddTransactionKind.spent,
    required this.occurredOn,
    this.selectedAccountId,
    this.note = '',
    this.isSaving = false,
    this.errorMessage,
    this.userPickedAccount = false,
  });

  final String amountInput;
  final AddTransactionKind kind;
  final LocalDate occurredOn;
  final String? selectedAccountId;
  final String note;
  final bool isSaving;
  final String? errorMessage;
  final bool userPickedAccount;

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

  /// True when the user has entered an amount or non-empty description.
  bool get hasUnsavedChanges =>
      amountInput.isNotEmpty || note.trim().isNotEmpty;

  /// True when all inputs satisfy submission constraints.
  bool get canSave =>
      !isSaving && validPositiveAmount != null && selectedAccountId != null;

  /// Plain-language reason shown when Save is disabled (guideline U2).
  String? get saveDisabledReason {
    if (isSaving) return null;
    if (validPositiveAmount == null) return 'Enter an amount';
    if (selectedAccountId == null) return 'Select an account';
    return null;
  }

  AddTransactionState copyWith({
    String? amountInput,
    AddTransactionKind? kind,
    LocalDate? occurredOn,
    String? Function()? selectedAccountId,
    String? note,
    bool? isSaving,
    String? Function()? errorMessage,
    bool? userPickedAccount,
  }) {
    return AddTransactionState(
      amountInput: amountInput ?? this.amountInput,
      kind: kind ?? this.kind,
      occurredOn: occurredOn ?? this.occurredOn,
      selectedAccountId: selectedAccountId != null
          ? selectedAccountId()
          : this.selectedAccountId,
      note: note ?? this.note,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      userPickedAccount: userPickedAccount ?? this.userPickedAccount,
    );
  }
}

/// Pure, Flutter-free business logic for adding a transaction.
///
/// Manages keypad edits, Spend/Receive toggle, date bounds (`2000-01-01` to
/// `clock.today()`), Cash/UPI default account resolution, draft validation, and
/// atomic repository persistence.
class AddTransactionLogic {
  AddTransactionLogic({
    required this.transactionRepository,
    required Clock clock,
    List<Account> initialAccounts = const [],
    Transaction? initialMostRecentTransaction,
  }) : _clock = clock,
       _state = AddTransactionState(
         occurredOn: clock.today(),
         selectedAccountId: resolveDefaultAccountId(
           accounts: initialAccounts,
           mostRecentTransaction: initialMostRecentTransaction,
         ),
       );

  final TransactionRepository transactionRepository;
  final Clock _clock;
  final Set<void Function(AddTransactionState)> _listeners = {};
  AddTransactionState _state;

  AddTransactionState get state => _state;

  LocalDate get today => _clock.today();
  LocalDate get minDate => kMinTransactionDate;
  LocalDate get maxDate => _clock.today();

  /// Registers a listener invoked whenever [state] changes.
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
  ///
  /// Uses the account of [mostRecentTransaction] when it matches an active
  /// Cash or UPI account, otherwise picks Cash, falling back to the first
  /// active Cash/UPI account or `null` if none exist.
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

    if (_state.userPickedAccount && currentStillValid) {
      return;
    }

    final resolved = resolveDefaultAccountId(
      accounts: accounts,
      mostRecentTransaction: mostRecentTransaction,
    );
    if (resolved != _state.selectedAccountId) {
      _emit(_state.copyWith(selectedAccountId: () => resolved));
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

  /// Switches between Spent and Received.
  void setKind(AddTransactionKind kind) {
    if (_state.isSaving || _state.kind == kind) return;
    _emit(_state.copyWith(kind: kind, errorMessage: () => null));
  }

  /// Sets [occurredOn] if it falls within `[kMinTransactionDate, today]`.
  ///
  /// Returns `false` and records a user-facing error if out of bounds.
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

  /// Builds a [TransactionDraft] and validates it against domain rules.
  ({TransactionDraft? draft, String? error}) buildValidatedDraft() {
    final amount = _state.validPositiveAmount;
    if (amount == null) {
      return (draft: null, error: 'Enter an amount');
    }

    final accountId = _state.selectedAccountId;
    if (accountId == null || accountId.isEmpty) {
      return (draft: null, error: 'Select an account');
    }

    if (_state.occurredOn.compareTo(kMinTransactionDate) < 0) {
      return (draft: null, error: 'Choose a date from 1 Jan 2000 onward.');
    }
    if (_state.occurredOn.compareTo(today) > 0) {
      return (draft: null, error: 'Future dates are not allowed.');
    }

    final draft = TransactionDraft(
      type: _state.kind.transactionType,
      status: TransactionStatus.confirmed,
      amount: amount,
      occurredOn: _state.occurredOn,
      accountId: accountId,
      categoryId: null, // Needs category in Phase 2 Step 1 (no suggester yet).
      note: _state.note.trim(),
      source: TransactionSource.manual,
    );

    final errors = TransactionValidator.validateDraftShape(draft);
    if (errors.isNotEmpty) {
      return (
        draft: null,
        error: describeTransactionValidationError(errors.first),
      );
    }

    return (draft: draft, error: null);
  }

  /// Validates and atomically persists the transaction.
  ///
  /// Preserves all entered fields on failure and exposes [errorMessage] so
  /// user input is never lost silently.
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
      final result = await transactionRepository.saveTransaction(built.draft!);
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
