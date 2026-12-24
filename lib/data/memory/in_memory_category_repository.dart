import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/repositories/category_repository.dart';
import 'package:koshya/domain/category_name.dart';
import 'package:koshya/domain/models/models.dart';

/// In-memory implementation of [CategoryRepository].
class InMemoryCategoryRepository implements CategoryRepository {
  InMemoryCategoryRepository(this._store);

  final InMemoryDataStore _store;

  @override
  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    return _store.watch(() {
      final list =
          _store.categories.values.where((c) {
            if (kind != null && c.kind != kind) return false;
            if (!includeArchived && c.isArchived) return false;
            return true;
          }).toList()..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
      return List.unmodifiable(list);
    });
  }

  @override
  Future<Category?> getById(String id) async => _store.categories[id];

  @override
  Stream<List<CategoryUsage>> watchUsage({
    CategoryKind? kind,
    bool includeArchived = false,
  }) {
    return _store.watch(() {
      final categories = _store.categories.values.where((c) {
        if (kind != null && c.kind != kind) return false;
        if (!includeArchived && c.isArchived) return false;
        return true;
      });

      final counts = <String, int>{};
      final latestDates = <String, LocalDate>{};

      for (final tx in _store.transactions.values) {
        if (tx.isDeleted || !tx.isConfirmed || tx.categoryId == null) continue;
        final catId = tx.categoryId!;
        counts[catId] = (counts[catId] ?? 0) + 1;
        final prev = latestDates[catId];
        if (prev == null || tx.occurredOn > prev) {
          latestDates[catId] = tx.occurredOn;
        }
      }

      final usageList =
          categories
              .map(
                (c) => CategoryUsage(
                  category: c,
                  useCount: counts[c.id] ?? 0,
                  lastUsedOn: latestDates[c.id],
                ),
              )
              .toList()
            ..sort((a, b) {
              final aDate = a.lastUsedOn;
              final bDate = b.lastUsedOn;
              if (aDate != null && bDate != null) {
                final dateCmp = bDate.compareTo(aDate);
                if (dateCmp != 0) return dateCmp;
              } else if (aDate != null) {
                return -1;
              } else if (bDate != null) {
                return 1;
              }
              final countCmp = b.useCount.compareTo(a.useCount);
              if (countCmp != 0) return countCmp;
              return a.category.name.toLowerCase().compareTo(
                b.category.name.toLowerCase(),
              );
            });

      return List.unmodifiable(usageList);
    });
  }

  @override
  Future<int> countAllTransactions(String categoryId) async {
    return _store.transactions.values
        .where((tx) => tx.categoryId == categoryId)
        .length;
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

    return _store.runInTransaction(() {
      final existing = _store.categories[id];
      if (existing == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }

      Category? conflict;
      for (final c in _store.categories.values) {
        if (c.id != id && c.kind == existing.kind && c.nameKey == nameKey) {
          conflict = c;
          break;
        }
      }
      if (conflict != null) {
        return CategoryActionFailure(
          CategoryErrorKind.duplicateName,
          "A category named '${conflict.name}' already exists.",
          conflictingCategory: conflict,
        );
      }

      // Never modifies iconKey or archivedAt.
      final updated = existing.copyWith(name: trimmed, nameKey: nameKey);
      _store.categories[id] = updated;
      return CategoryActionSuccess(updated);
    });
  }

  @override
  Future<CategoryActionResult> updateCategoryIcon({
    required String id,
    required String iconKey,
  }) async {
    return _store.runInTransaction(() {
      final existing = _store.categories[id];
      if (existing == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      final updated = existing.copyWith(iconKey: () => iconKey);
      _store.categories[id] = updated;
      return CategoryActionSuccess(updated);
    });
  }

  @override
  Future<CategoryActionResult> archiveCategory(String id) async {
    return _store.runInTransaction(() {
      final existing = _store.categories[id];
      if (existing == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      if (existing.isArchived) {
        return CategoryActionSuccess(existing);
      }
      final updated = existing.copyWith(
        archivedAt: () => _store.clock.nowUtc(),
      );
      _store.categories[id] = updated;
      return CategoryActionSuccess(updated);
    });
  }

  @override
  Future<CategoryActionResult> unarchiveCategory(String id) async {
    return _store.runInTransaction(() {
      final existing = _store.categories[id];
      if (existing == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      if (!existing.isArchived) {
        return CategoryActionSuccess(existing);
      }
      final updated = existing.copyWith(archivedAt: () => null);
      _store.categories[id] = updated;
      return CategoryActionSuccess(updated);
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

    return _store.runInTransaction(() {
      final source = _store.categories[sourceId];
      final target = _store.categories[targetId];
      if (source == null || target == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }
      if (source.kind != target.kind) {
        return const CategoryActionFailure(
          CategoryErrorKind.kindMismatch,
          'Cannot merge spending and income categories.',
        );
      }

      final now = _store.clock.nowUtc();
      var movedCount = 0;
      for (final entry in _store.transactions.entries.toList()) {
        if (entry.value.categoryId == sourceId) {
          _store.transactions[entry.key] = entry.value.copyWith(
            categoryId: () => targetId,
            updatedAt: now,
          );
          movedCount++;
        }
      }

      _store.keywordHints.removeWhere((k, _) => k.$2 == sourceId);
      _store.categories.remove(sourceId);
      return CategoryActionSuccess(target, movedCount: movedCount);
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

    return _store.runInTransaction(() {
      final existing = _store.categories[id];
      if (existing == null) {
        return const CategoryActionFailure(
          CategoryErrorKind.notFound,
          'Category not found.',
        );
      }

      if (moveToCategoryId != null) {
        final target = _store.categories[moveToCategoryId];
        if (target == null) {
          return const CategoryActionFailure(
            CategoryErrorKind.notFound,
            'Destination category not found.',
          );
        }
        if (target.kind != existing.kind) {
          return const CategoryActionFailure(
            CategoryErrorKind.kindMismatch,
            'Cannot move records to a different category kind.',
          );
        }
      }

      final now = _store.clock.nowUtc();
      var movedCount = 0;
      for (final entry in _store.transactions.entries.toList()) {
        if (entry.value.categoryId == id) {
          _store.transactions[entry.key] = entry.value.copyWith(
            categoryId: () => moveToCategoryId,
            updatedAt: now,
          );
          movedCount++;
        }
      }

      _store.keywordHints.removeWhere((k, _) => k.$2 == id);
      _store.categories.remove(id);
      return CategoryActionSuccess(null, movedCount: movedCount);
    });
  }
}
