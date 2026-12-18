import 'package:drift/drift.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/account_repository.dart';
import 'package:koshya/domain/models/models.dart';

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
      (t) => OrderingTerm.asc(t.name),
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
                (t) => OrderingTerm.asc(t.name),
              ]))
              .get();
      return List.unmodifiable(all.map(accountFromRow));
    });
  }
}
