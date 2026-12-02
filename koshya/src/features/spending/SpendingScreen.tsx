import React, { useState, useMemo, useCallback, useEffect, useRef } from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import { FlashList } from '@shopify/flash-list';
import Animated from 'react-native-reanimated';
import * as Haptics from '../../utils/haptics';
import {
  colors,
  space,
  gutter,
  useAddButtonOffset,
} from '../../design/theme';
import { useFocusEntrance } from '../../design/motion';
import { breadcrumb } from '../../dev/breadcrumbs';
import { useRenderLoopDetector } from '../../utils/devUtils';
import { useOverlay } from '../../context/OverlayContext';
import { useToast } from '../../context/ToastContext';
import { ScreenScaffold } from '../../components/ScreenScaffold';
import { Text } from '../../components/Text';
import { Button } from '../../components/Button';
import { Segmented } from '../../components/Segmented';
import { MonthNavigator } from './components/MonthNavigator';
import { MonthTotalBlock } from './components/MonthTotalBlock';
import { BarChart } from './components/BarChart';
import { CategoryStrip } from './components/CategoryStrip';
import { EntryRow } from './components/EntryRow';
import { DayHeader } from './components/DayHeader';
import { EmptyState } from './components/EmptyState';
import { useSpendingData } from './useSpendingData';
import { getTransactionsRepository } from '../../db/databaseService';
import {
  spentTotal,
  dailyTotals,
  weeklyBuckets,
  categoryBreakdown,
  groupByDay,
} from '../../domain/spending';
import {
  todayLocal,
  monthKeyOf,
  addMonths,
  compareMonthKeys,
  shortMonth,
  formatDayLabel,
} from '../../utils/dates';
import { Transaction } from '../../domain/types';

type ListItem =
  | { kind: 'filterSummary'; title: string }
  | { kind: 'upcomingHeader'; count: number }
  | { kind: 'upcomingEntry'; transaction: Transaction }
  | { kind: 'dayHeader'; date: string; spentMinor: number }
  | { kind: 'entry'; transaction: Transaction }
  | { kind: 'seeAll'; totalCount: number }
  | { kind: 'empty'; variant: 'emptyMonth' | 'filteredEmpty' };

const SpendingHeader = React.memo(function SpendingHeader({
  largeTitle,
  content,
}: {
  largeTitle: React.ReactNode;
  content: React.ReactNode;
}) {
  return (
    <View>
      {largeTitle}
      {content}
    </View>
  );
});

export default function SpendingScreen({ isFocused = true }: { isFocused?: boolean } = {}) {
  useRenderLoopDetector('SpendingScreen');
  const router = useRouter();
  const currentMonthKey = monthKeyOf(todayLocal());

  const { styles: entranceStyles } = useFocusEntrance(1, 5);

  const [monthKey, setMonthKey] = useState(currentMonthKey);
  const [navDirection, setNavDirection] = useState<'prev' | 'next' | 'none'>('none');
  const [mode, setMode] = useState<'daily' | 'weekly'>('daily');
  const [selectedIndex, setSelectedIndex] = useState<number | null>(null);
  const [categoryFilter, setCategoryFilter] = useState<string | null>(null);

  const [highlightId, setHighlightId] = useState<string | null>(null);

  const { openEntrySheet, registerSpendingContext } = useOverlay();
  const { showToast } = useToast();

  const handleDeleteTx = useCallback(
    (tx: Transaction) => {
      const repo = getTransactionsRepository();
      const removed = repo.remove(tx.id);
      if (!removed) return;

      // Clear selection when underlying data changes
      setSelectedIndex(null);

      showToast({
        message: 'Entry deleted',
        actionLabel: 'Undo',
        onAction: () => {
          repo.restore(tx.id);
          setSelectedIndex(null);
          Haptics.selectionAsync();
        },
      });
    },
    [showToast]
  );

  const handleMarkPosted = useCallback(
    (tx: Transaction) => {
      try {
        const repo = getTransactionsRepository();
        const updated = repo.markPosted
          ? repo.markPosted(tx.id)
          : repo.update(tx.id, { status: 'posted' });
        if (updated) {
          setSelectedIndex(null);
          Haptics.notificationSuccess();
          showToast({ message: 'Marked as posted' });
        }
      } catch (err) {
        showToast({
          message:
            err instanceof Error ? err.message : 'Could not mark entry posted.',
        });
      }
    },
    [showToast]
  );

  const handleSaved = useCallback(
    (savedTx: Transaction, isNew: boolean, message: string) => {
      setSelectedIndex(null);

      const txMonth = monthKeyOf(savedTx.occurredOn);
      if (txMonth !== monthKey) {
        setMonthKey(txMonth);
      }
      setHighlightId(savedTx.id);
      setTimeout(() => {
        setHighlightId(null);
      }, 1200);

      if (isNew) {
        showToast({
          message,
          actionLabel: 'Undo',
          onAction: () => {
            getTransactionsRepository().remove(savedTx.id);
            setSelectedIndex(null);
            Haptics.selectionAsync();
          },
        });
      } else {
        showToast({
          message,
        });
      }
    },
    [monthKey, showToast]
  );

  const {
    transactions,
    categories,
    allAccounts,
    refundedByExpenseId,
    previousMonthTotal,
    earliestMonthKey,
  } = useSpendingData(monthKey);

  useEffect(() => {
    return registerSpendingContext({
      monthKey,
      categories,
      accounts: allAccounts,
      onSaved: handleSaved,
      onDelete: handleDeleteTx,
    });
  }, [registerSpendingContext, monthKey, categories, allAccounts, handleSaved, handleDeleteTx]);
  const addButtonOffset = useAddButtonOffset();
  const listRef = useRef<any>(null);
  const [scrollLocked, setScrollLocked] = useState(false);

  const handleScrubStart = useCallback(() => {
    try {
      breadcrumb('before list scroll lock');
      setScrollLocked(true);
      breadcrumb('after list scroll lock');
    } catch (err) {
      console.warn('[Spending] Error locking list scroll:', err);
    }
  }, []);

  const handleScrubEnd = useCallback(() => {
    try {
      breadcrumb('before list unlock');
      setScrollLocked(false);
      breadcrumb('after list unlock');
    } catch (err) {
      console.warn('[Spending] Error unlocking list scroll:', err);
    }
  }, []);

  // Navigation bounds
  const canPrev = earliestMonthKey ? compareMonthKeys(monthKey, earliestMonthKey) > 0 : true;
  const canNext = compareMonthKeys(monthKey, currentMonthKey) < 0;

  const handlePrevMonth = () => {
    setNavDirection('prev');
    setSelectedIndex(null);
    setCategoryFilter(null);
    setMonthKey((prev) => addMonths(prev, -1));
  };

  const handleNextMonth = () => {
    setNavDirection('next');
    setSelectedIndex(null);
    setCategoryFilter(null);
    setMonthKey((prev) => addMonths(prev, 1));
  };

  const handleModeChange = (val: string) => {
    Haptics.selectionAsync();
    setMode(val.toLowerCase() as 'daily' | 'weekly');
    setSelectedIndex(null);
  };

  // Month-level aggregates for chart & total block
  const monthSpentMinor = useMemo(() => spentTotal(transactions), [transactions]);
  const dailyAmounts = useMemo(() => dailyTotals(transactions, monthKey), [transactions, monthKey]);
  const weeklyB = useMemo(() => weeklyBuckets(transactions, monthKey), [transactions, monthKey]);

  // Scoped transactions for category breakdown (scoped by selectedIndex)
  const categoryScopedTxs = useMemo(() => {
    if (selectedIndex === null) {
      return transactions;
    }
    if (mode === 'daily') {
      const dayNum = selectedIndex + 1;
      const dayStr = String(dayNum).padStart(2, '0');
      const targetDate = `${monthKey}-${dayStr}`;
      return transactions.filter((tx) => tx.occurredOn === targetDate);
    } else {
      const bucket = weeklyB[selectedIndex];
      if (!bucket) return transactions;
      return transactions.filter((tx) => {
        const parts = tx.occurredOn.split('-');
        if (parts.length === 3) {
          const d = parseInt(parts[2], 10);
          return d >= bucket.startDay && d <= bucket.endDay;
        }
        return false;
      });
    }
  }, [transactions, selectedIndex, mode, monthKey, weeklyB]);

  // Category breakdown
  const categoryItems = useMemo(() => {
    return categoryBreakdown(categoryScopedTxs, categories);
  }, [categoryScopedTxs, categories]);

  // Scoped transactions for entries list (scoped by selectedIndex AND categoryFilter)
  const entriesScopedTxs = useMemo(() => {
    let list = categoryScopedTxs;
    if (categoryFilter !== null) {
      list = list.filter((tx) => tx.categoryId === categoryFilter);
    }
    return list;
  }, [categoryScopedTxs, categoryFilter]);

  // Is filter currently active?
  const isFilterActive = selectedIndex !== null || categoryFilter !== null;

  const handleClearFilters = useCallback(() => {
    Haptics.selectionAsync();
    setSelectedIndex(null);
    setCategoryFilter(null);
  }, []);

  // Filter summary text
  const filterSummaryTitle = useMemo(() => {
    if (!isFilterActive) return '';
    const parts: string[] = [];

    if (categoryFilter !== null) {
      const cat = categories.find((c) => c.id === categoryFilter);
      parts.push(cat?.name ?? 'Others');
    }

    if (selectedIndex !== null) {
      if (mode === 'daily') {
        const dayNum = selectedIndex + 1;
        const dayStr = String(dayNum).padStart(2, '0');
        parts.push(formatDayLabel(`${monthKey}-${dayStr}`));
      } else {
        const b = weeklyB[selectedIndex];
        if (b) {
          parts.push(`${b.startDay}-${b.endDay} ${shortMonth(monthKey)}`);
        }
      }
    }

    return `Showing ${parts.join(' • ')}`;
  }, [isFilterActive, categoryFilter, selectedIndex, categories, mode, monthKey, weeklyB]);

  // Build flattened list data: separate Upcoming group first, then up to 8 posted entries
  const { listData, totalEntriesCount } = useMemo(() => {
    const items: ListItem[] = [];
    const upcomingTxs = entriesScopedTxs.filter((tx) => tx.status === 'pending');
    const postedTxs = entriesScopedTxs.filter((tx) => tx.status !== 'pending');
    const totalCount = entriesScopedTxs.length;

    if (isFilterActive) {
      items.push({ kind: 'filterSummary', title: filterSummaryTitle });
    }

    if (totalCount === 0) {
      items.push({
        kind: 'empty',
        variant: isFilterActive ? 'filteredEmpty' : 'emptyMonth',
      });
      return { listData: items, totalEntriesCount: totalCount };
    }

    if (upcomingTxs.length > 0) {
      items.push({ kind: 'upcomingHeader', count: upcomingTxs.length });
      for (const tx of upcomingTxs) {
        items.push({ kind: 'upcomingEntry', transaction: tx });
      }
    }

    // Group posted entries by day
    const dayGroups = groupByDay(postedTxs);
    let count = 0;
    const MAX_ENTRIES = 8;

    for (const group of dayGroups) {
      if (count >= MAX_ENTRIES) break;

      const remainingSlots = MAX_ENTRIES - count;
      const sliceItems = group.items.slice(0, remainingSlots);

      items.push({
        kind: 'dayHeader',
        date: group.date,
        spentMinor: group.spentMinor,
      });

      for (const tx of sliceItems) {
        items.push({ kind: 'entry', transaction: tx });
        count++;
      }
    }

    if (postedTxs.length > MAX_ENTRIES) {
      items.push({ kind: 'seeAll', totalCount: postedTxs.length });
    }

    return { listData: items, totalEntriesCount: totalCount };
  }, [entriesScopedTxs, isFilterActive, filterSummaryTitle]);

  const handleSeeAll = () => {
    Haptics.selectionAsync();

    let fromDay: string | undefined;
    let toDay: string | undefined;

    if (selectedIndex !== null) {
      if (mode === 'daily') {
        const d = String(selectedIndex + 1);
        fromDay = d;
        toDay = d;
      } else {
        const b = weeklyB[selectedIndex];
        if (b) {
          fromDay = String(b.startDay);
          toDay = String(b.endDay);
        }
      }
    }

    router.push({
      pathname: '/(app)/entries',
      params: {
        month: monthKey,
        category: categoryFilter ?? undefined,
        from: fromDay,
        to: toDay,
      },
    });
  };

  // Memoized ListHeaderComponent to prevent Skia remounting on list changes
  const listHeaderComponent = useMemo(() => {
    return (
      <View style={styles.headerContent}>
        {/* Block 0: Month Navigator */}
        <Animated.View style={entranceStyles[0]}>
          <MonthNavigator
            monthKey={monthKey}
            onPrev={handlePrevMonth}
            onNext={handleNextMonth}
            canPrev={canPrev}
            canNext={canNext}
          />
        </Animated.View>

        {/* Block 1: Month Total Block */}
        <Animated.View style={entranceStyles[1]}>
          <MonthTotalBlock
            monthKey={monthKey}
            spentTotalMinor={monthSpentMinor}
            previousMonthTotalMinor={previousMonthTotal}
            navDirection={navDirection}
          />
        </Animated.View>

        {/* Block 2: Daily | Weekly Segmented Control */}
        <Animated.View style={[styles.segmentedContainer, entranceStyles[2]]}>
          <Segmented
            options={['Daily', 'Weekly']}
            value={mode === 'daily' ? 'Daily' : 'Weekly'}
            onChange={handleModeChange}
          />
        </Animated.View>

        {/* Block 3: Skia Bar Chart */}
        <Animated.View style={entranceStyles[3]}>
          <BarChart
            mode={mode}
            monthKey={monthKey}
            dailyAmounts={dailyAmounts}
            weeklyBuckets={weeklyB}
            selectedIndex={selectedIndex}
            onSelectIndex={setSelectedIndex}
            monthTotalMinor={monthSpentMinor}
            isFocused={isFocused}
            onScrubStart={handleScrubStart}
            onScrubEnd={handleScrubEnd}
          />
        </Animated.View>

        {/* Block 4: Categories Strip & Section Header */}
        <Animated.View style={entranceStyles[4]}>
          {monthSpentMinor > 0 && categoryItems.length > 0 ? (
            <CategoryStrip
              categories={categoryItems}
              selectedCategoryId={categoryFilter}
              onSelectCategory={setCategoryFilter}
            />
          ) : null}

          {/* Section title for Entries */}
          {totalEntriesCount > 0 && !isFilterActive ? (
            <Text variant="heading" color="text1" style={styles.recentEntriesHeading}>
              Recent entries
            </Text>
          ) : null}
        </Animated.View>
      </View>
    );
  }, [
    monthKey,
    canPrev,
    canNext,
    monthSpentMinor,
    previousMonthTotal,
    navDirection,
    mode,
    dailyAmounts,
    weeklyB,
    selectedIndex,
    categoryItems,
    categoryFilter,
    totalEntriesCount,
    isFilterActive,
    isFocused,
    handleScrubStart,
    handleScrubEnd,
    entranceStyles,
  ]);

  const renderItem = useCallback(
    ({ item }: { item: ListItem }) => {
      switch (item.kind) {
        case 'filterSummary':
          return (
            <View style={styles.filterSummaryRow}>
              <Text variant="caption" color="text2" numberOfLines={1} style={styles.filterText}>
                {item.title}
              </Text>
              <Button
                label="Clear"
                variant="ghost"
                onPress={handleClearFilters}
              />
            </View>
          );
        case 'upcomingHeader':
          return (
            <View style={styles.filterSummaryRow}>
              <Text variant="label" color="accent">
                Upcoming ({item.count})
              </Text>
              <Text variant="caption" color="text3">
                Excluded from totals
              </Text>
            </View>
          );
        case 'upcomingEntry':
          return (
            <EntryRow
              transaction={item.transaction}
              categories={categories}
              accounts={allAccounts}
              refundedMinor={refundedByExpenseId[item.transaction.id] ?? 0}
              onPress={openEntrySheet}
              onMarkPosted={handleMarkPosted}
              isHighlighted={item.transaction.id === highlightId}
            />
          );
        case 'dayHeader':
          return <DayHeader date={item.date} spentMinor={item.spentMinor} />;
        case 'entry':
          return (
            <EntryRow
              transaction={item.transaction}
              categories={categories}
              accounts={allAccounts}
              refundedMinor={refundedByExpenseId[item.transaction.id] ?? 0}
              onPress={openEntrySheet}
              isHighlighted={item.transaction.id === highlightId}
            />
          );
        case 'seeAll':
          return (
            <View style={styles.seeAllContainer}>
              <Button
                label={`See all ${item.totalCount} entries`}
                variant="secondary"
                onPress={handleSeeAll}
                style={styles.seeAllButton}
              />
            </View>
          );
        case 'empty':
          return (
            <EmptyState
              variant={item.variant}
              onClear={handleClearFilters}
            />
          );
      }
    },
    [categories, allAccounts, refundedByExpenseId, highlightId, openEntrySheet, handleMarkPosted, handleClearFilters, handleSeeAll]
  );

  const getItemType = useCallback((item: ListItem) => item.kind, []);
  const keyExtractor = useCallback((item: ListItem, index: number) => {
    switch (item.kind) {
      case 'filterSummary':
        return 'filter-summary';
      case 'upcomingHeader':
        return 'upcoming-header';
      case 'upcomingEntry':
        return `upcoming-${item.transaction.id}`;
      case 'dayHeader':
        return `header-${item.date}`;
      case 'entry':
        return `tx-${item.transaction.id}`;
      case 'seeAll':
        return 'see-all-button';
      case 'empty':
        return `empty-${item.variant}`;
      default:
        return `item-${index}`;
    }
  }, []);

  return (
    <View style={styles.root}>
      <ScreenScaffold
        title="Spending"
        renderScroll={({ onScrollJS, largeTitle }) => (
          <FlashList<ListItem>
            ref={listRef}
            data={listData}
            renderItem={renderItem}
            getItemType={getItemType}
            keyExtractor={keyExtractor}
            onScroll={onScrollJS}
            scrollEventThrottle={16}
            scrollEnabled={!scrollLocked}
            showsVerticalScrollIndicator={false}
            ListHeaderComponent={
              <SpendingHeader
                largeTitle={largeTitle}
                content={listHeaderComponent}
              />
            }
            contentContainerStyle={{
              paddingHorizontal: gutter,
              paddingBottom: addButtonOffset + space.xl,
            }}
            style={styles.list}
          />
        )}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: colors.bg,
  },
  list: {
    flex: 1,
  },
  headerContent: {
    paddingBottom: space.sm,
  },
  segmentedContainer: {
    marginVertical: space.sm,
  },
  recentEntriesHeading: {
    marginTop: space.lg,
    marginBottom: space.xs,
  },
  filterSummaryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
    marginBottom: space.xs,
  },
  filterText: {
    flex: 1,
    marginRight: space.md,
  },
  seeAllContainer: {
    marginTop: space.lg,
    marginBottom: space.md,
  },
  seeAllButton: {
    width: '100%',
  },
});
