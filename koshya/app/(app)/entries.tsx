import React, { useState, useMemo, useCallback } from 'react';
import { View, StyleSheet } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import { FlashList } from '@shopify/flash-list';
import * as Haptics from '../../src/utils/haptics';
import { colors, space, gutter } from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { BackButton } from '../../src/components/BackButton';
import { Segmented } from '../../src/components/Segmented';
import { DayHeader } from '../../src/features/spending/components/DayHeader';
import { EntryRow } from '../../src/features/spending/components/EntryRow';
import { EntrySheet } from '../../src/features/spending/components/EntrySheet';
import { AddEditSheet } from '../../src/features/spending/components/AddEditSheet';
import { EmptyState } from '../../src/features/spending/components/EmptyState';
import { useSpendingData } from '../../src/features/spending/useSpendingData';
import { ToastProvider, ToastHost, useToast } from '../../src/context/ToastContext';
import { getTransactionsRepository } from '../../src/db/databaseService';
import { groupByDay } from '../../src/domain/spending';
import { formatMoney } from '../../src/utils/money';
import { monthLabel } from '../../src/utils/dates';
import { Transaction } from '../../src/domain/types';

type EntriesListItem =
  | { kind: 'upcomingHeader'; count: number }
  | { kind: 'upcomingEntry'; transaction: Transaction }
  | { kind: 'dayHeader'; date: string; spentMinor: number }
  | { kind: 'entry'; transaction: Transaction }
  | { kind: 'empty'; variant: 'emptyMonth' | 'filteredEmpty' };

function EntriesScreenInner() {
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
  const [editingTx, setEditingTx] = useState<Transaction | null>(null);

  const { showToast } = useToast();
  const {
    transactions,
    categories,
    allAccounts,
    refundedByExpenseId,
  } = useSpendingData(monthKey);

  const scopedTransactions = useMemo(() => {
    return transactions.filter((tx) => {
      if (categoryFilter !== null && tx.categoryId !== categoryFilter) {
        return false;
      }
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

  const filteredTransactions = useMemo(() => {
    if (activeTab === 'Spent') {
      return scopedTransactions.filter(
        (tx) => tx.type === 'expense' || tx.type === 'refund'
      );
    }
    if (activeTab === 'Received') {
      return scopedTransactions.filter((tx) => tx.type === 'income');
    }
    return scopedTransactions;
  }, [scopedTransactions, activeTab]);

  const listData: EntriesListItem[] = useMemo(() => {
    if (filteredTransactions.length === 0) {
      return [
        {
          kind: 'empty',
          variant: categoryFilter || fromDay || toDay ? 'filteredEmpty' : 'emptyMonth',
        },
      ];
    }

    const upcomingTxs = filteredTransactions.filter(
      (tx) => tx.status === 'pending'
    );
    const postedTxs = filteredTransactions.filter(
      (tx) => tx.status !== 'pending'
    );
    const items: EntriesListItem[] = [];

    if (upcomingTxs.length > 0) {
      items.push({ kind: 'upcomingHeader', count: upcomingTxs.length });
      for (const tx of upcomingTxs) {
        items.push({ kind: 'upcomingEntry', transaction: tx });
      }
    }

    const dayGroups = groupByDay(postedTxs);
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

  const handleMarkPosted = useCallback(
    (tx: Transaction) => {
      try {
        const repo = getTransactionsRepository();
        const updated = repo.markPosted
          ? repo.markPosted(tx.id)
          : repo.update(tx.id, { status: 'posted' });
        if (updated) {
          Haptics.notificationSuccess();
          showToast({ message: 'Marked as posted' });
        }
      } catch (err) {
        showToast({
          message: err instanceof Error ? err.message : 'Could not post entry.',
        });
      }
    },
    [showToast]
  );

  const handleDeleteTx = useCallback(
    (tx: Transaction) => {
      const repo = getTransactionsRepository();
      if (repo.remove(tx.id)) {
        showToast({
          message: 'Entry deleted',
          actionLabel: 'Undo',
          onAction: () => {
            repo.restore(tx.id);
          },
        });
      }
    },
    [showToast]
  );

  const handleTabChange = (val: string) => {
    Haptics.selectionAsync();
    setActiveTab(val as 'All' | 'Spent' | 'Received');
  };

  const renderItem = useCallback(
    ({ item }: { item: EntriesListItem }) => {
      if (item.kind === 'upcomingHeader') {
        return (
          <View style={styles.upcomingHeader}>
            <Text variant="label" color="accent">
              Upcoming ({item.count})
            </Text>
            <Text variant="caption" color="text3">
              Excluded from totals
            </Text>
          </View>
        );
      }
      if (item.kind === 'upcomingEntry') {
        return (
          <EntryRow
            transaction={item.transaction}
            categories={categories}
            accounts={allAccounts}
            refundedMinor={refundedByExpenseId[item.transaction.id] ?? 0}
            onPress={setSelectedTx}
            onMarkPosted={handleMarkPosted}
          />
        );
      }
      if (item.kind === 'dayHeader') {
        return <DayHeader date={item.date} spentMinor={item.spentMinor} />;
      }
      if (item.kind === 'entry') {
        return (
          <EntryRow
            transaction={item.transaction}
            categories={categories}
            accounts={allAccounts}
            refundedMinor={refundedByExpenseId[item.transaction.id] ?? 0}
            onPress={setSelectedTx}
          />
        );
      }
      return <EmptyState variant={item.variant} />;
    },
    [categories, allAccounts, refundedByExpenseId, handleMarkPosted]
  );

  const getItemType = useCallback((item: EntriesListItem) => item.kind, []);
  const keyExtractor = useCallback((item: EntriesListItem, index: number) => {
    if (item.kind === 'upcomingHeader') return 'upcoming-header';
    if (item.kind === 'upcomingEntry') return `upcoming-${item.transaction.id}`;
    if (item.kind === 'dayHeader') return `header-${item.date}`;
    if (item.kind === 'entry') return `tx-${item.transaction.id}`;
    return `empty-${index}`;
  }, []);

  return (
    <Screen scroll={false}>
      <View style={styles.topNav}>
        <BackButton />
      </View>

      <View style={styles.header}>
        <Text variant="pageTitle" color="text1">
          Entries
        </Text>
        <Text variant="caption" color="text2" style={styles.monthCaption}>
          {monthLabel(monthKey)}
        </Text>
      </View>

      <View style={styles.segmentedWrapper}>
        <Segmented
          options={['All', 'Spent', 'Received']}
          value={activeTab}
          onChange={handleTabChange}
        />
      </View>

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

      <EntrySheet
        visible={selectedTx !== null}
        transaction={selectedTx}
        categories={categories}
        accounts={allAccounts}
        refundedByExpenseId={refundedByExpenseId}
        onClose={() => setSelectedTx(null)}
        onEdit={(tx) => setEditingTx(tx)}
        onDelete={handleDeleteTx}
        onMarkPosted={handleMarkPosted}
        onRefundCreated={(refundTx) => {
          showToast({
            message: `Refunded ${formatMoney(refundTx.amountMinor, refundTx.currency, false)}`,
          });
        }}
      />

      <AddEditSheet
        visible={editingTx !== null}
        initialTransaction={editingTx}
        currentMonthKey={monthKey}
        onClose={() => setEditingTx(null)}
        onSaved={(_tx, _isNew, message) => {
          showToast({ message });
        }}
      />

      <ToastHost />
    </Screen>
  );
}

export default function EntriesScreen() {
  return (
    <ToastProvider>
      <EntriesScreenInner />
    </ToastProvider>
  );
}

const styles = StyleSheet.create({
  topNav: {
    alignItems: 'flex-start',
    marginBottom: space.xs,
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
  upcomingHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
    borderBottomWidth: 1,
    borderBottomColor: colors.line,
  },
  listContainer: {
    flex: 1,
  },
  listContent: {
    paddingBottom: space.xl,
  },
});
