import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/rules/transaction_validator.dart';

/// Filter for transaction category matching.
sealed class CategoryFilter {
  const CategoryFilter();
}

/// Include transactions across all categories (including Needs category).
final class AllCategoriesFilter extends CategoryFilter {
  const AllCategoriesFilter();

  @override
  bool operator ==(Object other) => other is AllCategoriesFilter;

  @override
  int get hashCode => (AllCategoriesFilter).hashCode;
}

/// Include only transactions with `categoryId == null` ("Needs category").
final class NeedsCategoryFilter extends CategoryFilter {
  const NeedsCategoryFilter();

  @override
  bool operator ==(Object other) => other is NeedsCategoryFilter;

  @override
  int get hashCode => (NeedsCategoryFilter).hashCode;
}

/// Include only transactions belonging to [categoryId].
final class SpecificCategoryFilter extends CategoryFilter {
  const SpecificCategoryFilter(this.categoryId);

  final String categoryId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpecificCategoryFilter && other.categoryId == categoryId);

  @override
  int get hashCode => categoryId.hashCode;
}

/// Query filters for watching transactions.
class TransactionQueryFilter {
  const TransactionQueryFilter({
    this.month,
    this.type,
    this.categoryFilter = const AllCategoriesFilter(),
    this.searchQuery,
    this.includeDeleted = false,
  });

  final YearMonth? month;
  final TransactionType? type;
  final CategoryFilter categoryFilter;
  final String? searchQuery;
  final bool includeDeleted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionQueryFilter &&
          other.month == month &&
          other.type == type &&
          other.categoryFilter == categoryFilter &&
          other.searchQuery == searchQuery &&
          other.includeDeleted == includeDeleted);

  @override
  int get hashCode =>
      Object.hash(month, type, categoryFilter, searchQuery, includeDeleted);
}

/// New category details supplied atomically alongside `saveTransaction`.
class NewCategoryInput {
  const NewCategoryInput({required this.name, this.iconKey});

  final String name;
  final String? iconKey;
}

/// Result of `TransactionRepository.saveTransaction`.
sealed class SaveTransactionResult {
  const SaveTransactionResult();

  bool get isSuccess => this is SaveTransactionSuccess;
}

final class SaveTransactionSuccess extends SaveTransactionResult {
  const SaveTransactionSuccess({
    required this.transaction,
    this.resolvedCategory,
  });

  final Transaction transaction;
  final Category? resolvedCategory;
}

final class SaveTransactionFailure extends SaveTransactionResult {
  const SaveTransactionFailure(this.errors, {required this.message});

  final List<TransactionValidationError> errors;
  final String message;
}

/// Result of status/delete transitions (`softDelete`, `undoDelete`, `markVoided`, `unmarkVoided`).
sealed class TransactionActionResult {
  const TransactionActionResult();

  bool get isSuccess => this is TransactionActionSuccess;
}

final class TransactionActionSuccess extends TransactionActionResult {
  const TransactionActionSuccess(this.transaction);

  final Transaction transaction;
}

final class TransactionActionFailure extends TransactionActionResult {
  const TransactionActionFailure(this.errors, {required this.message});

  final List<TransactionValidationError> errors;
  final String message;
}
