import React, { useMemo, useState } from 'react';
import { View, StyleSheet } from 'react-native';
import Animated from 'react-native-reanimated';
import { ScreenScaffold } from '../../components/ScreenScaffold';
import { Text } from '../../components/Text';
import { Money } from '../../components/Money';
import { Divider } from '../../components/Divider';
import { MonthNavigator } from '../spending/components/MonthNavigator';
import { AccountBalanceValue, formatAccountKindLabel } from '../home/components/AccountSheet';
import { useFocusEntrance } from '../../design/motion';
import { colors, radius, space } from '../../design/theme';
import {
  useAccountBalances,
  useEarliestTransactionMonth,
  useMonthlySummary,
} from '../../hooks/useLedgerHooks';
import { isDebtAccountKind } from '../../domain/accounting';
import {
  addMonths,
  compareMonthKeys,
  monthKeyOf,
  todayLocal,
} from '../../utils/dates';

export default function InsightsScreen({
  isFocused = true,
}: { isFocused?: boolean } = {}) {
  const { styles: entranceStyles } = useFocusEntrance(3, 5);
  const currentMonthKey = monthKeyOf(todayLocal());
  const [monthKey, setMonthKey] = useState(currentMonthKey);

  const summary = useMonthlySummary(monthKey);
  const balances = useAccountBalances();
  const earliestMonth = useEarliestTransactionMonth();

  const canPrev = earliestMonth
    ? compareMonthKeys(monthKey, earliestMonth) > 0
    : false;
  const canNext = compareMonthKeys(monthKey, currentMonthKey) < 0;

  const categoriesByIdColor = useMemo(() => {
    const out = new Map<string, string>();
    summary.byCategory.forEach((cat, idx) => {
      out.set(cat.categoryName, colors.category[idx % colors.category.length]);
    });
    return out;
  }, [summary.byCategory]);

  const debtAccounts = useMemo(
    () =>
      balances.filter(
        (b) => !b.archived && isDebtAccountKind(b.kind)
      ),
    [balances]
  );

  return (
    <ScreenScaffold
      title="Reports"
      subtitle="Monthly summary and debt"
      titleEntranceStyle={entranceStyles[0]}
    >
      <Animated.View style={entranceStyles[1]}>
        <MonthNavigator
          monthKey={monthKey}
          onPrev={() => setMonthKey((m) => addMonths(m, -1))}
          onNext={() => setMonthKey((m) => addMonths(m, 1))}
          canPrev={canPrev}
          canNext={canNext}
        />

        <View style={styles.section}>
          <View style={styles.metricRow}>
            <Text variant="body" color="text2">
              Spending (net of refunds)
            </Text>
            <Money
              minor={Math.abs(summary.spendingMinor)}
              tone={summary.spendingMinor < 0 ? 'positive' : 'neutral'}
              signed={summary.spendingMinor < 0}
              hideZeroFraction
            />
          </View>
          <Divider />
          <View style={styles.metricRow}>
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
          <View style={styles.metricRow}>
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
          <Text variant="caption" color="text3" style={styles.ruleHint}>
            Transfers, card payments, and pending entries are excluded. Refunds reduce their category in the refund month.
          </Text>
        </View>
      </Animated.View>

      <Animated.View style={[styles.section, entranceStyles[2]]}>
        <Text variant="heading" color="text1" style={styles.sectionHeading}>
          By category
        </Text>
        {summary.byCategory.length === 0 ? (
          <Text variant="body" color="text2" style={styles.emptyText}>
            No posted expenses or refunds in this month.
          </Text>
        ) : (
          summary.byCategory.map((item) => {
            const dotColor =
              categoriesByIdColor.get(item.categoryName) ?? colors.category[7];
            const isNetCredit = item.totalMinor < 0;
            return (
              <View key={item.categoryId ?? 'others'}>
                <View style={styles.metricRow}>
                  <View style={styles.catLeft}>
                    <View style={[styles.dot, { backgroundColor: dotColor }]} />
                    <Text variant="body" color="text1">
                      {item.categoryName}
                    </Text>
                  </View>
                  <Money
                    minor={Math.abs(item.totalMinor)}
                    tone={isNetCredit ? 'positive' : 'neutral'}
                    signed={isNetCredit}
                    hideZeroFraction
                  />
                </View>
                <Divider />
              </View>
            );
          })
        )}
      </Animated.View>

      {debtAccounts.length > 0 ? (
        <Animated.View style={[styles.section, entranceStyles[3]]}>
          <Text variant="heading" color="text1" style={styles.sectionHeading}>
            Cards &amp; loans
          </Text>
          {debtAccounts.map((acc) => (
            <View key={acc.accountId}>
              <View style={styles.metricRow}>
                <View>
                  <Text variant="body" color="text1">
                    {acc.name}
                  </Text>
                  <Text variant="caption" color="text2">
                    {formatAccountKindLabel(acc.kind)}
                  </Text>
                </View>
                <AccountBalanceValue
                  balanceMinor={acc.balanceMinor}
                  kind={acc.kind}
                  currency={acc.currency === 'USD' ? 'USD' : 'INR'}
                />
              </View>
              <Divider />
            </View>
          ))}
        </Animated.View>
      ) : null}
    </ScreenScaffold>
  );
}

const styles = StyleSheet.create({
  section: {
    marginTop: space.lg,
  },
  sectionHeading: {
    marginBottom: space.sm,
  },
  metricRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  catLeft: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: radius.pill,
    marginRight: space.md,
  },
  ruleHint: {
    marginTop: space.sm,
  },
  emptyText: {
    paddingVertical: space.md,
  },
});
