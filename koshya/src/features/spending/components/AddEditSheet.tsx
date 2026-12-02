import React, { useState, useEffect, useMemo, useCallback } from 'react';
import {
  View,
  Pressable,
  ScrollView,
  StyleSheet,
  Keyboard,
} from 'react-native';
import Animated, {
  useAnimatedKeyboard,
  useAnimatedStyle,
  useSharedValue,
  withTiming,
  withSpring,
  useReducedMotion,
} from 'react-native-reanimated';
import {
  colors,
  space,
  gutter,
  radius,
  springSnappy,
} from '../../../design/theme';
import { Sheet } from '../../../components/Sheet';
import { Text } from '../../../components/Text';
import { Button } from '../../../components/Button';
import { Segmented } from '../../../components/Segmented';
import { TextField } from '../../../components/TextField';
import { Toggle } from '../../../components/Toggle';
import { Keypad } from '../../../components/Keypad';
import { CalendarPicker } from '../../../components/CalendarPicker';
import { Account, Transaction, TxType, Method } from '../../../domain/types';
import {
  todayLocal,
  formatDayLabel,
} from '../../../utils/dates';
import {
  appendKey,
  parseAmountToMinor,
  formatAmountInput,
} from '../../../utils/amount';
import { formatMoney } from '../../../utils/money';
import { notificationSuccess, selectionAsync } from '../../../utils/haptics';
import { getTransactionsRepository } from '../../../db/databaseService';
import { categorise } from '../../../ai/localCategoriser';
import { mockAiCategorise } from '../../../ai/mockAiCategoriser';
import { getSettings } from '../../../settings/settingsStore';

export interface AddEditSheetProps {
  visible: boolean;
  onClose: () => void;
  initialTransaction?: Transaction | null;
  currentMonthKey: string;
  onSaved: (tx: Transaction, isNew: boolean, message: string) => void;
}

type BottomMode = 'keypad' | 'date' | 'note';

function formatDateChipLabel(dateStr: string): string {
  const today = todayLocal();
  if (dateStr === today) return 'Today';
  const [y, m, d] = today.split('-').map(Number);
  const yest = new Date(y, m - 1, d - 1);
  const yestStr = `${yest.getFullYear()}-${String(yest.getMonth() + 1).padStart(
    2,
    '0'
  )}-${String(yest.getDate()).padStart(2, '0')}`;
  if (dateStr === yestStr) return 'Yesterday';
  return formatDayLabel(dateStr);
}

function typeLabel(t: TxType): string {
  switch (t) {
    case 'expense':
      return 'Expense';
    case 'income':
      return 'Income';
    case 'transfer':
      return 'Transfer';
    case 'refund':
      return 'Refund';
  }
}

function segmentToTxType(val: string): TxType {
  if (val === 'Income') return 'income';
  if (val === 'Transfer') return 'transfer';
  return 'expense';
}

export function AddEditSheet({
  visible,
  onClose,
  initialTransaction,
  onSaved,
}: AddEditSheetProps) {
  const isEdit = initialTransaction != null;
  const repo = getTransactionsRepository();

  const [accounts, setAccounts] = useState<Account[]>([]);
  const [type, setType] = useState<TxType>(initialTransaction?.type ?? 'expense');
  const [amountStr, setAmountStr] = useState<string>('');
  const [occurredOn, setOccurredOn] = useState<string>(todayLocal());
  const [accountId, setAccountId] = useState<string>('');
  const [toAccountId, setToAccountId] = useState<string>('');
  const [isPendingStatus, setIsPendingStatus] = useState<boolean>(false);
  const [note, setNote] = useState<string>('');
  const [bottomMode, setBottomMode] = useState<BottomMode>('keypad');
  const [formError, setFormError] = useState<string | null>(null);
  const [previewCategory, setPreviewCategory] = useState<string | null>(null);

  useEffect(() => {
    if (!visible) return;
    const active = repo.accounts();
    const all = repo.accounts({ includeArchived: true });
    // Keep editing account selectable even if archived after creation
    const pickerList =
      isEdit && initialTransaction
        ? all.filter(
            (a) =>
              !a.archived ||
              a.id === initialTransaction.accountId ||
              a.id === initialTransaction.toAccountId
          )
        : active;
    setAccounts(pickerList);

    if (initialTransaction) {
      setType(initialTransaction.type);
      const whole = Math.floor(initialTransaction.amountMinor / 100);
      const frac = initialTransaction.amountMinor % 100;
      setAmountStr(
        frac === 0
          ? String(whole)
          : `${whole}.${String(frac).padStart(2, '0')}`
      );
      setOccurredOn(initialTransaction.occurredOn);
      setAccountId(initialTransaction.accountId);
      setToAccountId(initialTransaction.toAccountId ?? '');
      setIsPendingStatus(initialTransaction.status === 'pending');
      setNote(initialTransaction.note ?? '');
    } else {
      const defaultAcc =
        active.find((a) => a.kind === 'bank') ??
        active.find((a) => a.kind === 'cash') ??
        active[0];
      const secondAcc =
        active.find((a) => a.id !== defaultAcc?.id) ?? defaultAcc;
      setType('expense');
      setAmountStr('');
      setOccurredOn(todayLocal());
      setAccountId(defaultAcc?.id ?? '');
      setToAccountId(secondAcc?.id ?? '');
      setIsPendingStatus(false);
      setNote('');
    }
    setFormError(null);
    setBottomMode('keypad');
  }, [visible, initialTransaction, isEdit, repo]);

  useEffect(() => {
    if (type === 'transfer' || type === 'refund') {
      setPreviewCategory(null);
      return;
    }
    const timer = setTimeout(() => {
      if (!note || note.trim().length === 0) {
        setPreviewCategory(null);
      } else {
        setPreviewCategory(categorise(note.trim(), type));
      }
    }, 250);
    return () => clearTimeout(timer);
  }, [note, type]);

  // Keyboard integration with UI thread useAnimatedKeyboard
  const keyboard = useAnimatedKeyboard();
  const keyboardPaddingStyle = useAnimatedStyle(() => {
    return {
      paddingBottom: keyboard.height.value,
    };
  });

  // Bottom slot transition animation (opacity + translateY)
  const slotOpacity = useSharedValue(1);
  const slotTranslateY = useSharedValue(0);
  const reducedMotion = useReducedMotion();

  const switchBottomMode = useCallback(
    (newMode: BottomMode) => {
      if (newMode === bottomMode) return;
      if (reducedMotion) {
        setBottomMode(newMode);
        return;
      }
      slotOpacity.value = withTiming(0, { duration: 80 }, () => {
        slotTranslateY.value = 8;
        slotOpacity.value = withTiming(1, { duration: 120 });
        slotTranslateY.value = withSpring(0, springSnappy);
      });
      setBottomMode(newMode);
    },
    [bottomMode, reducedMotion, slotOpacity, slotTranslateY]
  );

  const slotAnimatedStyle = useAnimatedStyle(() => {
    return {
      opacity: slotOpacity.value,
      transform: [{ translateY: slotTranslateY.value }],
    };
  });

  const handleKeypadKey = useCallback((key: string) => {
    setFormError(null);
    setAmountStr((prev) => appendKey(prev, key));
  }, []);

  const handleKeypadClear = useCallback(() => {
    setFormError(null);
    setAmountStr('');
  }, []);

  const handleAmountPress = useCallback(() => {
    Keyboard.dismiss();
    switchBottomMode('keypad');
  }, [switchBottomMode]);

  const handleNoteFocus = useCallback(() => {
    switchBottomMode('note');
  }, [switchBottomMode]);

  const handleNoteSubmit = useCallback(() => {
    Keyboard.dismiss();
    switchBottomMode('keypad');
  }, [switchBottomMode]);

  // When keyboard hides (via back button or done), automatically return to keypad mode
  useEffect(() => {
    const sub = Keyboard.addListener('keyboardDidHide', () => {
      setBottomMode((prev) => (prev === 'note' ? 'keypad' : prev));
    });
    return () => sub.remove();
  }, []);

  const handleSelectType = (label: string) => {
    const nextType = segmentToTxType(label);
    setType(nextType);
    setFormError(null);
    if (nextType === 'transfer') {
      const candidateTo =
        accounts.find((a) => a.id !== accountId)?.id ?? '';
      if (!toAccountId || toAccountId === accountId) {
        setToAccountId(candidateTo);
      }
    }
  };

  const amountMinor = useMemo(() => parseAmountToMinor(amountStr), [amountStr]);

  const transferError = useMemo(() => {
    if (type !== 'transfer') return null;
    if (accounts.length < 2) {
      return 'Add a second account on Home to record a transfer.';
    }
    if (!accountId || !toAccountId) {
      return 'Choose both From and To accounts.';
    }
    if (accountId === toAccountId) {
      return 'From and To accounts must be different.';
    }
    return null;
  }, [type, accounts.length, accountId, toAccountId]);

  const isSaveDisabled = amountMinor <= 0 || Boolean(transferError);

  const handleSave = () => {
    if (amountMinor <= 0) {
      setFormError('Enter an amount greater than 0.');
      return;
    }
    if (transferError) {
      setFormError(transferError);
      return;
    }
    Keyboard.dismiss();
    setFormError(null);

    const trimmedNote = note.trim().length > 0 ? note.trim() : null;
    const selectedAcc =
      accounts.find((a) => a.id === accountId) ??
      repo.ensureAccount?.('cash', 'Cash');
    if (!selectedAcc) {
      setFormError('Select a valid account.');
      return;
    }
    const derivedMethod: Method =
      selectedAcc.kind === 'cash' ? 'cash' : 'upi';
    const nextStatus = isPendingStatus ? 'pending' : 'posted';

    // Transfers carry no category; refunds keep original/inherited category
    let categoryId: string | null = null;
    let categoryName = 'Others';
    let categorySource: 'user' | 'rule' | 'ai' | 'default' = 'default';
    let pendingCategorisation = false;

    if (type === 'refund' && initialTransaction) {
      categoryId = initialTransaction.categoryId;
      categorySource = initialTransaction.categorySource ?? 'user';
    } else if (type === 'expense' || type === 'income') {
      const settings = getSettings();
      if (trimmedNote) {
        const ruleMatch = categorise(trimmedNote, type);
        if (ruleMatch) {
          const cat = repo.ensureCategory(ruleMatch);
          categoryId = cat.id;
          categoryName = cat.name;
          categorySource = 'rule';
        } else if (settings.aiCategorisation) {
          categoryId = null;
          categorySource = 'default';
          pendingCategorisation = true;
        }
      }
    }

    let savedTx: Transaction;
    try {
      if (isEdit && initialTransaction) {
        const updated = repo.update(initialTransaction.id, {
          type,
          status: nextStatus,
          amountMinor,
          occurredOn,
          accountId: selectedAcc.id,
          toAccountId: type === 'transfer' ? toAccountId : undefined,
          categoryId: type === 'transfer' ? null : categoryId,
          refundOfId:
            type === 'refund' ? initialTransaction.refundOfId ?? null : null,
          note: trimmedNote,
          method: derivedMethod,
          categorySource,
          pendingCategorisation,
        });
        savedTx = updated ?? initialTransaction;
      } else {
        savedTx = repo.create({
          type,
          status: nextStatus,
          amountMinor,
          currency: selectedAcc.currency ?? 'INR',
          occurredOn,
          accountId: selectedAcc.id,
          toAccountId: type === 'transfer' ? toAccountId : undefined,
          categoryId: type === 'transfer' ? null : categoryId,
          note: trimmedNote,
          method: derivedMethod,
          categorySource,
          pendingCategorisation,
        });
      }
    } catch (err) {
      setFormError(
        err instanceof Error ? err.message : 'Could not save entry.'
      );
      return;
    }

    notificationSuccess();

    let toastMessage = 'Entry updated';
    if (!isEdit) {
      const formattedAmount = formatMoney(amountMinor, 'INR', false);
      if (isPendingStatus) {
        toastMessage = `Added ${formattedAmount} to Upcoming`;
      } else if (type === 'transfer') {
        const toName =
          accounts.find((a) => a.id === toAccountId)?.name ?? 'Account';
        toastMessage = `Transferred ${formattedAmount} to ${toName}`;
      } else if (pendingCategorisation) {
        toastMessage = `Saved ${formattedAmount}`;
      } else {
        toastMessage = `Saved ${formattedAmount} to ${categoryName}`;
      }
    }

    onClose();
    onSaved(savedTx, !isEdit, toastMessage);

    if (pendingCategorisation && trimmedNote) {
      (async () => {
        try {
          const aiResult = await mockAiCategorise(trimmedNote);
          if (aiResult) {
            const aiCat = repo.ensureCategory(aiResult);
            repo.update(savedTx.id, {
              categoryId: aiCat.id,
              categorySource: 'ai',
              pendingCategorisation: false,
            });
          } else {
            repo.update(savedTx.id, { pendingCategorisation: false });
          }
        } catch (err) {
          console.warn('[AddEditSheet] AI categorisation error:', err);
          repo.update(savedTx.id, { pendingCategorisation: false });
        }
      })();
    }
  };

  const settings = getSettings();
  let previewText: string | null = null;
  let previewDotColor: string | null = null;
  if (type !== 'transfer' && type !== 'refund' && note.trim().length > 0) {
    if (previewCategory) {
      previewText = `Category: ${previewCategory}`;
      const matched = repo
        .categories()
        .find((c) => c.name.toLowerCase() === previewCategory.toLowerCase());
      previewDotColor = matched
        ? colors.category[matched.colorIndex]
        : colors.category[0];
    } else if (settings.aiCategorisation) {
      previewText = 'No match yet. Koshya will suggest one.';
      previewDotColor = colors.text3;
    } else {
      previewText = 'No match yet. It will go to Others.';
      previewDotColor = colors.text3;
    }
  }

  const displayedError = formError ?? transferError;

  return (
    <Sheet
      visible={visible}
      onClose={onClose}
      maxHeightRatio={0.96}
      disableStagger={true}
      contentStyle={styles.sheetContent}
    >
      <Animated.View style={[styles.mainWrapper, keyboardPaddingStyle]}>
        {/* 1. Header: Segmented Expense | Income | Transfer, or Edit badge */}
        <View style={styles.headerRow}>
          {isEdit ? (
            <View style={styles.editHeaderContainer}>
              <Text variant="heading" color="text1">
                Edit entry
              </Text>
              <View style={styles.editTypeBadge}>
                <Text variant="caption" color="text2">
                  {typeLabel(type)}
                </Text>
              </View>
            </View>
          ) : (
            <Segmented
              options={['Expense', 'Income', 'Transfer']}
              value={typeLabel(type)}
              onChange={handleSelectType}
            />
          )}
        </View>

        {/* 2. Amount Display */}
        <Pressable
          onPress={handleAmountPress}
          style={styles.amountContainer}
          accessibilityRole="button"
          accessibilityLabel={`Amount ${amountStr || 'zero'} rupees. Tap to edit.`}
        >
          <Text
            variant="hero"
            color={
              amountStr
                ? type === 'income' || type === 'refund'
                  ? 'positive'
                  : type === 'transfer'
                  ? 'text2'
                  : 'text1'
                : 'text3'
            }
            tabular
          >
            ₹{formatAmountInput(amountStr)}
          </Text>
        </Pressable>

        {/* 3. Date chip & Pending toggle row */}
        <View style={styles.chipsRow}>
          <Pressable
            onPress={() => {
              selectionAsync();
              Keyboard.dismiss();
              switchBottomMode(bottomMode === 'date' ? 'keypad' : 'date');
            }}
            style={[
              styles.dateChip,
              bottomMode === 'date' && styles.dateChipActive,
            ]}
            accessibilityRole="button"
            accessibilityLabel={`Date: ${formatDateChipLabel(occurredOn)}`}
          >
            <Text
              variant="label"
              color={bottomMode === 'date' ? 'text1' : 'text2'}
            >
              {formatDateChipLabel(occurredOn)}
            </Text>
          </Pressable>

          <View style={styles.pendingToggleRow}>
            <Text variant="caption" color="text2">
              Pending
            </Text>
            <Toggle
              value={isPendingStatus}
              onValueChange={setIsPendingStatus}
              accessibilityLabel="Mark as pending upcoming entry"
            />
          </View>
        </View>

        {/* 4. Account Pickers (From & To for Transfer, single Account otherwise) */}
        {type === 'transfer' ? (
          <View style={styles.transferPickers}>
            <View style={styles.pickerLine}>
              <Text variant="caption" color="text2" style={styles.pickerLabel}>
                From
              </Text>
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={styles.accountChipsScroll}
              >
                {accounts.map((acc) => {
                  const selected = acc.id === accountId;
                  return (
                    <Pressable
                      key={`from-${acc.id}`}
                      onPress={() => {
                        selectionAsync();
                        setAccountId(acc.id);
                        setFormError(null);
                      }}
                      style={[
                        styles.accountChip,
                        selected && styles.accountChipSelected,
                      ]}
                      accessibilityRole="button"
                      accessibilityState={{ selected }}
                    >
                      <Text
                        variant="caption"
                        color={selected ? 'text1' : 'text2'}
                      >
                        {acc.name}
                      </Text>
                    </Pressable>
                  );
                })}
              </ScrollView>
            </View>

            <View style={styles.pickerLine}>
              <Text variant="caption" color="text2" style={styles.pickerLabel}>
                To
              </Text>
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={styles.accountChipsScroll}
              >
                {accounts.map((acc) => {
                  const selected = acc.id === toAccountId;
                  return (
                    <Pressable
                      key={`to-${acc.id}`}
                      onPress={() => {
                        selectionAsync();
                        setToAccountId(acc.id);
                        setFormError(null);
                      }}
                      style={[
                        styles.accountChip,
                        selected && styles.accountChipSelected,
                      ]}
                      accessibilityRole="button"
                      accessibilityState={{ selected }}
                    >
                      <Text
                        variant="caption"
                        color={selected ? 'text1' : 'text2'}
                      >
                        {acc.name}
                      </Text>
                    </Pressable>
                  );
                })}
              </ScrollView>
            </View>
          </View>
        ) : (
          <View style={styles.pickerLine}>
            <Text variant="caption" color="text2" style={styles.pickerLabel}>
              Account
            </Text>
            <ScrollView
              horizontal
              showsHorizontalScrollIndicator={false}
              contentContainerStyle={styles.accountChipsScroll}
            >
              {accounts.map((acc) => {
                const selected = acc.id === accountId;
                return (
                  <Pressable
                    key={acc.id}
                    onPress={() => {
                      selectionAsync();
                      setAccountId(acc.id);
                      setFormError(null);
                    }}
                    style={[
                      styles.accountChip,
                      selected && styles.accountChipSelected,
                    ]}
                    accessibilityRole="button"
                    accessibilityState={{ selected }}
                  >
                    <Text
                      variant="caption"
                      color={selected ? 'text1' : 'text2'}
                    >
                      {acc.name}
                    </Text>
                  </Pressable>
                );
              })}
            </ScrollView>
          </View>
        )}

        {/* 5. Note Field & Live Categorisation Preview (no category for transfers) */}
        <View style={styles.noteContainer}>
          <TextField
            label={type === 'transfer' ? 'Transfer note' : 'What was it for?'}
            placeholder={
              type === 'transfer' ? 'Optional note (no category)' : 'Add a note'
            }
            value={note}
            onChangeText={setNote}
            maxLength={80}
            returnKeyType="done"
            onSubmitEditing={handleNoteSubmit}
            onFocus={handleNoteFocus}
            style={styles.textField}
          />
          {previewText ? (
            <View style={styles.previewRow}>
              {previewDotColor ? (
                <View
                  style={[styles.previewDot, { backgroundColor: previewDotColor }]}
                />
              ) : null}
              <Text variant="caption" color="text2">
                {previewText}
              </Text>
            </View>
          ) : null}
          {displayedError ? (
            <Text variant="caption" color="negative" style={styles.errorText}>
              {displayedError}
            </Text>
          ) : null}
        </View>

        {/* 6. Save Button */}
        <View style={styles.saveButtonWrapper}>
          <Button
            label={isEdit ? 'Save changes' : 'Save'}
            variant="primary"
            disabled={isSaveDisabled}
            onPress={handleSave}
          />
        </View>

        {/* 7. Bottom Area Slot: Keypad / Calendar / collapsed when keyboard open */}
        <Animated.View
          style={[
            styles.bottomSlot,
            bottomMode === 'note' && styles.bottomSlotCollapsed,
            slotAnimatedStyle,
          ]}
        >
          {bottomMode === 'keypad' && (
            <Keypad
              onKey={handleKeypadKey}
              onClear={handleKeypadClear}
              cellHeight={type === 'transfer' ? 40 : 42}
            />
          )}
          {bottomMode === 'date' && (
            <CalendarPicker
              selectedDate={occurredOn}
              onSelectDate={(newDate) => {
                setOccurredOn(newDate);
                switchBottomMode('keypad');
              }}
            />
          )}
        </Animated.View>
      </Animated.View>
    </Sheet>
  );
}

const styles = StyleSheet.create({
  sheetContent: {
    paddingHorizontal: gutter,
    paddingTop: space.xs,
    paddingBottom: space.xs,
  },
  mainWrapper: {
    width: '100%',
  },
  headerRow: {
    marginBottom: space.xs,
  },
  editHeaderContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.xs,
  },
  editTypeBadge: {
    paddingHorizontal: space.sm,
    paddingVertical: 2,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  amountContainer: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 2,
    minHeight: 44,
  },
  chipsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginVertical: space.xs,
  },
  dateChip: {
    paddingHorizontal: space.md,
    paddingVertical: space.xs,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  dateChipActive: {
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.text1,
  },
  pendingToggleRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.sm,
  },
  transferPickers: {
    gap: space.xs,
    marginBottom: space.xs,
  },
  pickerLine: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 2,
  },
  pickerLabel: {
    width: 56,
  },
  accountChipsScroll: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.xs,
    paddingVertical: 2,
  },
  accountChip: {
    paddingHorizontal: space.sm,
    paddingVertical: 4,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  accountChipSelected: {
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.text1,
  },
  noteContainer: {
    marginVertical: 2,
  },
  textField: {
    marginBottom: 2,
  },
  previewRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.xs,
    marginTop: 2,
    paddingLeft: space.xs,
  },
  previewDot: {
    width: 6,
    height: 6,
    borderRadius: radius.pill,
  },
  errorText: {
    marginTop: 4,
    paddingLeft: space.xs,
  },
  saveButtonWrapper: {
    marginVertical: space.xs,
  },
  bottomSlot: {
    width: '100%',
    minHeight: 168,
  },
  bottomSlotCollapsed: {
    minHeight: 0,
    height: 0,
    overflow: 'hidden',
  },
});
