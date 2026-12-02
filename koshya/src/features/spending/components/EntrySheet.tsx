import React, { useRef, useState, useEffect, useMemo } from 'react';
import { View, Pressable, ScrollView, StyleSheet } from 'react-native';
import { colors, space, gutter, radius, componentSizes } from '../../../design/theme';
import { Sheet } from '../../../components/Sheet';
import { Text } from '../../../components/Text';
import { Button } from '../../../components/Button';
import { Money, MoneyTone } from '../../../components/Money';
import { Divider } from '../../../components/Divider';
import { Keypad } from '../../../components/Keypad';
import { CalendarPicker } from '../../../components/CalendarPicker';
import { Transaction, Category, Account } from '../../../domain/types';
import { formatFullDate, formatDayLabel, todayLocal } from '../../../utils/dates';
import { appendKey, formatAmountInput, parseAmountToMinor } from '../../../utils/amount';
import { formatMoney } from '../../../utils/money';
import { getTransactionsRepository } from '../../../db/databaseService';
import { notificationSuccess, selectionAsync } from '../../../utils/haptics';

export interface EntrySheetProps {
  visible?: boolean;
  transaction: Transaction | null;
  categories: Category[];
  accounts: Account[];
  refundedByExpenseId?: Record<string, number>;
  onClose: () => void;
  onEdit?: (transaction: Transaction) => void;
  onDelete?: (transaction: Transaction) => void;
  onMarkPosted?: (transaction: Transaction) => void;
  onRefundCreated?: (refundTx: Transaction, originalTx: Transaction) => void;
}

export function EntrySheet({
  visible = true,
  transaction,
  categories,
  accounts,
  refundedByExpenseId = {},
  onClose,
  onEdit,
  onDelete,
  onMarkPosted,
  onRefundCreated,
}: EntrySheetProps) {
  const lastTxRef = useRef<Transaction | null>(null);
  if (transaction) {
    lastTxRef.current = transaction;
  }
  const currentTx = transaction ?? lastTxRef.current;

  const [refundMode, setRefundMode] = useState(false);
  const [refundAmountStr, setRefundAmountStr] = useState('');
  const [refundAccountId, setRefundAccountId] = useState('');
  const [refundDate, setRefundDate] = useState(todayLocal());
  const [showRefundDate, setShowRefundDate] = useState(false);
  const [refundError, setRefundError] = useState<string | null>(null);

  const isVisible = visible && transaction !== null;

  const alreadyRefundedMinor = currentTx
    ? refundedByExpenseId[currentTx.id] ?? 0
    : 0;
  const remainingRefundableMinor = currentTx
    ? Math.max(0, currentTx.amountMinor - alreadyRefundedMinor)
    : 0;

  useEffect(() => {
    if (!isVisible) {
      setRefundMode(false);
      setRefundError(null);
      setShowRefundDate(false);
      return;
    }
    if (transaction) {
      setRefundMode(false);
      setRefundError(null);
      setShowRefundDate(false);
      setRefundAccountId(transaction.accountId);
      setRefundDate(todayLocal());
      const rem = Math.max(
        0,
        transaction.amountMinor - (refundedByExpenseId[transaction.id] ?? 0)
      );
      const whole = Math.floor(rem / 100);
      const frac = rem % 100;
      setRefundAmountStr(
        frac === 0 ? String(whole) : `${whole}.${String(frac).padStart(2, '0')}`
      );
    }
  }, [isVisible, transaction, refundedByExpenseId]);

  const activeAccounts = useMemo(
    () => accounts.filter((a) => !a.archived),
    [accounts]
  );

  const parsedRefundMinor = useMemo(
    () => parseAmountToMinor(refundAmountStr),
    [refundAmountStr]
  );

  if (!currentTx) {
    return null;
  }

  const isIncome = currentTx.type === 'income';
  const isTransfer = currentTx.type === 'transfer';
  const isRefund = currentTx.type === 'refund';
  const isExpense = currentTx.type === 'expense';
  const isPending = currentTx.status === 'pending';

  let tone: MoneyTone = 'neutral';
  if (isIncome || isRefund) {
    tone = 'positive';
  } else if (isTransfer) {
    tone = 'transfer';
  }

  const category = categories.find((c) => c.id === currentTx.categoryId);
  const categoryName = category?.name ?? (isTransfer ? 'Transfer' : 'Others');

  const account = accounts.find((a) => a.id === currentTx.accountId)?.name ?? 'Account';
  const toAccount = currentTx.toAccountId
    ? accounts.find((a) => a.id === currentTx.toAccountId)?.name ?? 'Account'
    : null;

  const noteTitle =
    currentTx.note && currentTx.note.trim().length > 0
      ? currentTx.note
      : isTransfer
      ? 'Transfer'
      : isRefund
      ? 'Refund'
      : 'No note';

  const fullDate = formatFullDate(currentTx.occurredOn);

  const refundOverLimitError =
    refundMode && parsedRefundMinor > remainingRefundableMinor
      ? `Cannot exceed remaining expense (${formatMoney(
          remainingRefundableMinor,
          currentTx.currency,
          false
        )}).`
      : null;

  const handleConfirmRefund = () => {
    if (parsedRefundMinor <= 0) {
      setRefundError('Enter a refund amount greater than 0.');
      return;
    }
    if (parsedRefundMinor > remainingRefundableMinor) {
      setRefundError(
        `Cannot exceed remaining amount (${formatMoney(
          remainingRefundableMinor,
          currentTx.currency,
          false
        )}).`
      );
      return;
    }
    setRefundError(null);

    try {
      const repo = getTransactionsRepository();
      const targetAcc =
        accounts.find((a) => a.id === refundAccountId) ??
        activeAccounts[0] ??
        accounts[0];
      if (!targetAcc) {
        setRefundError('No account available for refund.');
        return;
      }

      const saved = repo.create({
        type: 'refund',
        status: 'posted',
        amountMinor: parsedRefundMinor,
        currency: currentTx.currency,
        occurredOn: refundDate,
        accountId: targetAcc.id,
        categoryId: currentTx.categoryId,
        refundOfId: currentTx.id,
        note: currentTx.note ? `Refund: ${currentTx.note}` : 'Refund',
        method: targetAcc.kind === 'cash' ? 'cash' : 'upi',
        categorySource: currentTx.categorySource ?? 'user',
      });

      notificationSuccess();
      onClose();
      onRefundCreated?.(saved, currentTx);
    } catch (err) {
      setRefundError(
        err instanceof Error ? err.message : 'Could not record refund.'
      );
    }
  };

  return (
    <Sheet
      visible={isVisible}
      onClose={onClose}
      maxHeightRatio={0.94}
      disableStagger={refundMode}
    >
      {refundMode ? (
        <View style={styles.content}>
          <View style={styles.refundHeader}>
            <Text variant="heading" color="text1">
              Refund expense
            </Text>
            <Button
              label="Back"
              variant="ghost"
              onPress={() => {
                setRefundMode(false);
                setRefundError(null);
              }}
            />
          </View>

          <Text variant="caption" color="text2" numberOfLines={1}>
            Original: {noteTitle} ({formatMoney(currentTx.amountMinor, currentTx.currency, false)}
            {alreadyRefundedMinor > 0
              ? `, ${formatMoney(remainingRefundableMinor, currentTx.currency, false)} left`
              : ''}
            )
          </Text>

          <View style={styles.refundAmountWrap}>
            <Text variant="hero" color="positive" tabular>
              ₹{formatAmountInput(refundAmountStr)}
            </Text>
          </View>

          <View style={styles.refundChipsRow}>
            <Pressable
              onPress={() => {
                selectionAsync();
                setShowRefundDate((v) => !v);
              }}
              style={[
                styles.chip,
                showRefundDate && styles.chipSelected,
              ]}
              accessibilityRole="button"
            >
              <Text variant="label" color="text1">
                {refundDate === todayLocal() ? 'Today' : formatDayLabel(refundDate)}
              </Text>
            </Pressable>
            <Text variant="caption" color="text2">
              Reduces {categoryName} in refund month
            </Text>
          </View>

          <ScrollView
            horizontal
            showsHorizontalScrollIndicator={false}
            contentContainerStyle={styles.accountChipsScroll}
          >
            {(activeAccounts.length > 0 ? activeAccounts : accounts).map((acc) => {
              const selected = acc.id === refundAccountId;
              return (
                <Pressable
                  key={acc.id}
                  onPress={() => {
                    selectionAsync();
                    setRefundAccountId(acc.id);
                    setRefundError(null);
                  }}
                  style={[styles.chip, selected && styles.chipSelected]}
                  accessibilityRole="button"
                  accessibilityState={{ selected }}
                >
                  <Text variant="caption" color={selected ? 'text1' : 'text2'}>
                    {acc.name}
                  </Text>
                </Pressable>
              );
            })}
          </ScrollView>

          {refundError || refundOverLimitError ? (
            <Text variant="caption" color="negative" style={styles.refundError}>
              {refundError ?? refundOverLimitError}
            </Text>
          ) : null}

          <Button
            label="Confirm refund"
            variant="primary"
            disabled={
              parsedRefundMinor <= 0 ||
              parsedRefundMinor > remainingRefundableMinor
            }
            onPress={handleConfirmRefund}
            style={styles.confirmRefundBtn}
          />

          {showRefundDate ? (
            <CalendarPicker
              selectedDate={refundDate}
              onSelectDate={(d) => {
                setRefundDate(d);
                setShowRefundDate(false);
              }}
            />
          ) : (
            <Keypad
              onKey={(k) => {
                setRefundError(null);
                setRefundAmountStr((prev) => appendKey(prev, k));
              }}
              onClear={() => {
                setRefundError(null);
                setRefundAmountStr('');
              }}
              cellHeight={42}
            />
          )}
        </View>
      ) : (
        <View style={styles.content}>
          {/* Hero Amount */}
          <View style={styles.amountWrapper}>
            <Money
              minor={currentTx.amountMinor}
              currency={currentTx.currency}
              tone={tone}
              size="hero"
              signed={isIncome || isRefund}
              hideZeroFraction={false}
            />
          </View>

          {/* Note / Title */}
          <Text
            variant="heading"
            color={currentTx.note ? 'text1' : 'text2'}
            style={styles.noteHeading}
          >
            {noteTitle}
          </Text>

          <Divider style={styles.divider} />

          {/* Detail Rows */}
          {isPending ? (
            <>
              <View style={styles.detailRow}>
                <Text variant="body" color="text1">
                  Status
                </Text>
                <Text variant="body" color="accent">
                  Upcoming (Pending)
                </Text>
              </View>
              <Divider />
            </>
          ) : null}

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

          {!isTransfer ? (
            <>
              <View style={styles.detailRow}>
                <Text variant="body" color="text1">
                  Category
                </Text>
                <Text variant="body" color="text2">
                  {categoryName}
                </Text>
              </View>
            </>
          ) : null}

          {isExpense && alreadyRefundedMinor > 0 ? (
            <>
              <Divider />
              <View style={styles.detailRow}>
                <Text variant="body" color="text1">
                  Refunded
                </Text>
                <Money
                  minor={alreadyRefundedMinor}
                  currency={currentTx.currency}
                  tone="positive"
                  size="body"
                  hideZeroFraction={false}
                />
              </View>
            </>
          ) : null}

          {/* Actions */}
          <View style={styles.actionsRow}>
            {isPending && onMarkPosted ? (
              <Button
                label="Mark as posted"
                variant="primary"
                onPress={() => {
                  onClose();
                  onMarkPosted(currentTx);
                }}
              />
            ) : null}

            {isExpense && remainingRefundableMinor > 0 ? (
              <Button
                label="Refund this"
                variant="secondary"
                onPress={() => {
                  selectionAsync();
                  setRefundMode(true);
                }}
                style={styles.fullButton}
              />
            ) : null}

            <Button
              label="Edit"
              variant="secondary"
              onPress={() => {
                onClose();
                onEdit?.(currentTx);
              }}
              style={styles.fullButton}
            />
            <Button
              label="Delete"
              variant="ghost"
              labelColor="negative"
              onPress={() => {
                onClose();
                onDelete?.(currentTx);
              }}
              style={styles.fullButton}
            />
          </View>
        </View>
      )}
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
    marginTop: space.lg,
    gap: space.sm,
  },
  fullButton: {
    width: '100%',
  },
  refundHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: space.xs,
  },
  refundAmountWrap: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: space.xs,
  },
  refundChipsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: space.xs,
  },
  accountChipsScroll: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.xs,
    paddingVertical: space.xs,
    marginBottom: space.xs,
  },
  chip: {
    paddingHorizontal: space.md,
    paddingVertical: space.xs,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  chipSelected: {
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.text1,
  },
  refundError: {
    marginBottom: space.xs,
  },
  confirmRefundBtn: {
    marginBottom: space.xs,
  },
});
