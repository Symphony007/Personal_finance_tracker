import 'package:koshya/domain/models/models.dart';

/// Typed failure reasons for category management operations (HLD 7.2).
enum CategoryErrorKind {
  notFound,
  emptyName,
  duplicateName,
  invalidMergeTarget,
  kindMismatch,
}

/// Result returned by mutating category management operations.
sealed class CategoryActionResult {
  const CategoryActionResult();
}

final class CategoryActionSuccess extends CategoryActionResult {
  const CategoryActionSuccess(this.category, {this.movedCount = 0});

  final Category? category;
  final int movedCount;
}

final class CategoryActionFailure extends CategoryActionResult {
  const CategoryActionFailure(
    this.kind,
    this.message, {
    this.conflictingCategory,
  });

  final CategoryErrorKind kind;
  final String message;

  /// Populated on [CategoryErrorKind.duplicateName] so the UI can offer to
  /// merge into the conflicting category.
  final Category? conflictingCategory;
}

/// Contract for categories, usage metrics, and atomic lifecycle operations
/// (HLD 7.2).
///
/// Categories are never created independently; new categories are created
/// only inside `TransactionRepository.saveTransaction`.
abstract class CategoryRepository {
  Stream<List<Category>> watchCategories({
    CategoryKind? kind,
    bool includeArchived = false,
  });

  Future<Category?> getById(String id);

  /// Watches per-category usage count and most recent confirmed transaction date.
  Stream<List<CategoryUsage>> watchUsage({
    CategoryKind? kind,
    bool includeArchived = false,
  });

  /// Counts ALL transactions referencing [categoryId], including soft-deleted
  /// and voided rows.
  Future<int> countAllTransactions(String categoryId);

  /// Renames a category (updating `name` and `nameKey` only; never changes
  /// `iconKey` or `archivedAt`). Returns [CategoryErrorKind.duplicateName]
  /// with `conflictingCategory` when another category of the same kind already
  /// uses the normalized name key (active or archived).
  Future<CategoryActionResult> renameCategory({
    required String id,
    required String newName,
  });

  /// Updates a category's stored `iconKey` without altering its name or status.
  Future<CategoryActionResult> updateCategoryIcon({
    required String id,
    required String iconKey,
  });

  /// Archives a category (hides from quick chips; keeps all historical links).
  Future<CategoryActionResult> archiveCategory(String id);

  /// Restores an archived category back to active quick chips.
  Future<CategoryActionResult> unarchiveCategory(String id);

  /// Atomically moves ALL transactions (active, voided, and soft-deleted)
  /// from [sourceId] to [targetId] within the same kind, removes any legacy
  /// keyword hints pointing to [sourceId], and deletes [sourceId].
  Future<CategoryActionResult> mergeCategories({
    required String sourceId,
    required String targetId,
  });

  /// Atomically deletes [id]. If any transactions (active, voided, or
  /// soft-deleted) reference [id], they are moved to [moveToCategoryId] (or
  /// set to `null` / `"Needs category"` when [moveToCategoryId] is `null`) in
  /// the same transaction.
  Future<CategoryActionResult> deleteCategory({
    required String id,
    String? moveToCategoryId,
  });
}
