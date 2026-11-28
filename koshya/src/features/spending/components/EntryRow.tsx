import React from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import { colors, space, componentSizes } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Money, MoneyTone } from '../../../components/Money';
import { Divider } from '../../../components/Divider';
import { Transaction, Category, Account } from '../../../domain/types';

export interface EntryRowProps {
  transaction: Transaction;
  categories: Category[];
  accounts: Account[];
  onPress: (transaction: Transaction) => void;
  isHighlighted?: boolean;
}

export const EntryRow = React.memo(function EntryRow({
  transaction,
  categories,
  accounts,
  onPress,
  isHighlighted = false,
}: EntryRowProps) {
  const isTransfer = transaction.type === 'transfer';
  const isIncome = transaction.type === 'income';

  // Title formatting:
  // Note if present; if empty/null, "No note" in text2; for transfer: "Transfer"
  let title = transaction.note;
  let isNoNote = false;

  if (isTransfer) {
    title = 'Transfer';
  } else if (!title || title.trim().length === 0) {
    title = 'No note';
    isNoNote = true;
  }

  // Subtitle formatting:
  // While pending: "Categorising..."
  // For transfer: "Bank to Cash" style
  // For expense/income: "{Category name or Others} • {UPI or Cash}"
  let subtitle = '';
  if (transaction.pendingCategorisation) {
    subtitle = 'Categorising...';
  } else if (isTransfer) {
    const fromAcc = accounts.find((a) => a.id === transaction.accountId)?.name ?? 'Bank';
    const toAcc = accounts.find((a) => a.id === transaction.toAccountId)?.name ?? 'Cash';
    subtitle = `${fromAcc} to ${toAcc}`;
  } else {
    const cat = categories.find((c) => c.id === transaction.categoryId);
    const catName = cat?.name ?? 'Others';
    const methodStr = transaction.method.toUpperCase();
    subtitle = `${catName} • ${methodStr}`;
  }

  // Amount tone per rule A3:
  // neutral (text1) for expense
  // positive (+, Sage) for income
  // transfer (text2) for transfer
  let tone: MoneyTone = 'neutral';
  if (isIncome) {
    tone = 'positive';
  } else if (isTransfer) {
    tone = 'transfer';
  }

  // Leading dot color:
  // While pending: neutral dot (text3)
  // Category color; text3 for transfers; Others uses category[7]
  let dotColor: string = colors.category[7];
  if (transaction.pendingCategorisation) {
    dotColor = colors.text3;
  } else if (isTransfer) {
    dotColor = colors.text3;
  } else if (transaction.categoryId) {
    const cat = categories.find((c) => c.id === transaction.categoryId);
    if (cat) {
      dotColor = colors.category[cat.colorIndex] ?? colors.category[7];
    }
  }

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
            <Text variant="caption" color="text2" numberOfLines={1} style={styles.subtitle}>
              {subtitle}
            </Text>
          </View>
        </View>

        <View style={styles.right}>
          <Money
            minor={transaction.amountMinor}
            currency={transaction.currency}
            tone={tone}
            size="body"
            signed={isIncome}
            hideZeroFraction
          />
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
  },
});
