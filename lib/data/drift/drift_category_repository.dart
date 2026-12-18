import 'package:drift/drift.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/category_repository.dart';
import 'package:koshya/domain/models/models.dart';

/// Drift-backed read-only implementation of [CategoryRepository].
class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db);

  final KoshyaDatabase _db;

  @override
  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    final query = _db.select(_db.categories);
    query.where((t) {
      Expression<bool> pred = const Constant(true);
      if (kind != null) {
        pred = pred & t.kind.equals(kind.name);
      }
      if (!includeArchived) {
        pred = pred & t.archivedAt.isNull();
      }
      return pred;
    });
    query.orderBy([(t) => OrderingTerm.asc(t.name.lower())]);
    return query.watch().map(
      (rows) => List.unmodifiable(rows.map(categoryFromRow)),
    );
  }

  @override
  Future<Category?> getById(String id) async {
    final row = await (_db.select(
      _db.categories,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : categoryFromRow(row);
  }

  @override
  Stream<List<CategoryUsage>> watchUsage({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    final whereClauses = <String>[];
    final variables = <Variable<Object>>[];

    if (kind != null) {
      whereClauses.add('c.kind = ?');
      variables.add(Variable.withString(kind.name));
    }
    if (!includeArchived) {
      whereClauses.add('c.archived_at IS NULL');
    }

    final whereSql = whereClauses.isEmpty
        ? ''
        : 'WHERE ${whereClauses.join(' AND ')}';

    final sql =
        '''
      SELECT
        c.id,
        c.kind,
        c.name,
        c.name_key,
        c.icon_key,
        c.created_at,
        c.archived_at,
        COUNT(t.id) AS use_count,
        MAX(t.occurred_on) AS last_used_on
      FROM category c
      LEFT JOIN transactions t
        ON t.category_id = c.id
       AND t.deleted_at IS NULL
       AND t.status = 'confirmed'
      $whereSql
      GROUP BY c.id
      ORDER BY use_count DESC, last_used_on DESC, lower(c.name) ASC
    ''';

    return _db
        .customSelect(
          sql,
          variables: variables,
          readsFrom: {_db.categories, _db.transactions},
        )
        .watch()
        .map((rows) {
          return List.unmodifiable(
            rows.map((row) {
              final archivedRaw = row.readNullable<String>('archived_at');
              final lastUsedRaw = row.readNullable<String>('last_used_on');
              final category = Category(
                id: row.read<String>('id'),
                kind: CategoryKind.values.byName(row.read<String>('kind')),
                name: row.read<String>('name'),
                nameKey: row.read<String>('name_key'),
                iconKey: row.readNullable<String>('icon_key'),
                createdAt: DateTime.parse(row.read<String>('created_at'))
                    .toUtc(),
                archivedAt: archivedRaw == null
                    ? null
                    : DateTime.parse(archivedRaw).toUtc(),
              );
              return CategoryUsage(
                category: category,
                useCount: row.read<int>('use_count'),
                lastUsedOn: lastUsedRaw == null
                    ? null
                    : LocalDate.parse(lastUsedRaw),
              );
            }),
          );
        });
  }
}
