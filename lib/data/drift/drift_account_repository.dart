import 'package:drift/drift.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

/// Drift-backed implementation of [AccountRepository].
class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db);

  final KoshyaDatabase _db;

  @override
  Stream<List<Account>> watchAccounts({bool includeArchived = false}) {
    final query = _db.select(_db.accounts);
    if (!includeArchived) {
      query.where((t) => t.archivedAt.isNull());
    }
    query.orderBy([
      (t) => OrderingTerm.asc(t.kind),
      (t) => OrderingTerm.asc(t.name.lower()),
    ]);
    return query.watch().map(
      (rows) => List.unmodifiable(rows.map(accountFromRow)),
    );
  }

  @override
  Future<Account?> getById(String id) async {
    final row = await (_db.select(
      _db.accounts,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : accountFromRow(row);
  }

  @override
  Future<List<Account>> ensureDefaults() async {
    return _db.transaction(() async {
      final existing = await _db.select(_db.accounts).get();
      final hasCash = existing.any((a) => a.kind == AccountKind.cash.name);
      final hasUpi = existing.any((a) => a.kind == AccountKind.upi.name);

      if (!hasCash) {
        await _db
            .into(_db.accounts)
            .insert(
              AccountsCompanion.insert(
                id: _db.idGenerator.nextId(),
                name: 'Cash',
                kind: AccountKind.cash.name,
                openingPaise: 0,
              ),
            );
      }
      if (!hasUpi) {
        await _db
            .into(_db.accounts)
            .insert(
              AccountsCompanion.insert(
                id: _db.idGenerator.nextId(),
                name: 'UPI',
                kind: AccountKind.upi.name,
                openingPaise: 0,
              ),
            );
      }

      final all =
          await (_db.select(_db.accounts)..orderBy([
                (t) => OrderingTerm.asc(t.kind),
                (t) => OrderingTerm.asc(t.name.lower()),
              ]))
              .get();
      return List.unmodifiable(all.map(accountFromRow));
    });
  }

  @override
  Future<AccountActionResult> createAccount({
    required String name,
    required AccountKind kind,
    required Money openingBalance,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return Future.value(
        const AccountActionFailure(
          AccountErrorKind.emptyName,
          'Enter an account name.',
        ),
      );
    }
    return _db.transaction(() async {
      final all = await _db.select(_db.accounts).get();
      final lower = trimmed.toLowerCase();
      if (all.any((a) => a.name.trim().toLowerCase() == lower)) {
        return const AccountActionFailure(
          AccountErrorKind.duplicateName,
          'An account with this name already exists.',
        );
      }
      final created = Account(
        id: _db.idGenerator.nextId(),
        name: trimmed,
        kind: kind,
        openingBalance: openingBalance,
      );
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: created.id,
              name: created.name,
              kind: created.kind.name,
              openingPaise: created.openingBalance.paise,
            ),
          );
      return AccountActionSuccess(created);
    });
  }

  @override
  Future<AccountActionResult> updateAccount({
    required String id,
    required String name,
    required Money openingBalance,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return Future.value(
        const AccountActionFailure(
          AccountErrorKind.emptyName,
          'Enter an account name.',
        ),
      );
    }
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      final all = await _db.select(_db.accounts).get();
      final lower = trimmed.toLowerCase();
      if (all.any((a) => a.id != id && a.name.trim().toLowerCase() == lower)) {
        return const AccountActionFailure(
          AccountErrorKind.duplicateName,
          'An account with this name already exists.',
        );
      }
      await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
        AccountsCompanion(
          name: Value(trimmed),
          openingPaise: Value(openingBalance.paise),
        ),
      );
      return AccountActionSuccess(
        accountFromRow(existing)
            .copyWith(name: trimmed, openingBalance: openingBalance),
      );
    });
  }

  @override
  Future<AccountActionResult> archiveAccount(String id) {
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      if (existing.archivedAt != null) {
        return AccountActionSuccess(accountFromRow(existing));
      }
      final activeRows = await (_db.select(
        _db.accounts,
      )..where((t) => t.archivedAt.isNull())).get();
      if (activeRows.length <= 1) {
        return const AccountActionFailure(
          AccountErrorKind.cannotArchiveLastActive,
          'Keep at least one active account.',
        );
      }
      final now = _db.clock.nowUtc();
      await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
        AccountsCompanion(archivedAt: Value(now.toIso8601String())),
      );
      return AccountActionSuccess(
        accountFromRow(existing).copyWith(archivedAt: () => now),
      );
    });
  }

  @override
  Future<AccountActionResult> unarchiveAccount(String id) {
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      if (existing.archivedAt == null) {
        return AccountActionSuccess(accountFromRow(existing));
      }
      await (_db.update(_db.accounts)..where((t) => t.id.equals(id))).write(
        const AccountsCompanion(archivedAt: Value(null)),
      );
      return AccountActionSuccess(
        accountFromRow(existing).copyWith(archivedAt: () => null),
      );
    });
  }

  @override
  Future<AccountActionResult> deleteAccountIfUnused(String id) {
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.accounts,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        return const AccountActionFailure(
          AccountErrorKind.notFound,
          'Account not found.',
        );
      }
      final activeRows = await (_db.select(
        _db.accounts,
      )..where((t) => t.archivedAt.isNull())).get();
      if (existing.archivedAt == null && activeRows.length <= 1) {
        return const AccountActionFailure(
          AccountErrorKind.cannotArchiveLastActive,
          'Keep at least one active account.',
        );
      }
      final usedCount =
          await (_db.select(_db.transactions)
                ..where(
                  (t) => t.accountId.equals(id) | t.toAccountId.equals(id),
                )
                ..limit(1))
              .get();
      if (usedCount.isNotEmpty) {
        return const AccountActionFailure(
          AccountErrorKind.cannotDeleteWithRecords,
          'Accounts with transactions cannot be deleted. Archive it instead.',
        );
      }
      await (_db.delete(_db.accounts)..where((t) => t.id.equals(id))).go();
      return const AccountActionSuccess(null);
    });
  }
}
