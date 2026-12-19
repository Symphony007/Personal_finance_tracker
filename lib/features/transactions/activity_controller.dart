import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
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
      ActivityPeriod.thisMonth => DateRange(
        start: LocalDate(today.year, today.month, 1),
        end: LocalDate(
          today.year,
          today.month,
          LocalDate.daysInMonth(today.year, today.month),
        ),
      ),
      ActivityPeriod.lastMonth => () {
        final prev = today.yearMonth.previousMonth();
        return DateRange(
          start: LocalDate(prev.year, prev.month, 1),
          end: LocalDate(
            prev.year,
            prev.month,
            LocalDate.daysInMonth(prev.year, prev.month),
          ),
        );
      }(),
    };
  }
}

/// Immutable filter, search, and paging state for the Activity screen.
class ActivityFilterState {
  const ActivityFilterState({
    this.kind = ActivityKindFilter.all,
    this.categoryFilter = const AllCategoriesFilter(),
    this.period = ActivityPeriod.allTime,
    this.searchInput = '',
    this.debouncedSearch = '',
    this.limit = kActivityPageSize,
  });

  final ActivityKindFilter kind;
  final CategoryFilter categoryFilter;
  final ActivityPeriod period;
  final String searchInput;
  final String debouncedSearch;
  final int limit;

  bool get hasActiveFilters =>
      kind != ActivityKindFilter.all ||
      categoryFilter is! AllCategoriesFilter ||
      period != ActivityPeriod.allTime ||
      searchInput.trim().isNotEmpty ||
      debouncedSearch.trim().isNotEmpty;

  ActivityQuery toQuery(LocalDate today) {
    final trimmed = debouncedSearch.trim();
    return ActivityQuery(
      kind: kind,
      categoryFilter: categoryFilter,
      dateRange: period.toDateRange(today),
      searchText: trimmed.isEmpty ? null : trimmed,
    );
  }

  ActivityFilterState copyWith({
    ActivityKindFilter? kind,
    CategoryFilter? categoryFilter,
    ActivityPeriod? period,
    String? searchInput,
    String? debouncedSearch,
    int? limit,
  }) {
    return ActivityFilterState(
      kind: kind ?? this.kind,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      period: period ?? this.period,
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
          other.searchInput == searchInput &&
          other.debouncedSearch == debouncedSearch &&
          other.limit == limit);

  @override
  int get hashCode => Object.hash(
    kind,
    categoryFilter,
    period,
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
    state = state.copyWith(kind: next, limit: kActivityPageSize);
  }

  void togglePeriod(ActivityPeriod period) {
    final next = state.period == period ? ActivityPeriod.allTime : period;
    if (next == state.period) return;
    state = state.copyWith(period: next, limit: kActivityPageSize);
  }

  void setCategoryFilter(CategoryFilter filter) {
    if (filter == state.categoryFilter) return;
    state = state.copyWith(categoryFilter: filter, limit: kActivityPageSize);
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
