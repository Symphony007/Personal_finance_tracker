import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/transactions/add_transaction_logic.dart';

/// Riverpod adapter around [AddTransactionLogic] for the Add transaction sheet.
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

    final logic = AddTransactionLogic(
      transactionRepository: txRepo,
      clock: clock,
      initialAccounts: accounts,
      initialMostRecentTransaction: recent.firstOrNull,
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

  void setKind(AddTransactionKind kind) => logic.setKind(kind);

  bool setDate(LocalDate date) => logic.setDate(date);

  void selectAccount(String accountId) => logic.selectAccount(accountId);

  void setNote(String note) => logic.setNote(note);

  Future<SaveTransactionResult> save() => logic.save();
}

/// Auto-disposed controller provider scoped to an open Add transaction sheet.
final addTransactionControllerProvider =
    NotifierProvider.autoDispose<AddTransactionController, AddTransactionState>(
      AddTransactionController.new,
    );
