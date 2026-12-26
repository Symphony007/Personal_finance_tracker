import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/domain/reporting/monthly_summary.dart';
import 'package:koshya/features/transactions/activity_controller.dart';
import 'package:koshya/features/transactions/activity_formatters.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/effects/k_effects.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Activity screen matching `dark_04_activity` / `light_04_activity` render
/// ground truth.
///
/// Deviations recorded in `PORT_MAP.md`:
/// - Period (`This month` / `Last month`) and `Category` filters sit behind a
///   trailing filter icon button inside the search bar (opening a [KGlass]
///   sheet) with an active indicator dot.
/// - Sticky date headers keep opaque-ish `canvasSticky` (`92%` canvas, no blur)
///   for WCAG AA contrast and zero scrolling blur cost.
/// - Uncategorised rows show exactly one `"Needs category"` pill (no duplicate
///   subtitle text).
/// - Rows are non-tappable until Step 5 adds the transaction detail screen.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  static const double _loadMoreThresholdPx = 300;

  final ScrollController _scrollController = ScrollController();
  final FocusNode _searchFocusNode = FocusNode();
  late final TextEditingController _searchController;

  int? _lastLoadMoreRequestedForLimit;

  @override
  void initState() {
    super.initState();
    final initialSearch = ref.read(activityControllerProvider).searchInput;
    _searchController = TextEditingController(text: initialSearch);
    _scrollController.addListener(_handleScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - _loadMoreThresholdPx) {
      return;
    }
    final page = ref.read(activityPageProvider).asData?.value;
    if (page == null || !page.hasMore) return;
    final currentLimit = ref.read(activityControllerProvider).limit;
    if (_lastLoadMoreRequestedForLimit == currentLimit) return;
    _lastLoadMoreRequestedForLimit = currentLimit;
    ref.read(activityControllerProvider.notifier).loadMore();
  }

  void _syncSearchController(String value) {
    if (_searchController.text == value) return;
    _searchController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  Future<void> _openFiltersSheet({
    required ActivityFilterState filterState,
    required List<Category> categories,
    required Map<String, Category> categoriesById,
  }) async {
    _searchFocusNode.unfocus();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: KColors.transparent,
      barrierColor: context.kColors.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetIn,
        reverseDuration: reduceMotion ? KMotion.reduceMotion : KMotion.sheetOut,
        curve: reduceMotion ? Curves.linear : KMotion.apple,
        reverseCurve: reduceMotion ? Curves.linear : KMotion.exit,
      ),
      builder: (_) => _ActivityFiltersSheet(
        categories: categories,
        categoriesById: categoriesById,
      ),
    );
  }

  void _clearAllFilters() {
    _lastLoadMoreRequestedForLimit = null;
    _searchFocusNode.unfocus();
    ref.read(activityControllerProvider.notifier).clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final filterState = ref.watch(activityControllerProvider);
    final controller = ref.read(activityControllerProvider.notifier);
    final pageAsync = ref.watch(activityPageProvider);
    final hasAnyAsync = ref.watch(hasAnyTransactionsProvider);
    final accountsAsync = ref.watch(allAccountsStreamProvider);
    final categoriesAsync = ref.watch(allCategoriesStreamProvider);
    final today = ref.watch(clockProvider).today();

    ref.listen<ActivityQuery>(
      activityControllerProvider.select((s) => s.toQuery(today)),
      (previous, next) {
        if (previous == next) return;
        if (_scrollController.hasClients &&
            _scrollController.position.pixels > 0) {
          _scrollController.jumpTo(0);
        }
      },
    );

    _syncSearchController(filterState.searchInput);

    final activePage = pageAsync.asData?.value;
    if (activePage != null &&
        _lastLoadMoreRequestedForLimit != null &&
        filterState.limit > _lastLoadMoreRequestedForLimit!) {
      _lastLoadMoreRequestedForLimit = null;
    }

    final accounts = accountsAsync.asData?.value ?? const <Account>[];
    final accountsById = {for (final account in accounts) account.id: account};
    final showAccount = accounts.length > 1;

    final categories = categoriesAsync.asData?.value ?? const <Category>[];
    final categoriesById = {
      for (final category in categories) category.id: category,
    };

    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final bottomInset = media.viewPadding.bottom;
    final topPad = math.max(KGlassMetrics.screenTopPad, topInset + KSpace.md);
    final hasActiveFilters = filterState.hasActiveFilters;
    final hasSheetFilter =
        filterState.period != ActivityPeriod.allTime ||
        filterState.customMonth != null ||
        filterState.maxAmountPaiseExclusive != null ||
        filterState.categoryFilter is! AllCategoriesFilter;
    final removableChips = <Widget>[
      if (filterState.maxAmountPaiseExclusive != null)
        _RemovableFilterChip(
          label:
              'Under ${Money.fromPaise(filterState.maxAmountPaiseExclusive!).format()}',
          onRemove: controller.clearSmallSpendsFilter,
        ),
      if (filterState.customMonth != null)
        _RemovableFilterChip(
          label: formatMonthTitle(filterState.customMonth!, today),
          onRemove: controller.clearCustomMonth,
        ),
      if (filterState.categoryFilter is NeedsCategoryFilter)
        _RemovableFilterChip(
          label: 'Needs category',
          onRemove: () =>
              controller.setCategoryFilter(const AllCategoriesFilter()),
        )
      else if (filterState.categoryFilter is SpecificCategoryFilter)
        _RemovableFilterChip(
          label:
              categoriesById[(filterState.categoryFilter
                          as SpecificCategoryFilter)
                      .categoryId]
                  ?.name ??
              'Category',
          onRemove: () =>
              controller.setCategoryFilter(const AllCategoriesFilter()),
        ),
    ];

    // 2 dp transparent top/bottom touch padding around 44 dp segmented track
    // keeps exact spec y=182..226 while exposing a real 48 dp hit target.
    final slivers = <Widget>[
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          KSpace.xl,
          topPad,
          KSpace.xl,
          KSpace.sm - 2,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: KSize.input),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Activity',
                      style: KText.title.copyWith(color: context.kColors.ink),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: KSpace.sm),
              KTextField(
                label: 'Search transactions',
                hintText: 'Search transactions',
                hideLabel: true,
                compactHeight: true,
                controller: _searchController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                prefixIcon: const ExcludeSemantics(
                  child: KIcon('search', size: KGlassMetrics.searchIconSize),
                ),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (filterState.searchInput.isNotEmpty)
                      Semantics(
                        button: true,
                        label: 'Clear search',
                        excludeSemantics: true,
                        child: KInteractiveSurface(
                          onTap: () {
                            _searchController.clear();
                            controller.clearSearch();
                          },
                          minWidth: KSize.touchMin,
                          minHeight: KSize.touchMin,
                          borderRadius: BorderRadius.circular(KRadius.pill),
                          builder: (context, state) {
                            return Container(
                              width: KSize.touchMin,
                              height: KSize.touchMin,
                              decoration: BoxDecoration(
                                color: state.pressed
                                    ? context.kColors.silver
                                    : KColors.transparent,
                                borderRadius: BorderRadius.circular(
                                  KRadius.pill,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: KIcon(
                                'x',
                                size: KSpace.lg,
                                color: context.kColors.ink,
                              ),
                            );
                          },
                        ),
                      ),
                    Semantics(
                      button: true,
                      label: hasSheetFilter ? 'Filters active' : 'Filters',
                      excludeSemantics: true,
                      child: KInteractiveSurface(
                        onTap: () => unawaited(
                          _openFiltersSheet(
                            filterState: filterState,
                            categories: categories,
                            categoriesById: categoriesById,
                          ),
                        ),
                        minWidth: KSize.touchMin,
                        minHeight: KSize.touchMin,
                        borderRadius: BorderRadius.circular(KRadius.pill),
                        builder: (context, state) {
                          return KGlassControlSurface(
                            borderRadius: BorderRadius.circular(KRadius.pill),
                            variant: hasSheetFilter
                                ? KGlassControlVariant.selected
                                : KGlassControlVariant.subtle,
                            pressed: state.pressed,
                            focused: state.focused,
                            strongRing: hasSheetFilter,
                            child: SizedBox(
                              width: KSize.touchMin,
                              height: KSize.touchMin,
                              child: Center(
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    KIcon(
                                      'sliders',
                                      size: KGlassMetrics.searchIconSize,
                                      color: hasSheetFilter
                                          ? context.kColors.ink
                                          : context.kColors.textSecondary,
                                    ),
                                    if (hasSheetFilter)
                                      Positioned(
                                        right: -2,
                                        top: -2,
                                        child: Container(
                                          width: KGlassMetrics.activeDotSize,
                                          height: KGlassMetrics.activeDotSize,
                                          decoration: BoxDecoration(
                                            color: context.kColors.ink,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                onChanged: controller.setSearch,
                onSubmitted: (_) => _searchFocusNode.unfocus(),
              ),
              const SizedBox(height: KSpace.md - 2),
              KSegmentedControl<ActivityKindFilter>(
                options: const [
                  KSegmentOption(value: ActivityKindFilter.all, label: 'All'),
                  KSegmentOption(
                    value: ActivityKindFilter.spent,
                    label: 'Spent',
                  ),
                  KSegmentOption(
                    value: ActivityKindFilter.received,
                    label: 'Received',
                  ),
                  KSegmentOption(
                    value: ActivityKindFilter.transfer,
                    label: 'Transfers',
                  ),
                ],
                selectedValue: filterState.kind,
                onChanged: controller.setKind,
              ),
              if (removableChips.isNotEmpty) ...[
                const SizedBox(height: KSpace.sm),
                Wrap(
                  spacing: KSpace.sm,
                  runSpacing: KSpace.xs,
                  children: removableChips,
                ),
              ],
            ],
          ),
        ),
      ),
    ];

    slivers.addAll(
      pageAsync.when<List<Widget>>(
        loading: () => [
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: KSpace.xl),
            sliver: SliverToBoxAdapter(child: _ActivitySkeletonCard()),
          ),
        ],
        error: (_, _) => [
          const SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: KSpace.xl),
            sliver: SliverToBoxAdapter(
              child: KEmptyState(
                title: 'Could not load activity',
                message: 'Your transactions could not be read right now.',
              ),
            ),
          ),
        ],
        data: (page) {
          if (page.items.isEmpty) {
            final anyExist = hasAnyAsync.asData?.value ?? false;
            final showNoResults = hasActiveFilters || anyExist;
            return [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
                sliver: SliverToBoxAdapter(
                  child: showNoResults
                      ? KEmptyState(
                          title: 'Nothing here',
                          message:
                              'No transactions match this search or filter.',
                          actionLabel: 'Clear filters',
                          onAction: _clearAllFilters,
                        )
                      : KEmptyState(
                          title: 'Nothing to review yet',
                          message: 'Add your first spent or received entry to see it grouped by date here.',
                          actionLabel: 'Add transaction',
                          onAction: () =>
                              unawaited(showAddTransactionSheet(context)),
                        ),
                ),
              ),
            ];
          }

          final groups = buildActivityDateGroups(page.items);
          final textScaler = MediaQuery.textScalerOf(context);
          final textDirection = Directionality.of(context);
          final groupSlivers = <Widget>[
            for (var g = 0; g < groups.length; g++)
              SliverMainAxisGroup(
                slivers: [
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _ActivityDateHeaderDelegate(
                      label: formatActivityDateHeader(groups[g].date, today),
                      textScaler: textScaler,
                      textDirection: textDirection,
                    ),
                  ),
                  SliverList.builder(
                    itemCount: groups[g].transactions.length,
                    itemBuilder: (context, rowIndex) {
                      final tx = groups[g].transactions[rowIndex];
                      final count = groups[g].transactions.length;
                      final entry = ActivityTransactionRowEntry(
                        transaction: tx,
                        isFirstInGroup: rowIndex == 0,
                        isLastInGroup: rowIndex == count - 1,
                        showDivider: rowIndex < count - 1,
                      );
                      return _ActivityTransactionRow(
                        key: ValueKey<String>('activity_tx_${tx.id}'),
                        entry: entry,
                        accountsById: accountsById,
                        categoriesById: categoriesById,
                        showAccount: showAccount,
                        today: today,
                      );
                    },
                  ),
                ],
              ),
            if (page.hasMore)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: KSpace.lg),
                  child: Center(
                    child: KButton(
                      label: 'Load more',
                      variant: KButtonVariant.secondary,
                      onPressed: () {
                        _lastLoadMoreRequestedForLimit = filterState.limit;
                        controller.loadMore();
                      },
                    ),
                  ),
                ),
              ),
          ];
          return groupSlivers;
        },
      ),
    );

    slivers.add(
      SliverToBoxAdapter(
        child: SizedBox(
          height: KSize.scrollBottomPad + KSpace.xl + bottomInset,
        ),
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: CustomScrollView(
        controller: _scrollController,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: slivers,
      ),
    );
  }
}

class _RemovableFilterChip extends StatelessWidget {
  const _RemovableFilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return Semantics(
      button: true,
      selected: true,
      label: 'Remove $label filter',
      excludeSemantics: true,
      child: KInteractiveSurface(
        onTap: onRemove,
        minWidth: KSize.touchMin,
        minHeight: KSize.touchMin,
        borderRadius: BorderRadius.circular(KRadius.pill),
        builder: (context, state) => Center(
          widthFactor: 1.0,
          heightFactor: 1.0,
          child: KGlassControlSurface(
            borderRadius: BorderRadius.circular(KRadius.pill),
            variant: KGlassControlVariant.selected,
            pressed: state.pressed,
            focused: state.focused,
            strongRing: true,
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.md,
              vertical: KSpace.xs,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: KGlassMetrics.chipVisualHeight - KSpace.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: label.contains(RegExp(r'\s')) ? null : 1,
                      softWrap: label.contains(RegExp(r'\s')),
                      style: KText.chip.copyWith(color: p.ink),
                    ),
                  ),
                  const SizedBox(width: KSpace.xs),
                  KIcon('x', size: KSpace.md, color: p.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityFiltersSheet extends ConsumerWidget {
  const _ActivityFiltersSheet({
    required this.categories,
    required this.categoriesById,
  });

  final List<Category> categories;
  final Map<String, Category> categoriesById;

  String _categoryLabel(CategoryFilter filter) {
    return switch (filter) {
      AllCategoriesFilter() => 'All categories',
      NeedsCategoryFilter() => 'Needs category',
      SpecificCategoryFilter(:final categoryId) =>
        categoriesById[categoryId]?.name ?? 'Category',
    };
  }

  Future<void> _pickCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryFilter current,
  ) async {
    final selectedId = current is SpecificCategoryFilter
        ? current.categoryId
        : null;
    final choice = await showAllCategoriesPickerSheet(
      context,
      categories: categories,
      selectedCategoryId: selectedId,
      kind: null,
      includeAllCategoriesOption: true,
      allCategoriesSelected: current is AllCategoriesFilter,
      noneLabel: 'Needs category',
    );
    if (choice == null) return;
    final controller = ref.read(activityControllerProvider.notifier);
    switch (choice) {
      case PickerAllCategoriesChoice():
        controller.setCategoryFilter(const AllCategoriesFilter());
      case PickerNoneChoice():
        controller.setCategoryFilter(const NeedsCategoryFilter());
      case PickerCategoryChoice(:final category):
        controller.setCategoryFilter(SpecificCategoryFilter(category.id));
      case PickerPresetChoice():
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.kColors;
    final filterState = ref.watch(activityControllerProvider);
    final controller = ref.read(activityControllerProvider.notifier);
    final hasSheetFilter =
        filterState.period != ActivityPeriod.allTime ||
        filterState.customMonth != null ||
        filterState.maxAmountPaiseExclusive != null ||
        filterState.categoryFilter is! AllCategoriesFilter;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: KGlass(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KRadius.sheet),
        ),
        solidFallbackColor: p.surface,
        fillTop: p.glassSheetFillTop,
        fillBottom: p.glassSheetFillBottom,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              KSpace.xl,
              KSpace.md,
              KSpace.xl,
              KGlassMetrics.bottomHomePad,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Center(
                    child: Container(
                      width: KSize.handleWidth,
                      height: KSize.handleHeight,
                      decoration: BoxDecoration(
                        color: p.silver,
                        borderRadius: BorderRadius.circular(KRadius.pill),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: KSpace.md),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Filters',
                          style: KText.sectionTitle.copyWith(color: p.ink),
                        ),
                      ),
                    ),
                    if (hasSheetFilter)
                      KButton(
                        label: 'Clear',
                        variant: KButtonVariant.ghost,
                        onPressed: () {
                          controller.clearCustomMonth();
                          controller.clearSmallSpendsFilter();
                          if (filterState.period != ActivityPeriod.allTime) {
                            controller.togglePeriod(filterState.period);
                          }
                          controller.setCategoryFilter(
                            const AllCategoriesFilter(),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: KSpace.md),
                Text(
                  'Period',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.sm),
                Wrap(
                  spacing: KSpace.sm,
                  runSpacing: KSpace.sm,
                  children: [
                    for (final period in ActivityPeriod.values)
                      KChip(
                        label: period.label,
                        variant: filterState.period == period
                            ? KChipVariant.selected
                            : KChipVariant.standard,
                        onPressed: () => period == ActivityPeriod.allTime
                            ? (filterState.period != ActivityPeriod.allTime
                                  ? controller.togglePeriod(filterState.period)
                                  : null)
                            : controller.togglePeriod(period),
                      ),
                  ],
                ),
                const SizedBox(height: KSpace.lg),
                Text(
                  'Category',
                  style: KText.secondary.copyWith(color: p.textSecondary),
                ),
                const SizedBox(height: KSpace.sm),
                Wrap(
                  spacing: KSpace.sm,
                  runSpacing: KSpace.sm,
                  children: [
                    KChip(
                      label: _categoryLabel(filterState.categoryFilter),
                      variant:
                          filterState.categoryFilter is! AllCategoriesFilter
                          ? KChipVariant.selected
                          : KChipVariant.standard,
                      leadingIcon: ExcludeSemantics(
                        child: KIcon(
                          filterState.categoryFilter is NeedsCategoryFilter
                              ? 'needs_category'
                              : 'tag',
                          size: KSpace.lg,
                        ),
                      ),
                      onPressed: () => unawaited(
                        _pickCategory(context, ref, filterState.categoryFilter),
                      ),
                    ),
                    if (filterState.categoryFilter is! AllCategoriesFilter)
                      KChip(
                        label: 'Reset',
                        onPressed: () => controller.setCategoryFilter(
                          const AllCategoriesFilter(),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: KSpace.xl),
                KButton(
                  label: 'Done',
                  fullWidth: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  _ActivityDateHeaderDelegate({
    required this.label,
    required this.textScaler,
    required this.textDirection,
  }) : _extent = _measureExtent(label, textScaler, textDirection);

  final String label;
  final TextScaler textScaler;
  final TextDirection textDirection;
  final double _extent;

  static double _measureExtent(
    String label,
    TextScaler textScaler,
    TextDirection textDirection,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: KText.dateHeader),
      maxLines: 1,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    final height = KGlassMetrics.headerGap * 2 + painter.height;
    painter.dispose();
    return height;
  }

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final p = context.kColors;
    final showMask = overlapsContent || shrinkOffset > 0;
    final ambientDy = KAmbientGlowScope.dyOf(context);
    final viewportSize = MediaQuery.sizeOf(context);
    final ambientOn = KEffectsScope.effectiveOf(context).ambient;

    final labelRow = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: KSpace.xl,
        vertical: KGlassMetrics.headerGap,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          header: true,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: KText.dateHeader.copyWith(color: p.textSecondary),
          ),
        ),
      ),
    );

    if (!showMask) {
      return labelRow;
    }

    // Blend seamlessly into the ambient glow with zero BackdropFilter:
    // repaint only the deterministic radial glow layer aligned to screen Y
    // behind a soft canvas wash so scrolled rows underneath stay unreadable
    // while no solid black band cuts through the glow.
    return _BlendedStickyHeaderBackdrop(
      palette: p,
      viewportSize: viewportSize,
      ambientDy: ambientDy,
      ambientOn: ambientOn,
      child: labelRow,
    );
  }

  @override
  bool shouldRebuild(covariant _ActivityDateHeaderDelegate oldDelegate) {
    return label != oldDelegate.label ||
        textScaler != oldDelegate.textScaler ||
        textDirection != oldDelegate.textDirection;
  }
}

class _BlendedStickyHeaderBackdrop extends StatelessWidget {
  const _BlendedStickyHeaderBackdrop({
    required this.palette,
    required this.viewportSize,
    required this.ambientDy,
    required this.ambientOn,
    required this.child,
  });

  final KPalette palette;
  final Size viewportSize;
  final double ambientDy;
  final bool ambientOn;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!ambientOn) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.canvas,
              palette.canvas.withValues(alpha: 0.94),
              palette.canvas.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.78, 1.0],
          ),
        ),
        child: child,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final renderObj = context.findRenderObject();
        double headerY = 0;
        if (renderObj is RenderBox && renderObj.attached) {
          headerY = renderObj.localToGlobal(Offset.zero).dy;
        }
        return ClipRect(
          child: CustomPaint(
            painter: _StickyAmbientHeaderPainter(
              palette: palette,
              viewportSize: viewportSize,
              ambientOffsetY: ambientDy - headerY,
            ),
            child: child,
          ),
        );
      },
    );
  }
}

class _StickyAmbientHeaderPainter extends CustomPainter {
  const _StickyAmbientHeaderPainter({
    required this.palette,
    required this.viewportSize,
    required this.ambientOffsetY,
  });

  final KPalette palette;
  final Size viewportSize;
  final double ambientOffsetY;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Opaque canvas + exact aligned ambient glow keeps scrolled rows fully
    // unreadable underneath while eliminating the flat black band.
    canvas.saveLayer(
      rect,
      Paint()..color = palette.canvas.withValues(alpha: 1.0),
    );
    canvas.drawRect(rect, Paint()..color = palette.canvas);
    canvas.save();
    canvas.translate(0, ambientOffsetY);
    paintAmbientEllipses(canvas, viewportSize, palette);
    canvas.restore();
    // Feather the bottom 22% so rows fade softly instead of hitting a hard cut.
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.canvas.withValues(alpha: 0.96),
            palette.canvas.withValues(alpha: 0.94),
            palette.canvas.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.78, 1.0],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StickyAmbientHeaderPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.viewportSize != viewportSize ||
        (oldDelegate.ambientOffsetY - ambientOffsetY).abs() > 0.5;
  }
}

class _ActivitySkeletonCard extends StatelessWidget {
  const _ActivitySkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KSkeletonRow(showDivider: true),
        KSkeletonRow(showDivider: true),
        KSkeletonRow(showDivider: true),
        KSkeletonRow(showDivider: true),
        KSkeletonRow(showDivider: true),
        KSkeletonRow(),
      ],
    );
  }
}

class _ActivityTransactionRow extends StatelessWidget {
  const _ActivityTransactionRow({
    super.key,
    required this.entry,
    required this.accountsById,
    required this.categoriesById,
    required this.showAccount,
    required this.today,
  });

  final ActivityTransactionRowEntry entry;
  final Map<String, Account> accountsById;
  final Map<String, Category> categoriesById;
  final bool showAccount;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final tx = entry.transaction;
    final typeLabel = switch (tx.type) {
      TransactionType.expense => 'Spent',
      TransactionType.income => 'Received',
      TransactionType.transfer => 'Transfer',
      TransactionType.refund => 'Refund',
    };
    final trimmedNote = tx.note.trim();
    final title = trimmedNote.isNotEmpty ? trimmedNote : typeLabel;

    final sourceAccount = accountsById[tx.accountId]?.name ?? 'Account';
    final accountLabel =
        tx.type == TransactionType.transfer && tx.toAccountId != null
        ? '$sourceAccount \u2192 ${accountsById[tx.toAccountId]?.name ?? 'Account'}'
        : sourceAccount;

    final category = tx.categoryId == null
        ? null
        : categoriesById[tx.categoryId!];
    final isTransfer = tx.type == TransactionType.transfer;
    final isRefund = tx.type == TransactionType.refund;
    final needsCategory = !isTransfer && category == null;

    // One "Needs category" pill only (never duplicated in subtitle text).
    final String? statusPill = tx.isVoided
        ? 'Voided'
        : (needsCategory ? 'Needs category' : null);

    final subtitleParts = <String>[];
    if (isTransfer) {
      subtitleParts.add('Transfer');
    } else if (isRefund) {
      subtitleParts.add('Refund');
      if (category != null) subtitleParts.add(category.name);
    } else if (category != null) {
      subtitleParts.add(category.name);
    }

    if (showAccount) {
      subtitleParts.add(accountLabel);
    }
    final subtitle = subtitleParts.join(' \u00B7 ');

    final (amountText, tone) = switch (tx.type) {
      TransactionType.expense => (
        Money.fromPaise(-tx.amount.paise).formatSigned(),
        KAmountTone.spent,
      ),
      TransactionType.income => (
        tx.amount.formatSigned(),
        KAmountTone.received,
      ),
      TransactionType.refund => (
        tx.amount.formatSigned(),
        KAmountTone.received,
      ),
      TransactionType.transfer => (tx.amount.format(), KAmountTone.transfer),
    };

    final iconName = isTransfer
        ? 'self_transfer'
        : (isRefund
              ? 'repeat'
              : (category != null
                    ? iconNameForCategoryKey(
                        category.iconKey,
                        name: category.name,
                      )
                    : 'needs_category'));

    final semanticLabel = buildActivityRowSemanticLabel(
      tx: tx,
      title: title,
      categoryName: category?.name,
      accountLabel: accountLabel,
      showAccount: showAccount,
      today: today,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
      child: KTxRow(
        title: title,
        subtitle: subtitle,
        amountText: amountText,
        amountTone: tone,
        iconName: iconName,
        isMutedIcon: !isTransfer && !isRefund && category == null,
        badgeText: statusPill,
        isTransfer: isTransfer,
        showDivider: entry.showDivider,
        semanticLabel: semanticLabel,
        onTap: () => context.push('/activity/detail/${tx.id}'),
      ),
    );
  }
}
