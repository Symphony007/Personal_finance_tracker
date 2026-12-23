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

/// Kind filter for the Activity feed.
///
/// `spent` matches `expense` rows, `received` matches `income` rows,
/// `transfer` matches `transfer` rows, and `all` includes expenses, income,
/// transfers, and refunds without merging totals.
enum ActivityKindFilter { all, spent, received, transfer }

/// Inclusive calendar date range (`start <= end`) with no time zone.
class DateRange {
  DateRange({required this.start, required this.end}) {
    if (start > end) {
      throw ArgumentError.value(
        end,
        'end',
        'DateRange end ($end) cannot be before start ($start).',
      );
    }
  }

  final LocalDate start;
  final LocalDate end;

  bool contains(LocalDate date) => date >= start && date <= end;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DateRange && other.start == start && other.end == end);

  @override
  int get hashCode => Object.hash(start, end);
}

/// Paged query parameters for `TransactionRepository.watchActivity`.
class ActivityQuery {
  const ActivityQuery({
    this.kind = ActivityKindFilter.all,
    this.categoryFilter = const AllCategoriesFilter(),
    this.dateRange,
    this.searchText,
    this.confirmedOnly = false,
    this.maxAmountPaiseExclusive,
    this.includeLinkedRefunds = false,
  });

  final ActivityKindFilter kind;
  final CategoryFilter categoryFilter;
  final DateRange? dateRange;
  final String? searchText;

  /// When `true`, excludes voided transactions so drill-downs match reporting.
  final bool confirmedOnly;

  /// When non-null, includes only rows with `amount.paise < value` (for
  /// example `5000` for "Small spends" under ₹50).
  final int? maxAmountPaiseExclusive;

  /// When `true` and [kind] is [ActivityKindFilter.spent], includes confirmed
  /// refunds whose category (or original expense's category) matches
  /// [categoryFilter], matching HLD 7.1 net category totals.
  final bool includeLinkedRefunds;

  bool get hasActiveFilters =>
      kind != ActivityKindFilter.all ||
      categoryFilter is! AllCategoriesFilter ||
      dateRange != null ||
      (searchText?.trim().isNotEmpty ?? false) ||
      confirmedOnly ||
      maxAmountPaiseExclusive != null ||
      includeLinkedRefunds;

  ActivityQuery copyWith({
    ActivityKindFilter? kind,
    CategoryFilter? categoryFilter,
    DateRange? Function()? dateRange,
    String? Function()? searchText,
    bool? confirmedOnly,
    int? Function()? maxAmountPaiseExclusive,
    bool? includeLinkedRefunds,
  }) {
    return ActivityQuery(
      kind: kind ?? this.kind,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      dateRange: dateRange != null ? dateRange() : this.dateRange,
      searchText: searchText != null ? searchText() : this.searchText,
      confirmedOnly: confirmedOnly ?? this.confirmedOnly,
      maxAmountPaiseExclusive: maxAmountPaiseExclusive != null
          ? maxAmountPaiseExclusive()
          : this.maxAmountPaiseExclusive,
      includeLinkedRefunds: includeLinkedRefunds ?? this.includeLinkedRefunds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityQuery &&
          other.kind == kind &&
          other.categoryFilter == categoryFilter &&
          other.dateRange == dateRange &&
          other.searchText == searchText &&
          other.confirmedOnly == confirmedOnly &&
          other.maxAmountPaiseExclusive == maxAmountPaiseExclusive &&
          other.includeLinkedRefunds == includeLinkedRefunds);

  @override
  int get hashCode => Object.hash(
    kind,
    categoryFilter,
    dateRange,
    searchText,
    confirmedOnly,
    maxAmountPaiseExclusive,
    includeLinkedRefunds,
  );
}

/// One paged snapshot emitted by `TransactionRepository.watchActivity`.
class ActivityPage {
  ActivityPage({required List<Transaction> items, required this.hasMore})
    : items = List.unmodifiable(items);

  final List<Transaction> items;
  final bool hasMore;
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
