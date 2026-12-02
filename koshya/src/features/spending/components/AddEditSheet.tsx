import React, { useState, useEffect, useMemo, useRef, useCallback } from 'react';
import {
  View,
  Pressable,
  StyleSheet,
  Keyboard,
  Platform,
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
  componentSizes,
  springSnappy,
  springSoft,
} from '../../../design/theme';
import { Sheet } from '../../../components/Sheet';
import { Text } from '../../../components/Text';
import { Button } from '../../../components/Button';
import { Segmented } from '../../../components/Segmented';
import { TextField } from '../../../components/TextField';
import { Keypad } from '../../../components/Keypad';
import { CalendarPicker } from '../../../components/CalendarPicker';
import { Transaction, TxType, Method } from '../../../domain/types';
import {
  todayLocal,
  monthKeyOf,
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
  const yestStr = `${yest.getFullYear()}-${String(yest.getMonth() + 1).padStart(2, '0')}-${String(yest.getDate()).padStart(2, '0')}`;
  if (dateStr === yestStr) return 'Yesterday';
  return formatDayLabel(dateStr);
}

export function AddEditSheet({
  visible,
  onClose,
  initialTransaction,
  currentMonthKey,
  onSaved,
}: AddEditSheetProps) {
  const isEdit = initialTransaction != null;

  // Form state
  const [type, setType] = useState<TxType>(initialTransaction?.type ?? 'expense');
  const [amountStr, setAmountStr] = useState<string>(() => {
    if (initialTransaction) {
      const major = initialTransaction.amountMinor / 100;
      return major % 1 === 0 ? String(major) : major.toFixed(2);
    }
    return '';
  });
  const [occurredOn, setOccurredOn] = useState<string>(
    initialTransaction?.occurredOn ?? todayLocal()
  );
  const [method, setMethod] = useState<Method>(initialTransaction?.method ?? 'upi');
  const [note, setNote] = useState<string>(initialTransaction?.note ?? '');
  const [bottomMode, setBottomMode] = useState<BottomMode>('keypad');

  // Live preview for rule categoriser (debounced ~250ms)
  const [previewCategory, setPreviewCategory] = useState<string | null>(null);

  useEffect(() => {
    if (!visible) return;
    if (initialTransaction) {
      setType(initialTransaction.type);
      const whole = Math.floor(initialTransaction.amountMinor / 100);
      const frac = initialTransaction.amountMinor % 100;
      setAmountStr(frac === 0 ? String(whole) : `${whole}.${String(frac).padStart(2, '0')}`);
      setOccurredOn(initialTransaction.occurredOn);
      setMethod(initialTransaction.method);
      setNote(initialTransaction.note ?? '');
    } else {
      setType('expense');
      setAmountStr('');
      setOccurredOn(todayLocal());
      setMethod('upi');
      setNote('');
    }
    setBottomMode('keypad');
  }, [visible, initialTransaction]);

  useEffect(() => {
    const timer = setTimeout(() => {
      if (!note || note.trim().length === 0) {
        setPreviewCategory(null);
      } else {
        const match = categorise(note.trim(), type);
        setPreviewCategory(match);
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
    setAmountStr((prev) => appendKey(prev, key));
  }, []);

  const handleKeypadClear = useCallback(() => {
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

  const amountMinor = useMemo(() => parseAmountToMinor(amountStr), [amountStr]);
  const isSaveDisabled = amountMinor <= 0;

  // Save handler
  const handleSave = async () => {
    if (isSaveDisabled) return;
    Keyboard.dismiss();

    const trimmedNote = note.trim().length > 0 ? note.trim() : null;
    const repo = getTransactionsRepository();
    const targetAccount =
      method === 'upi'
        ? repo.ensureAccount('bank', 'Bank and UPI')
        : repo.ensureAccount('cash', 'Cash');
    const accountId = targetAccount.id;
    const settings = getSettings();

    // Categorisation pipeline
    let categoryId: string | null = null;
    let categoryName: string = 'Others';
    let categorySource: 'user' | 'rule' | 'ai' | 'default' = 'default';
    let isPending = false;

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
        isPending = true;
      } else {
        categoryId = null;
        categoryName = 'Others';
        categorySource = 'default';
      }
    } else {
      categoryId = null;
      categoryName = 'Others';
      categorySource = 'default';
    }

    let savedTx: Transaction;

    if (isEdit && initialTransaction) {
      const updated = repo.update(initialTransaction.id, {
        type,
        amountMinor,
        occurredOn,
        accountId,
        categoryId,
        note: trimmedNote,
        method,
        categorySource,
        pendingCategorisation: isPending,
      });
      savedTx = updated ?? initialTransaction;
    } else {
      savedTx = repo.create({
        type,
        amountMinor,
        currency: 'INR',
        occurredOn,
        accountId,
        categoryId,
        note: trimmedNote,
        method,
        categorySource,
        pendingCategorisation: isPending,
      });
    }

    // Success haptic
    notificationSuccess();

    // Construct toast message
    let toastMessage = 'Entry updated';
    if (!isEdit) {
      const formattedAmount = formatMoney(amountMinor, 'INR', false);
      if (isPending) {
        toastMessage = `Saved ${formattedAmount}`;
      } else {
        toastMessage = `Saved ${formattedAmount} to ${categoryName}`;
      }
    }

    // Close sheet and report
    onClose();
    onSaved(savedTx, !isEdit, toastMessage);

    // Asynchronous Mock AI categorisation if pending
    if (isPending && trimmedNote) {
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
            repo.update(savedTx.id, {
              pendingCategorisation: false,
            });
          }
        } catch (err) {
          console.warn('[AddEditSheet] AI categorisation error:', err);
          repo.update(savedTx.id, {
            pendingCategorisation: false,
          });
        }
      })();
    }
  };

  // Preview caption text and color dot
  const settings = getSettings();
  let previewText: string | null = null;
  let previewDotColor: string | null = null;

  if (note && note.trim().length > 0) {
    if (previewCategory) {
      previewText = `Category: ${previewCategory}`;
      const allCats = getTransactionsRepository().categories();
      const matched = allCats.find((c) => c.name.toLowerCase() === previewCategory.toLowerCase());
      previewDotColor = matched ? colors.category[matched.colorIndex] : colors.category[0];
    } else if (settings.aiCategorisation) {
      previewText = 'No match yet. Koshya will suggest one.';
      previewDotColor = colors.text3;
    } else {
      previewText = 'No match yet. It will go to Others.';
      previewDotColor = colors.text3;
    }
  }

  return (
    <Sheet
      visible={visible}
      onClose={onClose}
      maxHeightRatio={0.96}
      disableStagger={true}
      contentStyle={styles.sheetContent}
    >
      <Animated.View style={[styles.mainWrapper, keyboardPaddingStyle]}>
        {/* 1. Header: Segmented Spent | Received or Edit Entry */}
        <View style={styles.headerRow}>
          {isEdit ? (
            <View style={styles.editHeaderContainer}>
              <Text variant="heading" color="text1">
                Edit entry
              </Text>
              <View style={styles.editTypeBadge}>
                <Text variant="caption" color="text2">
                  {type === 'expense' ? 'Spent' : 'Received'}
                </Text>
              </View>
            </View>
          ) : (
            <Segmented
              options={['Spent', 'Received']}
              value={type === 'expense' ? 'Spent' : 'Received'}
              onChange={(val) => setType(val === 'Spent' ? 'expense' : 'income')}
            />
          )}
        </View>

        {/* 2. Amount Display */}
        <Pressable
          onPress={handleAmountPress}
          style={styles.amountContainer}
          accessibilityRole="button"
          accessibilityLabel={`Amount ${amountStr ? amountStr : 'zero'} rupees. Tap to edit.`}
        >
          <Text
            variant="hero"
            color={amountStr ? (type === 'expense' ? 'text1' : 'positive') : 'text3'}
            tabular
          >
            ₹{formatAmountInput(amountStr)}
          </Text>
        </Pressable>

        {/* 3. Chips Row: Date & Method */}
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

          <View style={styles.methodSegmentedWrapper}>
            <Segmented
              options={['UPI', 'Cash']}
              value={method === 'upi' ? 'UPI' : 'Cash'}
              onChange={(m) => setMethod(m.toLowerCase() as Method)}
            />
          </View>
        </View>

        {/* 4. Note Field & Live Categorisation Preview */}
        <View style={styles.noteContainer}>
          <TextField
            label="What was it for?"
            placeholder="Add a note"
            value={note}
            onChangeText={setNote}
            maxLength={80}
            returnKeyType="done"
            onSubmitEditing={handleNoteSubmit}
            onFocus={handleNoteFocus}
            style={styles.textField}
          />
          {previewText && (
            <View style={styles.previewRow}>
              {previewDotColor && (
                <View style={[styles.previewDot, { backgroundColor: previewDotColor }]} />
              )}
              <Text variant="caption" color="text2">
                {previewText}
              </Text>
            </View>
          )}
        </View>

        {/* 5. Save Button (stays visible in every mode, sole brass element) */}
        <View style={styles.saveButtonWrapper}>
          <Button
            label={isEdit ? 'Save changes' : 'Save'}
            variant="primary"
            disabled={isSaveDisabled}
            onPress={handleSave}
          />
        </View>

        {/* 6. Bottom Area Slot: Keypad / Calendar / Note (collapsed when typing) */}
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
              cellHeight={44}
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
    marginBottom: space.sm,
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
    paddingVertical: space.xs,
    minHeight: 48,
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
  methodSegmentedWrapper: {
    width: 120,
  },
  noteContainer: {
    marginVertical: space.xs,
  },
  textField: {
    marginBottom: space.xs,
  },
  previewRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.xs,
    marginTop: space.xs,
    paddingLeft: space.xs,
  },
  previewDot: {
    width: 6,
    height: 6,
    borderRadius: radius.pill,
  },
  saveButtonWrapper: {
    marginVertical: space.xs,
  },
  bottomSlot: {
    width: '100%',
    minHeight: 200,
  },
  bottomSlotCollapsed: {
    minHeight: 0,
    height: 0,
    overflow: 'hidden',
  },
});
