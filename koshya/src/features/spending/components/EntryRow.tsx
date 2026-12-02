import React from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import { colors, space, radius, componentSizes } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Money, MoneyTone } from '../../../components/Money';
import { Divider } from '../../../components/Divider';
import { Transaction, Category, Account } from '../../../domain/types';
import { formatMoney } from '../../../utils/money';

export interface EntryRowProps {
  transaction: Transaction;
  categories: Category[];
  accounts: Account[];
  refundedMinor?: number;
  onPress: (transaction: Transaction) => void;
  onMarkPosted?: (transaction: Transaction) => void;
  isHighlighted?: boolean;
}

export const EntryRow = React.memo(function EntryRow({
  transaction,
  categories,
  accounts,
  refundedMinor = 0,
  onPress,
  onMarkPosted,
  isHighlighted = false,
}: EntryRowProps) {
  const isTransfer = transaction.type === 'transfer';
  const isIncome = transaction.type === 'income';
  const isRefund = transaction.type === 'refund';
  const isPending = transaction.status === 'pending';

  let title = transaction.note;
  let isNoNote = false;

  if (isTransfer) {
    title =
      transaction.note && transaction.note.trim().length > 0
        ? transaction.note
        : 'Transfer';
  } else if (isRefund && (!title || title.trim().length === 0)) {
    title = 'Refund';
  } else if (!title || title.trim().length === 0) {
    title = 'No note';
    isNoNote = true;
  }

  const fromAccName =
    accounts.find((a) => a.id === transaction.accountId)?.name ??
    transaction.method.toUpperCase();

  let subtitle = '';
  if (transaction.pendingCategorisation) {
    subtitle = 'Categorising...';
  } else if (isTransfer) {
    const toAccName = transaction.toAccountId
      ? accounts.find((a) => a.id === transaction.toAccountId)?.name ?? 'Account'
      : 'Account';
    subtitle = `${fromAccName} to ${toAccName}`;
  } else {
    const cat = categories.find((c) => c.id === transaction.categoryId);
    const catName = cat?.name ?? 'Others';
    subtitle = `${catName} • ${fromAccName}`;
  }

  let tone: MoneyTone = 'neutral';
  if (isIncome || isRefund) {
    tone = 'positive';
  } else if (isTransfer) {
    tone = 'transfer';
  }

  let dotColor: string = colors.category[7];
  if (transaction.pendingCategorisation || isTransfer) {
    dotColor = colors.text3;
  } else if (isRefund) {
    dotColor = colors.positive;
  } else if (transaction.categoryId) {
    const cat = categories.find((c) => c.id === transaction.categoryId);
    if (cat) {
      dotColor = colors.category[cat.colorIndex] ?? colors.category[7];
    }
  }

  const showRefundedLine = transaction.type === 'expense' && refundedMinor > 0;

  return (
    <View>
      <Pressable
        onPress={() => onPress(transaction)}
        accessibilityRole="button"
        accessibilityLabel={`${title}, ${subtitle}, ${transaction.amountMinor} paise`}
        style={({ pressed }) => [
          styles.rowContainer,
          isHighlighted && { backgroundColor: colors.surface2 },
          pressed && styles.pressed,
        ]}
      >
        <View style={styles.left}>
          <View style={[styles.dot, { backgroundColor: dotColor }]} />
          <View style={styles.textContainer}>
            <Text
              variant="body"
              color={isNoNote ? 'text2' : 'text1'}
              numberOfLines={1}
            >
              {title}
            </Text>
            <Text
              variant="caption"
              color="text2"
              numberOfLines={1}
              style={styles.subtitle}
            >
              {subtitle}
            </Text>
            {showRefundedLine ? (
              <Text variant="caption" color="positive" numberOfLines={1}>
                Refunded {formatMoney(refundedMinor, transaction.currency, false)}
              </Text>
            ) : null}
          </View>
        </View>

        <View style={styles.right}>
          <Money
            minor={transaction.amountMinor}
            currency={transaction.currency}
            tone={tone}
            size="body"
            signed={isIncome || isRefund}
            hideZeroFraction
          />
          {isPending && onMarkPosted ? (
            <Pressable
              onPress={(e) => {
                e.stopPropagation();
                onMarkPosted(transaction);
              }}
              style={({ pressed }) => [
                styles.markPostedPill,
                pressed && styles.markPostedPressed,
              ]}
              accessibilityRole="button"
              accessibilityLabel={`Mark ${title} as posted`}
            >
              <Text variant="caption" color="text1">
                Mark as posted
              </Text>
            </Pressable>
          ) : null}
        </View>
      </Pressable>
      <Divider />
    </View>
  );
});

const styles = StyleSheet.create({
  rowContainer: {
    minHeight: componentSizes.rowMinHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  pressed: {
    backgroundColor: colors.surface1,
  },
  left: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    marginRight: space.md,
  },
  dot: {
    width: componentSizes.rowDotSize,
    height: componentSizes.rowDotSize,
    borderRadius: componentSizes.rowDotSize / 2,
    marginRight: space.md,
  },
  textContainer: {
    flex: 1,
  },
  subtitle: {
    marginTop: space.xs,
  },
  right: {
    alignItems: 'flex-end',
    justifyContent: 'center',
    gap: space.xs,
  },
  markPostedPill: {
    paddingHorizontal: space.sm,
    paddingVertical: 3,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  markPostedPressed: {
    backgroundColor: colors.surface3,
  },
});
