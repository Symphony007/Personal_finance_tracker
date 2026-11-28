import React from 'react';
import { View, StyleSheet } from 'react-native';
import { colors, space, gutter, componentSizes } from '../../../design/theme';
import { Sheet } from '../../../components/Sheet';
import { Text } from '../../../components/Text';
import { Button } from '../../../components/Button';
import { Money, MoneyTone } from '../../../components/Money';
import { Divider } from '../../../components/Divider';
import { Transaction, Category, Account } from '../../../domain/types';
import { formatFullDate } from '../../../utils/dates';

export interface EntrySheetProps {
  transaction: Transaction | null;
  categories: Category[];
  accounts: Account[];
  onClose: () => void;
  onEdit?: (transaction: Transaction) => void;
  onDelete?: (transaction: Transaction) => void;
}

export function EntrySheet({
  transaction,
  categories,
  accounts,
  onClose,
  onEdit,
  onDelete,
}: EntrySheetProps) {
  if (!transaction) {
    return null;
  }

  const isIncome = transaction.type === 'income';
  const isTransfer = transaction.type === 'transfer';

  let tone: MoneyTone = 'neutral';
  if (isIncome) {
    tone = 'positive';
  } else if (isTransfer) {
    tone = 'transfer';
  }

  const category = categories.find((c) => c.id === transaction.categoryId);
  const categoryName = category?.name ?? (isTransfer ? 'Transfer' : 'Others');

  const account = accounts.find((a) => a.id === transaction.accountId)?.name ?? 'Bank';
  const toAccount = transaction.toAccountId
    ? accounts.find((a) => a.id === transaction.toAccountId)?.name ?? 'Cash'
    : null;

  const noteTitle = transaction.note && transaction.note.trim().length > 0
    ? transaction.note
    : isTransfer
    ? 'Transfer'
    : 'No note';

  const fullDate = formatFullDate(transaction.occurredOn);

  return (
    <Sheet visible={true} onClose={onClose}>
      <View style={styles.content}>
        {/* Hero Amount */}
        <View style={styles.amountWrapper}>
          <Money
            minor={transaction.amountMinor}
            currency={transaction.currency}
            tone={tone}
            size="hero"
            signed={isIncome}
            hideZeroFraction={false}
          />
        </View>

        {/* Note / Title */}
        <Text
          variant="heading"
          color={transaction.note ? 'text1' : 'text2'}
          style={styles.noteHeading}
        >
          {noteTitle}
        </Text>

        <Divider style={styles.divider} />

        {/* Detail Rows */}
        <View style={styles.detailRow}>
          <Text variant="body" color="text1">
            Date
          </Text>
          <Text variant="body" color="text2">
            {fullDate}
          </Text>
        </View>
        <Divider />

        <View style={styles.detailRow}>
          <Text variant="body" color="text1">
            Account
          </Text>
          <Text variant="body" color="text2">
            {toAccount ? `${account} → ${toAccount}` : account}
          </Text>
        </View>
        <Divider />

        <View style={styles.detailRow}>
          <Text variant="body" color="text1">
            Method
          </Text>
          <Text variant="body" color="text2">
            {transaction.method.toUpperCase()}
          </Text>
        </View>
        <Divider />

        <View style={styles.detailRow}>
          <Text variant="body" color="text1">
            Category
          </Text>
          <Text variant="body" color="text2">
            {categoryName}
          </Text>
        </View>

        {/* Actions: Edit (secondary) and Delete (ghost with negative color) */}
        <View style={styles.actionsRow}>
          <Button
            label="Edit"
            variant="secondary"
            onPress={() => {
              onClose();
              onEdit?.(transaction);
            }}
            style={styles.editButton}
          />
          <Button
            label="Delete"
            variant="ghost"
            labelColor="negative"
            onPress={() => {
              onClose();
              onDelete?.(transaction);
            }}
            style={styles.deleteButton}
          />
        </View>
      </View>
    </Sheet>
  );
}

const styles = StyleSheet.create({
  content: {
    paddingHorizontal: gutter,
    paddingBottom: space.xl,
  },
  amountWrapper: {
    paddingTop: space.xs,
    paddingBottom: space.xs,
  },
  noteHeading: {
    marginTop: space.xs,
    marginBottom: space.sm,
  },
  divider: {
    marginVertical: space.sm,
  },
  detailRow: {
    minHeight: componentSizes.rowMinHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
  },
  actionsRow: {
    marginTop: space.xl,
    gap: space.sm,
  },
  editButton: {
    width: '100%',
  },
  deleteButton: {
    width: '100%',
  },
});
