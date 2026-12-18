import 'package:koshya/domain/models/models.dart';

/// Read-only contract for categories and usage metrics.
///
/// Categories are never created independently; they are created only inside
/// `TransactionRepository.saveTransaction`.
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
}
