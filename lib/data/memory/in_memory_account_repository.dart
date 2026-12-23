import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// In-memory implementation of [AccountRepository].
class InMemoryAccountRepository implements AccountRepository {
  InMemoryAccountRepository(this._store);

  final InMemoryDataStore _store;

  static int _compareAccounts(Account a, Account b) {
    final k = a.kind.index.compareTo(b.kind.index);
    return k != 0 ? k : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    return _store.watch(() {
      final list =
          _store.accounts.values
              .where((a) => includeArchived || !a.isArchived)
              .toList()
            ..sort(_compareAccounts);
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

    final list = _store.accounts.values.toList()..sort(_compareAccounts);
    return List.unmodifiable(list);
  }

  @override
  Future<AccountActionResult> createAccount({
    required String name,
    required AccountKind kind,
    required Money openingBalance,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const AccountActionFailure(
        AccountErrorKind.emptyName,
        'Enter an account name.',
      );
    }
    return _store.runInTransaction(() {
      final lower = trimmed.toLowerCase();
      if (_store.accounts.values.any(
        (a) => a.name.trim().toLowerCase() == lower,
      )) {
        return const AccountActionFailure(
          AccountErrorKind.duplicateName,
          'An account with this name already exists.',
        );
      }
      final created = Account(
        id: _store.idGenerator.nextId(),
        name: trimmed,
        kind: kind,
        openingBalance: openingBalance,
      );
      _store.accounts[created.id] = created;
      return AccountActionSuccess(created);
    });
  }

  @override
  Future<AccountActionResult> updateAccount({
    required String id,
    required String name,
    required Money openingBalance,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const AccountActionFailure(
        AccountErrorKind.emptyName,
        'Enter an account name.',
      );
    }
    return _store.runInTransaction(() {
      final existing = _store.accounts[id];
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      final lower = trimmed.toLowerCase();
      if (_store.accounts.values.any(
        (a) => a.id != id && a.name.trim().toLowerCase() == lower,
      )) {
        return const AccountActionFailure(
          AccountErrorKind.duplicateName,
          'An account with this name already exists.',
        );
      }
      final updated = existing.copyWith(
        name: trimmed,
        openingBalance: openingBalance,
      );
      _store.accounts[id] = updated;
      return AccountActionSuccess(updated);
    });
  }

  @override
  Future<AccountActionResult> archiveAccount(String id) async {
    return _store.runInTransaction(() {
      final existing = _store.accounts[id];
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      if (existing.isArchived) {
        return AccountActionSuccess(existing);
      }
      final activeCount = _store.accounts.values
          .where((a) => !a.isArchived)
          .length;
      if (activeCount <= 1) {
        return const AccountActionFailure(
          AccountErrorKind.cannotArchiveLastActive,
          'Keep at least one active account.',
        );
      }
      final updated = existing.copyWith(
        archivedAt: () => _store.clock.nowUtc(),
      );
      _store.accounts[id] = updated;
      return AccountActionSuccess(updated);
    });
  }

  @override
  Future<AccountActionResult> unarchiveAccount(String id) async {
    return _store.runInTransaction(() {
      final existing = _store.accounts[id];
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      if (!existing.isArchived) {
        return AccountActionSuccess(existing);
      }
      final updated = existing.copyWith(archivedAt: () => null);
      _store.accounts[id] = updated;
      return AccountActionSuccess(updated);
    });
  }

  @override
  Future<AccountActionResult> deleteAccountIfUnused(String id) async {
    return _store.runInTransaction(() {
      final existing = _store.accounts[id];
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      final activeCount = _store.accounts.values
          .where((a) => !a.isArchived)
          .length;
      if (!existing.isArchived && activeCount <= 1) {
        return const AccountActionFailure(
          AccountErrorKind.cannotArchiveLastActive,
          'Keep at least one active account.',
        );
      }
      final isUsed = _store.transactions.values.any(
        (t) => t.accountId == id || t.toAccountId == id,
      );
      if (isUsed) {
        return const AccountActionFailure(
          AccountErrorKind.cannotDeleteWithRecords,
          'Accounts with transactions cannot be deleted. Archive it instead.',
        );
      }
      _store.accounts.remove(id);
      return const AccountActionSuccess(null);
    });
  }
}
