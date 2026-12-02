import React, { useMemo, useState, useCallback } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated from 'react-native-reanimated';
import { ScreenScaffold } from '../../components/ScreenScaffold';
import { Text } from '../../components/Text';
import { Button } from '../../components/Button';
import { Money } from '../../components/Money';
import { Divider } from '../../components/Divider';
import { useFocusEntrance } from '../../design/motion';
import { colors, radius, space } from '../../design/theme';
import {
  useAccountBalances,
  useMonthlySummary,
  useUpcomingTransactionsMapped,
} from '../../hooks/useLedgerHooks';
import {
  AccountBalanceValue,
  formatAccountKindLabel,
} from './components/AccountSheet';
import { useOverlay } from '../../context/OverlayContext';
import { useToast } from '../../context/ToastContext';
import { getTransactionsRepository } from '../../db/databaseService';
import { Transaction } from '../../domain/types';
import { formatDayLabel, monthKeyOf, monthLabel, todayLocal } from '../../utils/dates';
import * as Haptics from '../../utils/haptics';

export default function HomeScreen({
  isFocused = true,
}: { isFocused?: boolean } = {}) {
  const { styles: entranceStyles } = useFocusEntrance(0, 5);
  const currentMonthKey = monthKeyOf(todayLocal());

  const balances = useAccountBalances();
  const summary = useMonthlySummary(currentMonthKey);
  const upcomingTxs = useUpcomingTransactionsMapped();

  const { openAccountSheet, openEntrySheet } = useOverlay();
  const { showToast } = useToast();
  const [showArchived, setShowArchived] = useState(false);

  const activeBalances = useMemo(
    () => balances.filter((b) => !b.archived),
    [balances]
  );
  const archivedBalances = useMemo(
    () => balances.filter((b) => b.archived),
    [balances]
  );

  const accountNameById = useMemo(() => {
    const map = new Map<string, string>();
    for (const b of balances) {
      map.set(b.accountId, b.name);
    }
    return map;
  }, [balances]);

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
          message:
            err instanceof Error ? err.message : 'Could not mark entry posted.',
        });
      }
    },
    [showToast]
  );

  return (
    <ScreenScaffold
      title="Home"
      subtitle={monthLabel(currentMonthKey)}
      titleEntranceStyle={entranceStyles[0]}
    >
      {/* 1. This Month Summary (transfers and pending excluded, refunds netted) */}
      <Animated.View style={[styles.section, entranceStyles[1]]}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          This month
        </Text>
        <View style={styles.summaryRow}>
          <Text variant="body" color="text2">
            Spent
          </Text>
          <Money
            minor={Math.max(0, summary.spendingMinor)}
            tone="neutral"
            hideZeroFraction
          />
        </View>
        <Divider />
        <View style={styles.summaryRow}>
          <Text variant="body" color="text2">
            Income
          </Text>
          <Money
            minor={summary.incomeMinor}
            tone="positive"
            signed
            hideZeroFraction
          />
        </View>
        <Divider />
        <View style={styles.summaryRow}>
          <Text variant="body" color="text2">
            Net cash flow
          </Text>
          <Money
            minor={summary.netCashFlowMinor}
            tone={
              summary.netCashFlowMinor > 0
                ? 'positive'
                : summary.netCashFlowMinor < 0
                ? 'negative'
                : 'neutral'
            }
            signed={summary.netCashFlowMinor > 0}
            hideZeroFraction
          />
        </View>
      </Animated.View>

      {/* 2. Accounts section (Add, Rename, Archive; debt shown as owed) */}
      <Animated.View style={[styles.section, entranceStyles[2]]}>
        <View style={styles.sectionHeaderRow}>
          <Text variant="heading" color="text1">
            Accounts
          </Text>
          <Pressable
            onPress={() => {
              Haptics.selectionAsync();
              openAccountSheet(null);
            }}
            style={({ pressed }) => [
              styles.addChip,
              pressed && styles.pressed,
            ]}
            accessibilityRole="button"
            accessibilityLabel="Add account"
          >
            <Text variant="label" color="text1">
              Add account
            </Text>
          </Pressable>
        </View>

        {activeBalances.map((acc) => {
          const isDebt = acc.kind === 'credit_card' || acc.kind === 'loan';
          const dotColor =
            isDebt && acc.balanceMinor < 0 ? colors.negative : colors.text2;
          return (
            <View key={acc.accountId}>
              <Pressable
                onPress={() => {
                  Haptics.selectionAsync();
                  openAccountSheet(acc);
                }}
                style={({ pressed }) => [
                  styles.accountRow,
                  pressed && styles.rowPressed,
                ]}
                accessibilityRole="button"
                accessibilityLabel={`${acc.name}, ${formatAccountKindLabel(acc.kind)}`}
              >
                <View style={styles.accountLeft}>
                  <View
                    style={[styles.dot, { backgroundColor: dotColor }]}
                  />
                  <View style={styles.accountTextWrap}>
                    <Text variant="body" color="text1" numberOfLines={1}>
                      {acc.name}
                    </Text>
                    <Text variant="caption" color="text2" numberOfLines={1}>
                      {formatAccountKindLabel(acc.kind)}
                    </Text>
                  </View>
                </View>
                <AccountBalanceValue
                  balanceMinor={acc.balanceMinor}
                  kind={acc.kind}
                  currency={acc.currency === 'USD' ? 'USD' : 'INR'}
                />
              </Pressable>
              <Divider />
            </View>
          );
        })}

        {archivedBalances.length > 0 ? (
          <View style={styles.archivedBlock}>
            <Button
              label={
                showArchived
                  ? `Hide archived (${archivedBalances.length})`
                  : `Show archived (${archivedBalances.length})`
              }
              variant="ghost"
              onPress={() => setShowArchived((v) => !v)}
            />
            {showArchived
              ? archivedBalances.map((acc) => (
                  <View key={acc.accountId}>
                    <Pressable
                      onPress={() => {
                        Haptics.selectionAsync();
                        openAccountSheet(acc);
                      }}
                      style={({ pressed }) => [
                        styles.accountRow,
                        pressed && styles.rowPressed,
                      ]}
                      accessibilityRole="button"
                    >
                      <View style={styles.accountLeft}>
                        <View
                          style={[styles.dot, { backgroundColor: colors.text3 }]}
                        />
                        <View style={styles.accountTextWrap}>
                          <Text variant="body" color="text2" numberOfLines={1}>
                            {acc.name}
                          </Text>
                          <Text variant="caption" color="text3" numberOfLines={1}>
                            {formatAccountKindLabel(acc.kind)} • Archived
                          </Text>
                        </View>
                      </View>
                      <AccountBalanceValue
                        balanceMinor={acc.balanceMinor}
                        kind={acc.kind}
                        currency={acc.currency === 'USD' ? 'USD' : 'INR'}
                      />
                    </Pressable>
                    <Divider />
                  </View>
                ))
              : null}
          </View>
        ) : null}
      </Animated.View>

      {/* 3. Upcoming (Pending) group across all dates */}
      {upcomingTxs.length > 0 ? (
        <Animated.View style={[styles.section, entranceStyles[3]]}>
          <View style={styles.sectionHeaderRow}>
            <Text variant="heading" color="text1">
              Upcoming
            </Text>
            <Text variant="caption" color="text2">
              Excluded from balances
            </Text>
          </View>

          {upcomingTxs.map((tx) => {
            const isTransfer = tx.type === 'transfer';
            const isIncome = tx.type === 'income';
            const fromName = accountNameById.get(tx.accountId) ?? 'Account';
            const toName = tx.toAccountId
              ? accountNameById.get(tx.toAccountId) ?? 'Account'
              : null;
            const title = isTransfer
              ? tx.note && tx.note.trim().length > 0
                ? tx.note
                : 'Transfer'
              : tx.note && tx.note.trim().length > 0
              ? tx.note
              : 'No note';
            const subtitle = toName
              ? `${formatDayLabel(tx.occurredOn)} • ${fromName} → ${toName}`
              : `${formatDayLabel(tx.occurredOn)} • ${fromName}`;

            return (
              <View key={tx.id}>
                <Pressable
                  onPress={() => openEntrySheet(tx)}
                  style={({ pressed }) => [
                    styles.upcomingRow,
                    pressed && styles.rowPressed,
                  ]}
                  accessibilityRole="button"
                >
                  <View style={styles.upcomingLeft}>
                    <Text variant="body" color="text1" numberOfLines={1}>
                      {title}
                    </Text>
                    <Text variant="caption" color="text2" numberOfLines={1}>
                      {subtitle}
                    </Text>
                  </View>

                  <View style={styles.upcomingRight}>
                    <Money
                      minor={tx.amountMinor}
                      currency={tx.currency}
                      tone={
                        isIncome
                          ? 'positive'
                          : isTransfer
                          ? 'transfer'
                          : 'neutral'
                      }
                      signed={isIncome}
                      hideZeroFraction
                    />
                    <Pressable
                      onPress={(e) => {
                        e.stopPropagation();
                        handleMarkPosted(tx);
                      }}
                      style={({ pressed }) => [
                        styles.markPostedChip,
                        pressed && styles.pressed,
                      ]}
                      accessibilityRole="button"
                      accessibilityLabel={`Mark ${title} as posted`}
                    >
                      <Text variant="caption" color="text1">
                        Mark as posted
                      </Text>
                    </Pressable>
                  </View>
                </Pressable>
                <Divider />
              </View>
            );
          })}
        </Animated.View>
      ) : null}
    </ScreenScaffold>
  );
}

const styles = StyleSheet.create({
  section: {
    marginTop: space.lg,
  },
  sectionTitle: {
    marginBottom: space.sm,
  },
  sectionHeaderRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: space.sm,
  },
  summaryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  addChip: {
    paddingHorizontal: space.md,
    paddingVertical: space.xs,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  pressed: {
    backgroundColor: colors.surface3,
  },
  rowPressed: {
    backgroundColor: colors.surface1,
  },
  accountRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  accountLeft: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    marginRight: space.md,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: radius.pill,
    marginRight: space.md,
  },
  accountTextWrap: {
    flex: 1,
  },
  archivedBlock: {
    marginTop: space.xs,
  },
  upcomingRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  upcomingLeft: {
    flex: 1,
    marginRight: space.md,
  },
  upcomingRight: {
    alignItems: 'flex-end',
    gap: space.xs,
  },
  markPostedChip: {
    paddingHorizontal: space.sm,
    paddingVertical: 4,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
});
