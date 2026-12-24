import 'package:drift/drift.dart';
import 'package:koshya/data/drift/drift_mappers.dart';
import 'package:koshya/data/drift/koshya_database.dart';
import 'package:koshya/data/repositories/category_repository.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';

/// Drift-backed implementation of [CategoryRepository].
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
      ORDER BY last_used_on DESC, use_count DESC, lower(c.name) ASC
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

  @override
  Future<int> countAllTransactions(String categoryId) async {
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM transactions WHERE category_id = ?',
          variables: [Variable.withString(categoryId)],
          readsFrom: {_db.transactions},
        )
        .getSingle();
    return row.read<int>('cnt');
  }

  @override
  Future<CategoryActionResult> renameCategory({
    required String id,
    required String newName,
  }) async {
    final trimmed = newName.trim();
    final nameKey = normalizeCategoryNameKey(trimmed);
    if (trimmed.isEmpty || nameKey.isEmpty) {
      return const CategoryActionFailure(
        CategoryErrorKind.emptyName,
        'Enter a category name.',
      );
    }

    return _db.transaction(() async {
      final existingRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existingRow == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }

      final conflictRow =
          await (_db.select(_db.categories)..where(
                (t) =>
                    t.id.equals(id).not() &
                    t.kind.equals(existingRow.kind) &
                    t.nameKey.equals(nameKey),
              ))
              .getSingleOrNull();
      if (conflictRow != null) {
        final conflict = categoryFromRow(conflictRow);
        return CategoryActionFailure(
          CategoryErrorKind.duplicateName,
          "A category named '${conflict.name}' already exists.",
          conflictingCategory: conflict,
        );
      }

      // Never modifies iconKey or archivedAt.
      await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
        CategoriesCompanion(name: Value(trimmed), nameKey: Value(nameKey)),
      );
      _db.beforeCommitHookForTesting?.call();
      return CategoryActionSuccess(
        categoryFromRow(existingRow).copyWith(name: trimmed, nameKey: nameKey),
      );
    });
  }

  @override
  Future<CategoryActionResult> updateCategoryIcon({
    required String id,
    required String iconKey,
  }) async {
    return _db.transaction(() async {
      final existingRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existingRow == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
        CategoriesCompanion(iconKey: Value(iconKey)),
      );
      _db.beforeCommitHookForTesting?.call();
      return CategoryActionSuccess(
        categoryFromRow(existingRow).copyWith(iconKey: () => iconKey),
      );
    });
  }

  @override
  Future<CategoryActionResult> archiveCategory(String id) async {
    return _db.transaction(() async {
      final existingRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existingRow == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      if (existingRow.archivedAt != null) {
        return CategoryActionSuccess(categoryFromRow(existingRow));
      }
      final now = _db.clock.nowUtc();
      await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
        CategoriesCompanion(archivedAt: Value(now.toIso8601String())),
      );
      _db.beforeCommitHookForTesting?.call();
      return CategoryActionSuccess(
        categoryFromRow(existingRow).copyWith(archivedAt: () => now),
      );
    });
  }

  @override
  Future<CategoryActionResult> unarchiveCategory(String id) async {
    return _db.transaction(() async {
      final existingRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existingRow == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      if (existingRow.archivedAt == null) {
        return CategoryActionSuccess(categoryFromRow(existingRow));
      }
      await (_db.update(_db.categories)..where((t) => t.id.equals(id))).write(
        const CategoriesCompanion(archivedAt: Value(null)),
      );
      _db.beforeCommitHookForTesting?.call();
      return CategoryActionSuccess(
        categoryFromRow(existingRow).copyWith(archivedAt: () => null),
      );
    });
  }

  @override
  Future<CategoryActionResult> mergeCategories({
    required String sourceId,
    required String targetId,
  }) async {
    if (sourceId == targetId) {
      return const CategoryActionFailure(
        CategoryErrorKind.invalidMergeTarget,
        'Choose a different category to merge into.',
      );
    }

    return _db.transaction(() async {
      final sourceRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(sourceId))).getSingleOrNull();
      final targetRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(targetId))).getSingleOrNull();
      if (sourceRow == null || targetRow == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      if (sourceRow.kind != targetRow.kind) {
        return const CategoryActionFailure(
          CategoryErrorKind.kindMismatch,
          'Cannot merge spending and income categories.',
        );
      }

      final nowIso = _db.clock.nowUtc().toIso8601String();
      // Moves ALL transactions referencing sourceId, including soft-deleted and voided.
      final movedCount =
          await (_db.update(
            _db.transactions,
          )..where((t) => t.categoryId.equals(sourceId))).write(
            TransactionsCompanion(
              categoryId: Value(targetId),
              updatedAt: Value(nowIso),
            ),
          );

      // Foreign key ON DELETE CASCADE removes any legacy keyword_hint rows for sourceId.
      await (_db.delete(
        _db.categories,
      )..where((t) => t.id.equals(sourceId))).go();

      _db.beforeCommitHookForTesting?.call();
      return CategoryActionSuccess(
        categoryFromRow(targetRow),
        movedCount: movedCount,
      );
    });
  }

  @override
  Future<CategoryActionResult> deleteCategory({
    required String id,
    String? moveToCategoryId,
  }) async {
    if (moveToCategoryId == id) {
      return const CategoryActionFailure(
        CategoryErrorKind.invalidMergeTarget,
        'Choose a different category to move records into.',
      );
    }

    return _db.transaction(() async {
      final existingRow = await (_db.select(
        _db.categories,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (existingRow == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }

      if (moveToCategoryId != null) {
        final targetRow = await (_db.select(
          _db.categories,
        )..where((t) => t.id.equals(moveToCategoryId))).getSingleOrNull();
        if (targetRow == null) {
          return const CategoryActionFailure(
            CategoryErrorKind.notFound,
            'Destination category not found.',
          );
        }
        if (targetRow.kind != existingRow.kind) {
          return const CategoryActionFailure(
            CategoryErrorKind.kindMismatch,
            'Cannot move records to a different category kind.',
          );
        }
      }

      final nowIso = _db.clock.nowUtc().toIso8601String();
      // Reassigns ALL transactions referencing id (active, voided, soft-deleted)
      // to moveToCategoryId (or NULL = "Needs category").
      final movedCount =
          await (_db.update(
            _db.transactions,
          )..where((t) => t.categoryId.equals(id))).write(
            TransactionsCompanion(
              categoryId: Value(moveToCategoryId),
              updatedAt: Value(nowIso),
            ),
          );

      // Foreign key ON DELETE CASCADE removes any legacy keyword_hint rows for id.
      await (_db.delete(_db.categories)..where((t) => t.id.equals(id))).go();

      _db.beforeCommitHookForTesting?.call();
      return CategoryActionSuccess(null, movedCount: movedCount);
    });
  }
}
