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

/// Reactive paged stream for the current Activity query and limit.
final activityPageProvider = StreamProvider<ActivityPage>((ref) {
  final today = ref.watch(clockProvider).today();
  final key = ref.watch(
    activityControllerProvider.select(
      (s) => (query: s.toQuery(today), limit: s.limit),
    ),
  );
  return ref
      .watch(transactionRepositoryProvider)
      .watchActivity(key.query, limit: key.limit);
});

/// Lightweight existence stream used to distinguish truly empty state from
/// active-filter zero-result state.
final hasAnyTransactionsProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(transactionRepositoryProvider)
      .watchActivity(const ActivityQuery(), limit: 1)
      .map((page) => page.items.isNotEmpty);
});
