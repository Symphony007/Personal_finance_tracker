import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/category_presets.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';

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
/// Category choice is strictly manual — no suggestions or keyword hints run.
class AddTransactionController extends Notifier<AddTransactionState> {
  AddTransactionLogic? _logic;

  AddTransactionLogic get logic => _logic!;

  @override
  AddTransactionState build() {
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

    void onLogicChanged(AddTransactionState next) {
      state = next;
    }

    logic.addListener(onLogicChanged);
    ref.onDispose(() {
      logic.removeListener(onLogicChanged);
      logic.dispose();
    });

    return logic.state;
  }

  void pressKey(AmountKeypadKey key) => logic.pressKey(key);

  void setKind(AddTransactionKind kind) {
    final accounts =
        ref.read(accountsStreamProvider).asData?.value ?? const <Account>[];
    logic.setKind(kind, accounts: accounts);
  }

  bool setDate(LocalDate date) => logic.setDate(date);

  void selectAccount(String accountId) => logic.selectAccount(accountId);

  void selectToAccount(String accountId) => logic.selectToAccount(accountId);

  void swapTransferAccounts() => logic.swapTransferAccounts();

  void setNote(String note) => logic.setNote(note);

  void toggleExistingCategory(Category category) =>
      logic.toggleExistingCategory(category);

  void selectExistingCategory(Category category) =>
      logic.selectExistingCategory(category);

  void togglePresetCategory(CategoryPreset preset) {
    final categories =
        ref.read(allCategoriesStreamProvider).asData?.value ??
        ref.read(categoriesStreamProvider).asData?.value ??
        const <Category>[];
    logic.togglePresetCategory(preset, categories: categories);
  }

  void selectPresetCategory(CategoryPreset preset) {
    final categories =
        ref.read(allCategoriesStreamProvider).asData?.value ??
        ref.read(categoriesStreamProvider).asData?.value ??
        const <Category>[];
    logic.selectPresetCategory(preset, categories: categories);
  }

  void clearCategorySelection() => logic.clearCategorySelection();

  ({bool ok, String? error, Category? reusedExisting, String? notice})
  applyCustomNewCategory(String rawName, {String? iconKey}) {
    final categories =
        ref.read(allCategoriesStreamProvider).asData?.value ??
        ref.read(categoriesStreamProvider).asData?.value ??
        const <Category>[];
    return logic.setCustomNewCategory(
      rawName: rawName,
      categories: categories,
      iconKey: iconKey,
    );
  }

  Future<SaveTransactionResult> save() => logic.save();
}

/// Auto-disposed controller provider scoped to an open Add transaction sheet.
final addTransactionControllerProvider =
    NotifierProvider.autoDispose<AddTransactionController, AddTransactionState>(
      AddTransactionController.new,
    );
