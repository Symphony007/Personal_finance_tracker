import 'package:koshya/data/memory/in_memory_store.dart';
import 'package:koshya/data/repositories/category_repository.dart';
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
}
