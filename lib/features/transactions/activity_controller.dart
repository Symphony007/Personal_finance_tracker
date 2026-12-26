import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/ui/tokens/tokens.dart';

/// Page increment used by the Activity feed.
const int kActivityPageSize = 50;

/// Relative period presets available in the Activity filter bar.
enum ActivityPeriod {
  allTime,
  thisMonth,
  lastMonth;

  String get label => switch (this) {
    ActivityPeriod.allTime => 'All time',
    ActivityPeriod.thisMonth => 'This month',
    ActivityPeriod.lastMonth => 'Last month',
  };

  /// Resolves this period against an injected [Clock] date (never `DateTime.now()`).
  DateRange? toDateRange(LocalDate today) {
    return switch (this) {
      ActivityPeriod.allTime => null,
      ActivityPeriod.thisMonth => _monthDateRange(
        YearMonth.fromLocalDate(today),
      ),
      ActivityPeriod.lastMonth => _monthDateRange(
        today.yearMonth.previousMonth(),
      ),
    };
  }
}

DateRange _monthDateRange(YearMonth month) {
  return DateRange(
    start: LocalDate(month.year, month.month, 1),
    end: LocalDate(
      month.year,
      month.month,
      LocalDate.daysInMonth(month.year, month.month),
    ),
  );
}

/// Immutable filter, search, and paging state for the Activity screen.
class ActivityFilterState {
  const ActivityFilterState({
    this.kind = ActivityKindFilter.all,
    this.categoryFilter = const AllCategoriesFilter(),
    this.period = ActivityPeriod.allTime,
    this.customMonth,
    this.confirmedOnly = false,
    this.maxAmountPaiseExclusive,
    this.includeLinkedRefunds = false,
    this.searchInput = '',
    this.debouncedSearch = '',
    this.limit = kActivityPageSize,
  });

  final ActivityKindFilter kind;
  final CategoryFilter categoryFilter;
  final ActivityPeriod period;

  /// Specific month jumped from Insights (overrides [period] when non-null).
  final YearMonth? customMonth;

  /// When `true`, excludes voided transactions to match reporting totals.
  final bool confirmedOnly;

  /// When non-null, includes only rows with `amount.paise < value`.
  final int? maxAmountPaiseExclusive;

  /// When `true` and [kind] is [ActivityKindFilter.spent], includes confirmed
  /// refunds resolved to [categoryFilter] so sums match Insights bars.
  final bool includeLinkedRefunds;

  final String searchInput;
  final String debouncedSearch;
  final int limit;

  bool get hasActiveFilters =>
      kind != ActivityKindFilter.all ||
      categoryFilter is! AllCategoriesFilter ||
      period != ActivityPeriod.allTime ||
      customMonth != null ||
      confirmedOnly ||
      maxAmountPaiseExclusive != null ||
      includeLinkedRefunds ||
      searchInput.trim().isNotEmpty ||
      debouncedSearch.trim().isNotEmpty;

  ActivityQuery toQuery(LocalDate today) {
    final trimmed = debouncedSearch.trim();
    final range = customMonth != null
        ? _monthDateRange(customMonth!)
        : period.toDateRange(today);
    return ActivityQuery(
      kind: kind,
      categoryFilter: categoryFilter,
      dateRange: range,
      searchText: trimmed.isEmpty ? null : trimmed,
      confirmedOnly: confirmedOnly,
      maxAmountPaiseExclusive: maxAmountPaiseExclusive,
      includeLinkedRefunds: includeLinkedRefunds,
    );
  }

  ActivityFilterState copyWith({
    ActivityKindFilter? kind,
    CategoryFilter? categoryFilter,
    ActivityPeriod? period,
    YearMonth? Function()? customMonth,
    bool? confirmedOnly,
    int? Function()? maxAmountPaiseExclusive,
    bool? includeLinkedRefunds,
    String? searchInput,
    String? debouncedSearch,
    int? limit,
  }) {
    return ActivityFilterState(
      kind: kind ?? this.kind,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      period: period ?? this.period,
      customMonth: customMonth != null ? customMonth() : this.customMonth,
      confirmedOnly: confirmedOnly ?? this.confirmedOnly,
      maxAmountPaiseExclusive: maxAmountPaiseExclusive != null
          ? maxAmountPaiseExclusive()
          : this.maxAmountPaiseExclusive,
      includeLinkedRefunds: includeLinkedRefunds ?? this.includeLinkedRefunds,
      searchInput: searchInput ?? this.searchInput,
      debouncedSearch: debouncedSearch ?? this.debouncedSearch,
      limit: limit ?? this.limit,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActivityFilterState &&
          other.kind == kind &&
          other.categoryFilter == categoryFilter &&
          other.period == period &&
          other.customMonth == customMonth &&
          other.confirmedOnly == confirmedOnly &&
          other.maxAmountPaiseExclusive == maxAmountPaiseExclusive &&
          other.includeLinkedRefunds == includeLinkedRefunds &&
          other.searchInput == searchInput &&
          other.debouncedSearch == debouncedSearch &&
          other.limit == limit);

  @override
  int get hashCode => Object.hash(
    kind,
    categoryFilter,
    period,
    customMonth,
    confirmedOnly,
    maxAmountPaiseExclusive,
    includeLinkedRefunds,
    searchInput,
    debouncedSearch,
    limit,
  );
}

/// Persistent tab-scoped controller holding Activity filters, search, and page limit.
///
/// Survives switching tabs and resets on app restart.
class ActivityController extends Notifier<ActivityFilterState> {
  Timer? _searchDebounce;

  @override
  ActivityFilterState build() {
    ref.onDispose(() {
      _searchDebounce?.cancel();
      _searchDebounce = null;
    });
    return const ActivityFilterState();
  }

  void setKind(ActivityKindFilter kind) {
    final next = (state.kind == kind && kind != ActivityKindFilter.all)
        ? ActivityKindFilter.all
        : kind;
    if (next == state.kind) return;
    state = state.copyWith(
      kind: next,
      maxAmountPaiseExclusive: next == ActivityKindFilter.spent
          ? () => state.maxAmountPaiseExclusive
          : () => null,
      includeLinkedRefunds: false,
      confirmedOnly:
          next == ActivityKindFilter.spent &&
          state.maxAmountPaiseExclusive != null,
      limit: kActivityPageSize,
    );
  }

  void togglePeriod(ActivityPeriod period) {
    final next = (state.customMonth == null && state.period == period)
        ? ActivityPeriod.allTime
        : period;
    state = state.copyWith(
      period: next,
      customMonth: () => null,
      limit: kActivityPageSize,
    );
  }

  void setCategoryFilter(CategoryFilter filter) {
    if (filter == state.categoryFilter) return;
    final cleared = filter is AllCategoriesFilter;
    state = state.copyWith(
      categoryFilter: filter,
      includeLinkedRefunds: cleared ? false : state.includeLinkedRefunds,
      confirmedOnly: cleared && state.maxAmountPaiseExclusive == null
          ? false
          : state.confirmedOnly,
      limit: kActivityPageSize,
    );
  }

  /// Opens Activity showing the exact records contributing to an Insights
  /// category bar for [month].
  void applyInsightsCategoryFilter({
    required YearMonth month,
    required CategoryFilter categoryFilter,
    required bool isSpent,
  }) {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    state = ActivityFilterState(
      kind: isSpent ? ActivityKindFilter.spent : ActivityKindFilter.received,
      categoryFilter: categoryFilter,
      customMonth: month,
      confirmedOnly: true,
      includeLinkedRefunds: isSpent,
    );
  }

  /// Opens Activity showing confirmed expenses under ₹50 for [month].
  void applySmallSpendsFilter(YearMonth month) {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    state = ActivityFilterState(
      kind: ActivityKindFilter.spent,
      customMonth: month,
      confirmedOnly: true,
      maxAmountPaiseExclusive: kSmallSpendThresholdPaise,
    );
  }

  void clearCustomMonth() {
    if (state.customMonth == null) return;
    state = state.copyWith(
      customMonth: () => null,
      period: ActivityPeriod.allTime,
      limit: kActivityPageSize,
    );
  }

  void clearSmallSpendsFilter() {
    if (state.maxAmountPaiseExclusive == null) return;
    state = state.copyWith(
      maxAmountPaiseExclusive: () => null,
      confirmedOnly: state.includeLinkedRefunds,
      limit: kActivityPageSize,
    );
  }

  void setSearch(String value) {
    if (value == state.searchInput) return;
    state = state.copyWith(searchInput: value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(KMotion.fastIn, () {
      state = state.copyWith(debouncedSearch: value, limit: kActivityPageSize);
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    if (state.searchInput.isEmpty && state.debouncedSearch.isEmpty) return;
    state = state.copyWith(
      searchInput: '',
      debouncedSearch: '',
      limit: kActivityPageSize,
    );
  }

  void clearFilters() {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    state = const ActivityFilterState();
  }

  void loadMore() {
    state = state.copyWith(limit: state.limit + kActivityPageSize);
  }
}

final activityControllerProvider =
    NotifierProvider<ActivityController, ActivityFilterState>(
      ActivityController.new,
    );

/// Filters already-loaded newest-first [transactions] synchronously using the
/// exact same rules as `TransactionRepository.watchActivity` so changing
/// segments, filters, search, or page limits never flashes a loading skeleton
/// or stale rows from a previous query.
ActivityPage filterActivityPage({
  required List<Transaction> transactions,
  required Map<String, Category> categoriesById,
  required ActivityQuery query,
  required int limit,
}) {
  final normalizedQuery = normalizeActivitySearchQuery(query.searchText);
  final amountToken = extractAmountSearchToken(normalizedQuery);
  final txsById = query.includeLinkedRefunds
      ? {for (final tx in transactions) tx.id: tx}
      : null;

  final items = <Transaction>[];
  var hasMore = false;

  for (final tx in transactions) {
    if (tx.isDeleted) continue;
    if (query.confirmedOnly && !tx.isConfirmed) continue;
    if (query.maxAmountPaiseExclusive != null &&
        tx.amount.paise >= query.maxAmountPaiseExclusive!) {
      continue;
    }
    switch (query.kind) {
      case ActivityKindFilter.all:
        break;
      case ActivityKindFilter.spent:
        if (query.includeLinkedRefunds) {
          if (tx.type != TransactionType.expense &&
              tx.type != TransactionType.refund) {
            continue;
          }
        } else if (tx.type != TransactionType.expense) {
          continue;
        }
      case ActivityKindFilter.received:
        if (tx.type != TransactionType.income) continue;
      case ActivityKindFilter.transfer:
        if (tx.type != TransactionType.transfer) continue;
    }
    if (query.dateRange != null && !query.dateRange!.contains(tx.occurredOn)) {
      continue;
    }
    final resolvedCategoryId =
        (query.includeLinkedRefunds &&
            tx.type == TransactionType.refund &&
            tx.categoryId == null &&
            tx.refundOfId != null &&
            txsById != null)
        ? txsById[tx.refundOfId!]?.categoryId
        : tx.categoryId;
    switch (query.categoryFilter) {
      case AllCategoriesFilter():
        break;
      case NeedsCategoryFilter():
        if (resolvedCategoryId != null) continue;
      case SpecificCategoryFilter(:final categoryId):
        if (resolvedCategoryId != categoryId) continue;
    }
    if (normalizedQuery.isNotEmpty) {
      final catName = resolvedCategoryId != null
          ? categoriesById[resolvedCategoryId]?.name
          : null;
      if (!matchesActivitySearch(
        tx: tx,
        categoryName: catName,
        normalizedQuery: normalizedQuery,
        amountToken: amountToken,
      )) {
        continue;
      }
    }
    if (items.length == limit) {
      hasMore = true;
      break;
    }
    items.add(tx);
  }

  return ActivityPage(items: items, hasMore: hasMore);
}

/// Synchronously derived Activity page from the already-loaded reactive
/// transactions stream. Shows [AsyncLoading] only on the genuine first load
/// before [transactionsStreamProvider] emits its initial snapshot.
final activityPageProvider = Provider<AsyncValue<ActivityPage>>((ref) {
  final txsAsync = ref.watch(transactionsStreamProvider);
  if (!txsAsync.hasValue) {
    if (txsAsync.hasError) {
      return AsyncError<ActivityPage>(txsAsync.error!, txsAsync.stackTrace!);
    }
    return const AsyncLoading<ActivityPage>();
  }

  final today = ref.watch(clockProvider).today();
  final key = ref.watch(
    activityControllerProvider.select(
      (s) => (query: s.toQuery(today), limit: s.limit),
    ),
  );
  final categories =
      ref.watch(allCategoriesStreamProvider).asData?.value ??
      const <Category>[];
  final categoriesById = {for (final c in categories) c.id: c};

  return AsyncData<ActivityPage>(
    filterActivityPage(
      transactions: txsAsync.requireValue,
      categoriesById: categoriesById,
      query: key.query,
      limit: key.limit,
    ),
  );
});

/// Lightweight existence flag derived from [transactionsStreamProvider] to
/// distinguish truly empty state from active-filter zero-result state.
final hasAnyTransactionsProvider = Provider<AsyncValue<bool>>((ref) {
  final txsAsync = ref.watch(transactionsStreamProvider);
  if (!txsAsync.hasValue) {
    if (txsAsync.hasError) {
      return AsyncError<bool>(txsAsync.error!, txsAsync.stackTrace!);
    }
    return const AsyncLoading<bool>();
  }
  return AsyncData<bool>(txsAsync.requireValue.isNotEmpty);
});
