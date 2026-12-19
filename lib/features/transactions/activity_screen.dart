import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:koshya/app/providers.dart';
import 'package:koshya/data/repositories/repositories.dart';
import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';
import 'package:koshya/features/transactions/activity_controller.dart';
import 'package:koshya/features/transactions/activity_formatters.dart';
import 'package:koshya/features/transactions/add_transaction_sheet.dart';
import 'package:koshya/features/transactions/category_picker_sheets.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

/// Real Activity screen with lazy grouped list, SQL-backed search, filters,
/// and pagination.
///
/// Rows are intentionally non-tappable until Step 5 adds the detail screen.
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

  Future<void> _openCategoryFilterSheet({
    required CategoryFilter currentFilter,
    required List<Category> categories,
  }) async {
    _searchFocusNode.unfocus();
    final selectedId = currentFilter is SpecificCategoryFilter
        ? currentFilter.categoryId
        : null;
    final choice = await showAllCategoriesPickerSheet(
      context,
      categories: categories,
      selectedCategoryId: selectedId,
      kind: null,
      includeAllCategoriesOption: true,
      allCategoriesSelected: currentFilter is AllCategoriesFilter,
      noneLabel: 'Needs category',
    );
    if (choice == null || !mounted) return;
    final controller = ref.read(activityControllerProvider.notifier);
    switch (choice) {
      case PickerAllCategoriesChoice():
        controller.setCategoryFilter(const AllCategoriesFilter());
      case PickerNoneChoice():
        controller.setCategoryFilter(const NeedsCategoryFilter());
      case PickerCategoryChoice(:final category):
        controller.setCategoryFilter(SpecificCategoryFilter(category.id));
    }
  }

  void _clearAllFilters() {
    _lastLoadMoreRequestedForLimit = null;
    _searchFocusNode.unfocus();
    ref.read(activityControllerProvider.notifier).clearFilters();
  }

  String _categoryChipLabel(
    CategoryFilter filter,
    Map<String, Category> categoriesById,
  ) {
    return switch (filter) {
      AllCategoriesFilter() => 'Category',
      NeedsCategoryFilter() => 'Needs category',
      SpecificCategoryFilter(:final categoryId) =>
        categoriesById[categoryId]?.name ?? 'Category',
    };
  }

  @override
  Widget build(BuildContext context) {
    final filterState = ref.watch(activityControllerProvider);
    final controller = ref.read(activityControllerProvider.notifier);
    final pageAsync = ref.watch(activityPageProvider);
    final hasAnyAsync = ref.watch(hasAnyTransactionsProvider);
    final accountsAsync = ref.watch(accountsStreamProvider);
    final categoriesAsync = ref.watch(categoriesStreamProvider);
    final today = ref.watch(clockProvider).today();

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

    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final fadeBottom = bottomInset + KSize.tabBarOffset + KSize.tabBar;
    final hasActiveFilters = filterState.hasActiveFilters;

    final slivers = <Widget>[
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          KSpace.xl,
          KSpace.xl,
          KSpace.xl,
          KSpace.md,
        ),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Activity', style: KText.title.copyWith(color: context.kColors.ink)),
              const SizedBox(height: KSpace.lg),
              KTextField(
                label: 'Search',
                hintText: 'Description, category or amount',
                controller: _searchController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                prefixIcon: const ExcludeSemantics(
                  child: Icon(LucideIcons300.search),
                ),
                suffixIcon: SizedBox(
                  width: KSize.touchMin,
                  height: KSize.touchMin,
                  child: filterState.searchInput.isNotEmpty
                      ? Semantics(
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
                              final bg = state.pressed
                                  ? context.kColors.silver
                                  : KColors.transparent;
                              return Container(
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(
                                    KRadius.pill,
                                  ),
                                  border: state.focused
                                      ? Border.all(
                                          color: context.kColors.ink,
                                          width: KStroke.focus,
                                        )
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons300.x,
                                  size: KSpace.lg,
                                  color: context.kColors.ink,
                                ),
                              );
                            },
                          ),
                        )
                      : null,
                ),
                onChanged: controller.setSearch,
                onSubmitted: (_) => _searchFocusNode.unfocus(),
              ),
              const SizedBox(height: KSpace.sm),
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
                ],
                selectedValue: filterState.kind,
                onChanged: controller.setKind,
              ),
              const SizedBox(height: KSpace.sm),
            ],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
          child: Row(
            children: [
              KChip(
                label: ActivityPeriod.thisMonth.label,
                variant: filterState.period == ActivityPeriod.thisMonth
                    ? KChipVariant.selected
                    : KChipVariant.standard,
                leadingIcon: ExcludeSemantics(
                  child: Icon(
                    filterState.period == ActivityPeriod.thisMonth
                        ? LucideIcons300.check
                        : LucideIcons300.calendar,
                    size: KSpace.lg,
                  ),
                ),
                onPressed: () =>
                    controller.togglePeriod(ActivityPeriod.thisMonth),
              ),
              const SizedBox(width: KSpace.sm),
              KChip(
                label: ActivityPeriod.lastMonth.label,
                variant: filterState.period == ActivityPeriod.lastMonth
                    ? KChipVariant.selected
                    : KChipVariant.standard,
                leadingIcon: ExcludeSemantics(
                  child: Icon(
                    filterState.period == ActivityPeriod.lastMonth
                        ? LucideIcons300.check
                        : LucideIcons300.calendar,
                    size: KSpace.lg,
                  ),
                ),
                onPressed: () =>
                    controller.togglePeriod(ActivityPeriod.lastMonth),
              ),
              const SizedBox(width: KSpace.md),
              KChip(
                label: _categoryChipLabel(
                  filterState.categoryFilter,
                  categoriesById,
                ),
                variant: filterState.categoryFilter is! AllCategoriesFilter
                    ? KChipVariant.selected
                    : KChipVariant.standard,
                leadingIcon: ExcludeSemantics(
                  child: Icon(
                    filterState.categoryFilter is! AllCategoriesFilter
                        ? LucideIcons300.check
                        : LucideIcons300.tag,
                    size: KSpace.lg,
                  ),
                ),
                onPressed: () => unawaited(
                  _openCategoryFilterSheet(
                    currentFilter: filterState.categoryFilter,
                    categories: categories,
                  ),
                ),
              ),
              if (filterState.categoryFilter is! AllCategoriesFilter) ...[
                const SizedBox(width: KSpace.xs),
                Semantics(
                  button: true,
                  label: 'Clear category filter',
                  excludeSemantics: true,
                  child: KInteractiveSurface(
                    onTap: () => controller.setCategoryFilter(
                      const AllCategoriesFilter(),
                    ),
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
                              : context.kColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(KRadius.pill),
                          border: state.focused
                              ? Border.all(
                                  color: context.kColors.ink,
                                  width: KStroke.focus,
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          LucideIcons300.x,
                          size: KSpace.lg,
                          color: context.kColors.ink,
                        ),
                      );
                    },
                  ),
                ),
              ],
              if (hasActiveFilters) ...[
                const SizedBox(width: KSpace.sm),
                KButton(
                  label: 'Clear filters',
                  variant: KButtonVariant.ghost,
                  onPressed: _clearAllFilters,
                ),
              ],
            ],
          ),
        ),
      ),
      const SliverToBoxAdapter(child: SizedBox(height: KSpace.md)),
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
              child: KCard(
                child: KEmptyState(
                  icon: Icon(LucideIcons300.circleAlert),
                  title: 'Could not load activity',
                  message: 'Your transactions could not be read right now.',
                ),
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
                  child: KCard(
                    child: showNoResults
                        ? KEmptyState(
                            icon: const Icon(LucideIcons300.searchX),
                            title: 'No matching transactions',
                            message: 'Try another search term or clear your active filters.',
                            actionLabel: 'Clear filters',
                            onAction: _clearAllFilters,
                          )
                        : KEmptyState(
                            icon: const Icon(LucideIcons300.receiptText),
                            title: 'Nothing to review yet',
                            message: 'Add your first spent or received entry to see it grouped by date here.',
                            actionLabel: 'Add transaction',
                            onAction: () =>
                                unawaited(showAddTransactionSheet(context)),
                          ),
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
                      topPadding: g == 0 ? KSpace.xs : KSpace.lg,
                      textScaler: textScaler,
                      textDirection: textDirection,
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: KSpace.xl),
                    sliver: DecoratedSliver(
                      decoration: BoxDecoration(
                        color: context.kColors.surface,
                        borderRadius: BorderRadius.circular(KRadius.card),
                        border: Border.all(
                          color: context.kColors.hairline,
                          width: KStroke.hairline,
                        ),
                      ),
                      sliver: SliverPadding(
                        padding: const EdgeInsets.all(KStroke.hairline),
                        sliver: SliverList.builder(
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
                      ),
                    ),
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

    // Extra bottom clearance so the last row scrolls cleanly above the tab bar.
    slivers.add(
      SliverToBoxAdapter(
        child: SizedBox(height: KSize.scrollBottomPad + bottomInset),
      ),
    );

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: CustomScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: slivers,
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: fadeBottom + KSize.fadeHeight,
          child: IgnorePointer(
            child: Column(
              children: [
                Container(
                  height: KSize.fadeHeight,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [KColors.transparent, context.kColors.canvas],
                    ),
                  ),
                ),
                Expanded(child: Container(color: context.kColors.canvas)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ActivityDateHeaderDelegate extends SliverPersistentHeaderDelegate {
  _ActivityDateHeaderDelegate({
    required this.label,
    required this.topPadding,
    required this.textScaler,
    required this.textDirection,
  }) : _extent = _measureExtent(label, topPadding, textScaler, textDirection);

  final String label;
  final double topPadding;
  final TextScaler textScaler;
  final TextDirection textDirection;
  final double _extent;

  static double _measureExtent(
    String label,
    double topPadding,
    TextScaler textScaler,
    TextDirection textDirection,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: KText.caption),
      maxLines: 1,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout();
    final height = topPadding + painter.height.ceilToDouble() + KSpace.sm;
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
    // Opaque-ish ~92% canvas fill with NO blur (design refresh v2 rule).
    return Container(
      color: context.kColors.canvasSticky,
      padding: EdgeInsets.fromLTRB(
        KSpace.xl + KSpace.xs,
        topPadding,
        KSpace.xl + KSpace.xs,
        KSpace.sm,
      ),
      alignment: Alignment.bottomLeft,
      child: Semantics(
        header: true,
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: KText.caption.copyWith(color: context.kColors.textSecondary),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _ActivityDateHeaderDelegate oldDelegate) {
    return label != oldDelegate.label ||
        topPadding != oldDelegate.topPadding ||
        textScaler != oldDelegate.textScaler ||
        textDirection != oldDelegate.textDirection;
  }
}

class _ActivitySkeletonCard extends StatelessWidget {
  const _ActivitySkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const KCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KSkeletonBox(height: KSpace.xl),
          SizedBox(height: KSpace.md),
          KSkeletonBox(height: KSpace.xl),
          SizedBox(height: KSpace.md),
          KSkeletonBox(height: KSpace.xl),
        ],
      ),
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

  static const double _minInlineTitleWidth = 100;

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
        ? '$sourceAccount to ${accountsById[tx.toAccountId]?.name ?? 'Account'}'
        : sourceAccount;

    final category = tx.categoryId == null
        ? null
        : categoriesById[tx.categoryId!];
    final isTransfer = tx.type == TransactionType.transfer;
    final needsCategory = !isTransfer && category == null;

    // Show each badge exactly once: reserve trailingBadge for Voided, Refund,
    // or Transfer when applicable; otherwise use trailingBadge for "Needs
    // category" and never duplicate it inside subtitle.
    final String? badge;
    final subtitleParts = <String>[];
    if (tx.isVoided) {
      badge = 'Voided';
      if (needsCategory) {
        subtitleParts.add('Needs category');
      } else if (category != null) {
        subtitleParts.add(category.name);
      }
    } else if (tx.type == TransactionType.refund) {
      badge = 'Refund';
      if (needsCategory) {
        subtitleParts.add('Needs category');
      } else if (category != null) {
        subtitleParts.add(category.name);
      }
    } else if (isTransfer) {
      badge = 'Transfer';
    } else if (needsCategory) {
      badge = 'Needs category';
    } else {
      badge = null;
      subtitleParts.add(category!.name);
    }

    if (showAccount) {
      subtitleParts.add(accountLabel);
    }
    final subtitle = subtitleParts.join(' · ');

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

    final iconData = category != null
        ? iconForCategoryKey(category.iconKey)
        : (needsCategory
              ? LucideIcons300.circleHelp
              : switch (tx.type) {
                  TransactionType.expense => LucideIcons300.arrowUpRight,
                  TransactionType.income => LucideIcons300.arrowDownLeft,
                  TransactionType.transfer => LucideIcons300.arrowLeftRight,
                  TransactionType.refund => LucideIcons300.rotateCcw,
                });

    final badgeColor = switch (tone) {
      KAmountTone.spent => context.kColors.ink,
      KAmountTone.received => context.kColors.received,
      KAmountTone.transfer => context.kColors.textSecondary,
    };

    final semanticLabel = buildActivityRowSemanticLabel(
      tx: tx,
      title: title,
      categoryName: category?.name,
      accountLabel: accountLabel,
      showAccount: showAccount,
      today: today,
    );

    final textScaler = MediaQuery.textScalerOf(context);

    Widget buildBadge(String text) => Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.visible,
      style: KText.caption.copyWith(color: badgeColor),
    );

    final iconTile = KCategoryTile(
      categoryId: category?.id,
      icon: Icon(iconData),
    );

    final titleColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: KText.rowTitle.copyWith(color: context.kColors.ink),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: KSpace.xs),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: KText.secondary.copyWith(color: context.kColors.textSecondary),
          ),
        ],
      ],
    );

    Widget buildAmountDisplay({TextAlign textAlign = TextAlign.right}) {
      final text = KAmountText(
        amount: amountText,
        tone: tone,
        textAlign: textAlign,
        animateChanges: false,
      );
      if (!isTransfer) return text;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(
              LucideIcons300.arrowLeftRight,
              size: KSpace.lg,
              color: context.kColors.textSecondary,
            ),
          ),
          const SizedBox(width: KSpace.xs),
          text,
        ],
      );
    }

    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: KSize.listRowMin),
            padding: const EdgeInsets.symmetric(
              horizontal: KSpace.lg,
              vertical: KSpace.md,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textDirection = Directionality.of(context);
                final amountPainter = TextPainter(
                  text: TextSpan(text: amountText, style: KText.rowAmount),
                  maxLines: 1,
                  textDirection: textDirection,
                  textScaler: textScaler,
                )..layout();
                final amountWidth =
                    amountPainter.width +
                    (isTransfer ? KSpace.lg + KSpace.xs : 0.0);
                amountPainter.dispose();

                var badgeWidth = 0.0;
                if (badge != null) {
                  final badgePainter = TextPainter(
                    text: TextSpan(text: badge, style: KText.caption),
                    maxLines: 1,
                    textDirection: textDirection,
                    textScaler: textScaler,
                  )..layout();
                  badgeWidth = badgePainter.width;
                  badgePainter.dispose();
                }

                final trailingWidth = amountWidth > badgeWidth
                    ? amountWidth
                    : badgeWidth;
                final availableForTextAndAmount =
                    constraints.maxWidth - KSize.iconCircle - KSpace.md;
                final stackAmountBelow =
                    availableForTextAndAmount - trailingWidth - KSpace.md <
                    _minInlineTitleWidth;

                if (stackAmountBelow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          iconTile,
                          const SizedBox(width: KSpace.md),
                          Expanded(child: titleColumn),
                        ],
                      ),
                      const SizedBox(height: KSpace.sm),
                      Wrap(
                        spacing: KSpace.sm,
                        runSpacing: KSpace.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          buildAmountDisplay(textAlign: TextAlign.left),
                          if (badge != null) buildBadge(badge),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    iconTile,
                    const SizedBox(width: KSpace.md),
                    Expanded(child: titleColumn),
                    const SizedBox(width: KSpace.md),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        buildAmountDisplay(),
                        if (badge != null) ...[
                          const SizedBox(height: KSpace.xs),
                          buildBadge(badge),
                        ],
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          if (entry.showDivider)
            const Divider(indent: KSpace.lg, endIndent: KSpace.lg),
        ],
      ),
    );
  }
}
