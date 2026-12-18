import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// In-memory implementation of [AccountRepository].
class InMemoryAccountRepository implements AccountRepository {
  InMemoryAccountRepository(this._store);

  final InMemoryDataStore _store;

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    return _store.watch(() {
      final list =
          _store.accounts.values
              .where((a) => includeArchived || !a.isArchived)
              .toList()
            ..sort((a, b) => a.kind.index.compareTo(b.kind.index));
      return List.unmodifiable(list);
    });
  }

  @override
  Future<Account?> getById(String id) async => _store.accounts[id];

  @override
  Future<List<Account>> ensureDefaults() async {
    final hasCash = _store.accounts.values.any(
      (a) => a.kind == AccountKind.cash,
    );
    final hasUpi = _store.accounts.values.any((a) => a.kind == AccountKind.upi);

    if (!hasCash || !hasUpi) {
      _store.runInTransaction(() {
        if (!hasCash) {
          final id = _store.idGenerator.nextId();
          _store.accounts[id] = Account(
            id: id,
            name: 'Cash',
            kind: AccountKind.cash,
            openingBalance: Money.zero,
          );
        }
        if (!hasUpi) {
          final id = _store.idGenerator.nextId();
          _store.accounts[id] = Account(
            id: id,
            name: 'UPI',
            kind: AccountKind.upi,
            openingBalance: Money.zero,
          );
        }
      });
    }

    final list = _store.accounts.values.toList()
      ..sort((a, b) => a.kind.index.compareTo(b.kind.index));
    return List.unmodifiable(list);
  }
}
