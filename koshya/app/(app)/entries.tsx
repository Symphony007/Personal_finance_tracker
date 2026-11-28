import React, { useState, useMemo, useCallback } from 'react';
import { View, StyleSheet } from 'react-native';
import { useLocalSearchParams, useRouter } from 'expo-router';
import { FlashList } from '@shopify/flash-list';
import * as Haptics from '../../src/utils/haptics';
import { colors, space, gutter } from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { Segmented } from '../../src/components/Segmented';
import { DayHeader } from '../../src/features/spending/components/DayHeader';
import { EntryRow } from '../../src/features/spending/components/EntryRow';
import { EntrySheet } from '../../src/features/spending/components/EntrySheet';
import { EmptyState } from '../../src/features/spending/components/EmptyState';
import { useSpendingData } from '../../src/features/spending/useSpendingData';
import { mockTransactionsRepository } from '../../src/repositories/mockTransactionsRepository';
import { groupByDay } from '../../src/domain/spending';
import { monthLabel } from '../../src/utils/dates';
import { Transaction } from '../../src/domain/types';

type EntriesListItem =
  | { kind: 'dayHeader'; date: string; spentMinor: number }
  | { kind: 'entry'; transaction: Transaction }
  | { kind: 'empty'; variant: 'emptyMonth' | 'filteredEmpty' };

export default function EntriesScreen() {
  const router = useRouter();
  const params = useLocalSearchParams<{
    month: string;
    category?: string;
    from?: string;
    to?: string;
  }>();

  const monthKey = params.month || '2026-11';
  const categoryFilter = params.category || null;
  const fromDay = params.from ? parseInt(params.from, 10) : null;
  const toDay = params.to ? parseInt(params.to, 10) : null;

  const [activeTab, setActiveTab] = useState<'All' | 'Spent' | 'Received'>('All');
  const [selectedTx, setSelectedTx] = useState<Transaction | null>(null);

  const { transactions, categories } = useSpendingData(monthKey);
  const accounts = useMemo(() => mockTransactionsRepository.accounts(), []);

  // Filter transactions according to route params (category, date range)
  const scopedTransactions = useMemo(() => {
    return transactions.filter((tx) => {
      // Category filter
      if (categoryFilter !== null && tx.categoryId !== categoryFilter) {
        return false;
      }
      // Date range filter
      if (fromDay !== null || toDay !== null) {
        const parts = tx.occurredOn.split('-');
        if (parts.length === 3) {
          const d = parseInt(parts[2], 10);
          if (fromDay !== null && d < fromDay) return false;
          if (toDay !== null && d > toDay) return false;
        }
      }
      return true;
    });
  }, [transactions, categoryFilter, fromDay, toDay]);

  // Tab filter: All | Spent | Received
  const filteredTransactions = useMemo(() => {
    if (activeTab === 'Spent') {
      return scopedTransactions.filter((tx) => tx.type === 'expense');
    }
    if (activeTab === 'Received') {
      return scopedTransactions.filter((tx) => tx.type === 'income');
    }
    return scopedTransactions; // All (includes transfers, expenses, income)
  }, [scopedTransactions, activeTab]);

  // Flattened FlashList items
  const listData: EntriesListItem[] = useMemo(() => {
    if (filteredTransactions.length === 0) {
      return [
        {
          kind: 'empty',
          variant: categoryFilter || fromDay || toDay ? 'filteredEmpty' : 'emptyMonth',
        },
      ];
    }

    const dayGroups = groupByDay(filteredTransactions);
    const items: EntriesListItem[] = [];

    for (const group of dayGroups) {
      items.push({
        kind: 'dayHeader',
        date: group.date,
        spentMinor: group.spentMinor,
      });
      for (const tx of group.items) {
        items.push({ kind: 'entry', transaction: tx });
      }
    }

    return items;
  }, [filteredTransactions, categoryFilter, fromDay, toDay]);

  const handleTabChange = (val: string) => {
    Haptics.selectionAsync();
    setActiveTab(val as 'All' | 'Spent' | 'Received');
  };

  const renderItem = useCallback(
    ({ item }: { item: EntriesListItem }) => {
      if (item.kind === 'dayHeader') {
        return <DayHeader date={item.date} spentMinor={item.spentMinor} />;
      }
      if (item.kind === 'entry') {
        return (
          <EntryRow
            transaction={item.transaction}
            categories={categories}
            accounts={accounts}
            onPress={setSelectedTx}
          />
        );
      }
      return <EmptyState variant={item.variant} />;
    },
    [categories, accounts]
  );

  const getItemType = useCallback((item: EntriesListItem) => item.kind, []);
  const keyExtractor = useCallback((item: EntriesListItem, index: number) => {
    if (item.kind === 'dayHeader') return `header-${item.date}`;
    if (item.kind === 'entry') return `tx-${item.transaction.id}`;
    return `empty-${index}`;
  }, []);

  return (
    <Screen scroll={false}>
      {/* Top Bar with Back action */}
      <View style={styles.topNav}>
        <Button
          variant="ghost"
          label="Back"
          onPress={() => router.back()}
          style={styles.backButton}
        />
      </View>

      {/* Header title */}
      <View style={styles.header}>
        <Text variant="pageTitle" color="text1">
          Entries
        </Text>
        <Text variant="caption" color="text2" style={styles.monthCaption}>
          {monthLabel(monthKey)}
        </Text>
      </View>

      {/* All | Spent | Received Segmented Control */}
      <View style={styles.segmentedWrapper}>
        <Segmented
          options={['All', 'Spent', 'Received']}
          value={activeTab}
          onChange={handleTabChange}
        />
      </View>

      {/* All Entries FlashList */}
      <View style={styles.listContainer}>
        <FlashList
          data={listData}
          renderItem={renderItem}
          getItemType={getItemType}
          keyExtractor={keyExtractor}
          showsVerticalScrollIndicator={false}
          contentContainerStyle={styles.listContent}
        />
      </View>

      {/* Read-only Entry Detail Sheet */}
      {selectedTx && (
        <EntrySheet
          transaction={selectedTx}
          categories={categories}
          accounts={accounts}
          onClose={() => setSelectedTx(null)}
        />
      )}
    </Screen>
  );
}

const styles = StyleSheet.create({
  topNav: {
    alignItems: 'flex-start',
    marginBottom: space.xs,
  },
  backButton: {
    marginLeft: -space.md,
  },
  header: {
    paddingBottom: space.sm,
  },
  monthCaption: {
    marginTop: space.xs,
  },
  segmentedWrapper: {
    marginVertical: space.sm,
  },
  listContainer: {
    flex: 1,
  },
  listContent: {
    paddingBottom: space.xl,
  },
});
