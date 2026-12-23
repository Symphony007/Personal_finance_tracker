import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/suggester/suggester.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';
import 'package:koshya/ui/tokens/tokens.dart';

/// Optional launch seed passed into an open Add/Edit transaction sheet.
class AddTransactionSeed {
  const AddTransactionSeed({
    this.initialKind = AddTransactionKind.spent,
    this.editingTransaction,
    this.editingCategory,
  });

  final AddTransactionKind initialKind;
  final Transaction? editingTransaction;
  final Category? editingCategory;
}

/// Scoped launch seed overridden inside `showAddTransactionSheet`.
final addTransactionSeedProvider = Provider<AddTransactionSeed?>((ref) => null);

/// Riverpod adapter around [AddTransactionLogic] for the Add/Edit sheet.
///
/// Debounces description suggestions at ~150 ms ([KMotion.fastIn]) and calls
/// strictly through the [CategorySuggester] abstraction.
class AddTransactionController extends Notifier<AddTransactionState> {
  AddTransactionLogic? _logic;
  Timer? _suggestDebounce;
  int _suggestSeq = 0;

  AddTransactionLogic get logic => _logic!;

  @override
  AddTransactionState build() {
    _suggestDebounce?.cancel();
    _logic?.dispose();

    final clock = ref.read(clockProvider);
    final txRepo = ref.read(transactionRepositoryProvider);
    final accounts = ref.read(accountsStreamProvider).asData?.value ?? const [];
    final recent =
        ref.read(recentTransactionsProvider(1)).asData?.value ?? const [];
    final seed = ref.read(addTransactionSeedProvider);

    final logic = AddTransactionLogic(
      transactionRepository: txRepo,
      clock: clock,
      initialAccounts: accounts,
      initialMostRecentTransaction: recent.firstOrNull,
      initialKind: seed?.initialKind ?? AddTransactionKind.spent,
      editingTransaction: seed?.editingTransaction,
      editingCategory: seed?.editingCategory,
    );
    _logic = logic;

    void syncDefaults() {
      final latestAccounts =
          ref.read(accountsStreamProvider).asData?.value ?? const [];
      final latestRecent =
          ref.read(recentTransactionsProvider(1)).asData?.value ?? const [];
      logic.applyContextDefaults(
        accounts: latestAccounts,
        mostRecentTransaction: latestRecent.firstOrNull,
      );
    }

    ref.listen<AsyncValue<List<Account>>>(
      accountsStreamProvider,
      (_, _) => syncDefaults(),
    );
    ref.listen<AsyncValue<List<Transaction>>>(
      recentTransactionsProvider(1),
      (_, _) => syncDefaults(),
    );
    // Keep categories and suggester subscribed while the sheet is open.
    ref.listen<AsyncValue<List<Category>>>(
      categoriesStreamProvider,
      (_, _) => _scheduleSuggestionRefresh(),
    );
    ref.listen<AsyncValue<CategorySuggester>>(
      categorySuggesterProvider,
      (_, _) => _scheduleSuggestionRefresh(),
    );

    void onLogicChanged(AddTransactionState next) {
      state = next;
    }

    logic.addListener(onLogicChanged);
    ref.onDispose(() {
      _suggestDebounce?.cancel();
      logic.removeListener(onLogicChanged);
      logic.dispose();
    });

    return logic.state;
  }

  void _scheduleSuggestionRefresh() {
    _suggestDebounce?.cancel();
    // 150 ms debounce using the existing fast-in motion token.
    _suggestDebounce = Timer(KMotion.fastIn, () {
      unawaited(refreshSuggestionNow());
    });
  }

  /// Immediately runs the configured [CategorySuggester] for the current note
  /// and kind against real saved categories and learned keyword hints.
  Future<void> refreshSuggestionNow() async {
    final activeLogic = _logic;
    if (activeLogic == null) return;

    final requestId = ++_suggestSeq;
    final note = activeLogic.state.note;
    final kind = activeLogic.state.kind.categoryKind;
    if (kind == null) return;
    final tokens = normalizeDescription(note).tokens;
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];

    if (tokens.isEmpty) {
      if (_suggestSeq == requestId) {
        activeLogic.applySuggestion(
          suggestion: const NoSuggestion(),
          categories: categories,
        );
      }
      return;
    }

    final CategorySuggester suggester;
    try {
      suggester = await ref.read(categorySuggesterProvider.future);
    } catch (_) {
      return;
    }

    final hints = await ref
        .read(keywordHintRepositoryProvider)
        .getHintsForTokens(tokens);

    if (_suggestSeq != requestId || _logic != activeLogic) return;
    final latestCategories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final latestNote = activeLogic.state.note;
    final latestKind = activeLogic.state.kind.categoryKind;
    if (latestNote != note || latestKind != kind) return;

    final suggestion = suggester.suggest(
      description: latestNote,
      kind: kind,
      categories: latestCategories,
      hints: hints,
    );
    activeLogic.applySuggestion(
      suggestion: suggestion,
      categories: latestCategories,
    );
  }

  void pressKey(AmountKeypadKey key) => logic.pressKey(key);

  void setKind(AddTransactionKind kind) {
    final changed = logic.state.kind != kind;
    final accounts =
        ref.read(accountsStreamProvider).asData?.value ?? const <Account>[];
    logic.setKind(kind, accounts: accounts);
    if (changed) {
      _suggestDebounce?.cancel();
      if (kind.categoryKind != null) {
        unawaited(refreshSuggestionNow());
      }
    }
  }

  bool setDate(LocalDate date) => logic.setDate(date);

  void selectAccount(String accountId) => logic.selectAccount(accountId);

  void selectToAccount(String accountId) => logic.selectToAccount(accountId);

  void swapTransferAccounts() => logic.swapTransferAccounts();

  void setNote(String note) {
    final previous = logic.state.note;
    logic.setNote(note);
    if (logic.state.note != previous) {
      _scheduleSuggestionRefresh();
    }
  }

  void toggleExistingCategory(Category category) =>
      logic.toggleExistingCategory(category);

  void selectExistingCategory(Category category) =>
      logic.selectExistingCategory(category);

  void toggleSuggestedNewCategory(NewCategorySuggestion suggestion) {
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final suggester = ref.read(categorySuggesterProvider).asData?.value;
    logic.toggleSuggestedNewCategory(
      suggestion,
      categories: categories,
      suggester: suggester,
    );
  }

  void clearCategorySelection() => logic.clearCategorySelection();

  ({bool ok, String? error, Category? reusedExisting, String? notice})
  applyCustomOrEditedNewCategory(
    String rawName, {
    String? iconKey,
    bool fromSuggestedEdit = false,
  }) {
    final categories =
        ref.read(categoriesStreamProvider).asData?.value ?? const <Category>[];
    final suggester = ref.read(categorySuggesterProvider).asData?.value;
    return logic.setCustomOrEditedNewCategory(
      rawName: rawName,
      categories: categories,
      suggester: suggester,
      iconKey: iconKey,
      fromSuggestedEdit: fromSuggestedEdit,
    );
  }

  Future<SaveTransactionResult> save() => logic.save();
}

/// Auto-disposed controller provider scoped to an open Add transaction sheet.
final addTransactionControllerProvider =
    NotifierProvider.autoDispose<AddTransactionController, AddTransactionState>(
      AddTransactionController.new,
    );
