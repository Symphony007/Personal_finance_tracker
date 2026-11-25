/**
 * AddExpenseSheet component.
 * Design ref-5 style:
 * - Huge focal amount at top (₹ 0.00)
 * - In-sheet numeric keypad (no OS keyboard popup for amount)
 * - Tactile haptic tick on every key press
 * - Horizontal category chips row with auto-guess preselected
 * - Date chips (Today, Yesterday)
 * - UPI / Cash segmented pill control
 * - Note field: only brings up OS keyboard when tapped
 * - Primary "Add expense" and "Add another" actions
 */

import React, { useState, useEffect } from 'react'
import {
  View,
  Text,
  TextInput,
  StyleSheet,
  ScrollView,
  Modal,
  KeyboardAvoidingView,
  Platform,
  Pressable,
} from 'react-native'
import * as Haptics from 'expo-haptics'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
} from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'
import { CATEGORIES, guessCategory } from '../modules/categorize'
import { parsePaise, paiseToInputString, formatPaise } from '../modules/money'
import { Expense } from '../modules/stats'
import { getTodayLocal, getYesterdayLocal, formatFriendlyDate } from '../modules/dates'
import { useExpenses, useLearnedCategories } from '../data/context'
import { ScalePressable } from './ScalePressable'
import { CloseIcon } from '../icons'

interface AddExpenseSheetProps {
  visible: boolean
  onClose: () => void
  editingExpense?: Expense | null
}

const KEYPAD_ROWS = [
  ['1', '2', '3'],
  ['4', '5', '6'],
  ['7', '8', '9'],
  ['.', '0', '⌫'],
]

export function AddExpenseSheet({ visible, onClose, editingExpense }: AddExpenseSheetProps) {
  const { addExpense, updateExpense } = useExpenses()
  const { learned, learn } = useLearnedCategories()

  const [amountInput, setAmountInput] = useState('')
  const [note, setNote] = useState('')
  const [category, setCategory] = useState<string>('Other')
  const [method, setMethod] = useState<'upi' | 'cash'>('upi')
  const [date, setDate] = useState(getTodayLocal())
  const [error, setError] = useState<string | null>(null)
  const [categoryManuallySelected, setCategoryManuallySelected] = useState(false)

  // Spring animation for sheet opening
  const sheetTranslateY = useSharedValue(400)
  const backdropOpacity = useSharedValue(0)

  useEffect(() => {
    if (visible) {
      sheetTranslateY.value = withSpring(0, { damping: 25, stiffness: 240, mass: 0.8 })
      backdropOpacity.value = withTiming(1, { duration: 200 })
    } else {
      sheetTranslateY.value = 400
      backdropOpacity.value = 0
    }
  }, [visible, sheetTranslateY, backdropOpacity])

  const animatedSheetStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: sheetTranslateY.value }],
  }))

  const animatedBackdropStyle = useAnimatedStyle(() => ({
    opacity: backdropOpacity.value,
  }))

  // Initialize form
  useEffect(() => {
    if (visible) {
      if (editingExpense) {
        setAmountInput(paiseToInputString(editingExpense.amountPaise))
        setNote(editingExpense.note)
        setCategory(editingExpense.category)
        setMethod(editingExpense.method)
        setDate(editingExpense.date)
        setCategoryManuallySelected(true)
      } else {
        setAmountInput('')
        setNote('')
        setCategory('Food & Dining')
        setMethod('upi')
        setDate(getTodayLocal())
        setCategoryManuallySelected(false)
      }
      setError(null)
    }
  }, [visible, editingExpense])

  // In-sheet numeric keypad handler
  const handleKeypadPress = (key: string) => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light)
    setError(null)

    if (key === '⌫') {
      setAmountInput((prev) => prev.slice(0, -1))
      return
    }

    if (key === '.') {
      if (amountInput.includes('.')) return
      setAmountInput((prev) => (prev ? `${prev}.` : '0.'))
      return
    }

    // Digit 0-9
    setAmountInput((prev) => {
      if (prev === '0') return key
      const parts = prev.split('.')
      if (parts.length > 1 && parts[1].length >= 2) return prev // Max 2 decimal digits
      if (prev.length >= 9) return prev // Clamped max length
      return `${prev}${key}`
    })
  }

  // Handle note change with category auto-guess
  const handleNoteChange = (text: string) => {
    setNote(text)
    if (!categoryManuallySelected && text.trim().length > 0) {
      const guessed = guessCategory(text, learned)
      setCategory(guessed)
    }
  }

  const handleCategorySelect = (selectedCat: string) => {
    setCategory(selectedCat)
    setCategoryManuallySelected(true)
  }

  const handleSave = async (andAddAnother: boolean = false) => {
    const amountPaise = parsePaise(amountInput)
    if (amountPaise === null || amountPaise <= 0) {
      setError('Enter an amount')
      Haptics.notificationAsync(Haptics.NotificationFeedbackType.Warning)
      return
    }

    if (categoryManuallySelected && note.trim().length > 0) {
      await learn(note.trim(), category)
    }

    if (editingExpense) {
      await updateExpense(editingExpense.id, {
        amountPaise,
        note: note.trim() || category,
        category,
        method,
        date,
      })
      Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success)
      onClose()
    } else {
      await addExpense({
        amountPaise,
        note: note.trim() || category,
        category,
        method,
        date,
      })
      Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success)

      if (andAddAnother) {
        setAmountInput('')
        setNote('')
        setCategory('Food & Dining')
        setDate(getTodayLocal())
        setCategoryManuallySelected(false)
        setError(null)
      } else {
        onClose()
      }
    }
  }

  if (!visible) return null

  // Split whole rupees and paise for display
  const parts = amountInput.split('.')
  const wholePart = parts[0] || '0'
  const decimalPart = parts.length > 1 ? `.${parts[1]}` : ''

  return (
    <Modal visible={visible} transparent animationType="none" onRequestClose={onClose}>
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        style={styles.modalOverlay}
      >
        <Animated.View style={[styles.backdrop, animatedBackdropStyle]}>
          <Pressable
            accessibilityLabel="Close sheet"
            onPress={onClose}
            style={StyleSheet.absoluteFill}
          />
        </Animated.View>

        <Animated.View style={[styles.sheetContainer, animatedSheetStyle]}>
          {/* Header */}
          <View style={styles.sheetHeader}>
            <Text style={styles.sheetTitle}>
              {editingExpense ? 'Edit expense' : 'New expense'}
            </Text>
            <ScalePressable
              accessibilityRole="button"
              accessibilityLabel="Dismiss sheet"
              onPress={onClose}
              haptic="light"
              style={styles.closeBtn}
            >
              <CloseIcon size={20} color={TOKENS.colors.textSecondary} />
            </ScalePressable>
          </View>

          <ScrollView
            style={styles.scroll}
            contentContainerStyle={styles.scrollContent}
            showsVerticalScrollIndicator={false}
            keyboardShouldPersistTaps="handled"
          >
            {/* Focal Amount Hero */}
            <View style={styles.amountHero}>
              <Text style={styles.currencySymbol}>₹</Text>
              <Text style={styles.amountText} numberOfLines={1}>
                {wholePart}
                <Text style={styles.amountDecimal}>{decimalPart || '.00'}</Text>
              </Text>
            </View>

            {error && <Text style={styles.errorText}>{error}</Text>}

            {/* In-Sheet Numeric Keypad */}
            <View style={styles.keypadGrid}>
              {KEYPAD_ROWS.map((row, rIdx) => (
                <View key={rIdx} style={styles.keypadRow}>
                  {row.map((key) => (
                    <ScalePressable
                      key={key}
                      accessibilityRole="button"
                      accessibilityLabel={`Digit ${key}`}
                      onPress={() => handleKeypadPress(key)}
                      haptic="none"
                      style={styles.keypadKey}
                      activeScale={0.92}
                    >
                      <Text
                        style={[
                          styles.keyText,
                          key === '⌫' && styles.backspaceText,
                          key === '.' && styles.dotText,
                        ]}
                      >
                        {key}
                      </Text>
                    </ScalePressable>
                  ))}
                </View>
              ))}
            </View>

            {/* Note Field (Summons OS keyboard on tap) */}
            <View style={styles.noteFieldWrapper}>
              <TextInput
                style={styles.noteInput}
                placeholder="What was this for? (optional)"
                placeholderTextColor={TOKENS.colors.textMuted}
                value={note}
                onChangeText={handleNoteChange}
                maxLength={60}
                returnKeyType="done"
              />
            </View>

            {/* Category Chips Horizontal Selector */}
            <View style={styles.selectorSection}>
              <Text style={styles.sectionLabel}>Category</Text>
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={styles.chipsScroll}
              >
                {CATEGORIES.map((cat) => {
                  const isSelected = category === cat
                  return (
                    <ScalePressable
                      key={cat}
                      accessibilityRole="button"
                      accessibilityLabel={cat}
                      onPress={() => handleCategorySelect(cat)}
                      haptic="selection"
                      style={[
                        styles.chip,
                        isSelected && styles.chipSelected,
                      ]}
                    >
                      <View
                        style={[
                          styles.chipDot,
                          {
                            backgroundColor:
                              TOKENS.colors.category[cat] || TOKENS.colors.textSecondary,
                          },
                        ]}
                      />
                      <Text
                        style={[
                          styles.chipLabel,
                          isSelected && styles.chipLabelSelected,
                        ]}
                      >
                        {cat}
                      </Text>
                    </ScalePressable>
                  )
                })}
              </ScrollView>
            </View>

            {/* Date & Payment Method Segmented Controls */}
            <View style={styles.controlsRow}>
              {/* Date Segmented Control */}
              <View style={styles.segmentedGroup}>
                <Text style={styles.sectionLabel}>Date</Text>
                <View style={styles.segmentedTrack}>
                  <ScalePressable
                    accessibilityRole="button"
                    onPress={() => setDate(getTodayLocal())}
                    haptic="selection"
                    style={[styles.segmentBtn, date === getTodayLocal() && styles.segmentBtnActive]}
                  >
                    <Text
                      style={[
                        styles.segmentText,
                        date === getTodayLocal() && styles.segmentTextActive,
                      ]}
                    >
                      Today
                    </Text>
                  </ScalePressable>

                  <ScalePressable
                    accessibilityRole="button"
                    onPress={() => setDate(getYesterdayLocal())}
                    haptic="selection"
                    style={[
                      styles.segmentBtn,
                      date === getYesterdayLocal() && styles.segmentBtnActive,
                    ]}
                  >
                    <Text
                      style={[
                        styles.segmentText,
                        date === getYesterdayLocal() && styles.segmentTextActive,
                      ]}
                    >
                      Yesterday
                    </Text>
                  </ScalePressable>
                </View>
              </View>

              {/* Payment Method Segmented Control */}
              <View style={styles.segmentedGroup}>
                <Text style={styles.sectionLabel}>Method</Text>
                <View style={styles.segmentedTrack}>
                  <ScalePressable
                    accessibilityRole="button"
                    onPress={() => setMethod('upi')}
                    haptic="selection"
                    style={[styles.segmentBtn, method === 'upi' && styles.segmentBtnActive]}
                  >
                    <Text
                      style={[
                        styles.segmentText,
                        method === 'upi' && styles.segmentTextActive,
                      ]}
                    >
                      UPI
                    </Text>
                  </ScalePressable>

                  <ScalePressable
                    accessibilityRole="button"
                    onPress={() => setMethod('cash')}
                    haptic="selection"
                    style={[styles.segmentBtn, method === 'cash' && styles.segmentBtnActive]}
                  >
                    <Text
                      style={[
                        styles.segmentText,
                        method === 'cash' && styles.segmentTextActive,
                      ]}
                    >
                      Cash
                    </Text>
                  </ScalePressable>
                </View>
              </View>
            </View>

            {/* Action Buttons */}
            <View style={styles.actionsRow}>
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Save expense"
                onPress={() => handleSave(false)}
                haptic="medium"
                style={styles.primaryBtn}
              >
                <Text style={styles.primaryBtnText}>
                  {editingExpense ? 'Save changes' : 'Add expense'}
                </Text>
              </ScalePressable>

              {!editingExpense && (
                <ScalePressable
                  accessibilityRole="button"
                  accessibilityLabel="Add another expense"
                  onPress={() => handleSave(true)}
                  haptic="light"
                  style={styles.secondaryBtn}
                >
                  <Text style={styles.secondaryBtnText}>Add another</Text>
                </ScalePressable>
              )}
            </View>
          </ScrollView>
        </Animated.View>
      </KeyboardAvoidingView>
    </Modal>
  )
}

const styles = StyleSheet.create({
  modalOverlay: {
    flex: 1,
    justifyContent: 'flex-end',
  },
  backdrop: {
    position: 'absolute',
    left: 0,
    right: 0,
    top: 0,
    bottom: 0,
    backgroundColor: TOKENS.colors.backdrop,
  },
  sheetContainer: {
    backgroundColor: TOKENS.colors.s1,
    borderTopLeftRadius: TOKENS.radii.lg,
    borderTopRightRadius: TOKENS.radii.lg,
    borderTopWidth: 1,
    borderColor: TOKENS.colors.hairline,
    maxHeight: '92%',
  },
  sheetHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.lg,
    paddingTop: TOKENS.spacing.md,
    paddingBottom: TOKENS.spacing.xs,
  },
  sheetTitle: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.textPrimary,
  },
  closeBtn: {
    width: 34,
    height: 34,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  scroll: {
    maxHeight: 650,
  },
  scrollContent: {
    paddingHorizontal: TOKENS.spacing.lg,
    paddingBottom: TOKENS.spacing.hero,
  },
  amountHero: {
    flexDirection: 'row',
    alignItems: 'baseline',
    justifyContent: 'center',
    marginVertical: TOKENS.spacing.sm,
  },
  currencySymbol: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 26,
    color: TOKENS.colors.textTertiary,
    marginRight: 4,
  },
  amountText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 42,
    color: TOKENS.colors.textPrimary,
    letterSpacing: -1,
    ...TABULAR_NUMS,
  },
  amountDecimal: {
    fontSize: 26,
    color: TOKENS.colors.textMuted,
  },
  errorText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.negative,
    textAlign: 'center',
    marginBottom: TOKENS.spacing.xs,
  },
  keypadGrid: {
    backgroundColor: TOKENS.colors.s2,
    borderRadius: TOKENS.radii.md,
    padding: 6,
    gap: 6,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    marginBottom: TOKENS.spacing.md,
  },
  keypadRow: {
    flexDirection: 'row',
    gap: 6,
  },
  keypadKey: {
    flex: 1,
    height: 48,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s1,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.04)',
  },
  keyText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 20,
    color: TOKENS.colors.textPrimary,
    ...TABULAR_NUMS,
  },
  backspaceText: {
    fontSize: 18,
    color: TOKENS.colors.negative,
  },
  dotText: {
    fontSize: 22,
    fontWeight: 'bold',
  },
  noteFieldWrapper: {
    backgroundColor: TOKENS.colors.s2,
    borderRadius: TOKENS.radii.sm,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    paddingHorizontal: TOKENS.spacing.md,
    paddingVertical: 10,
    marginBottom: TOKENS.spacing.md,
  },
  noteInput: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.textPrimary,
    padding: 0,
  },
  selectorSection: {
    marginBottom: TOKENS.spacing.md,
  },
  sectionLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textTertiary,
    marginBottom: 6,
  },
  chipsScroll: {
    flexDirection: 'row',
    gap: 6,
  },
  chip: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 11,
    paddingVertical: 6,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    gap: 6,
  },
  chipSelected: {
    backgroundColor: 'rgba(255, 255, 255, 0.12)',
    borderColor: 'rgba(255, 255, 255, 0.35)',
  },
  chipDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    marginRight: 2,
  },
  chipLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textSecondary,
  },
  chipLabelSelected: {
    color: TOKENS.colors.textPrimary,
    fontFamily: TOKENS.fonts.medium,
  },
  controlsRow: {
    flexDirection: 'row',
    gap: TOKENS.spacing.md,
    marginBottom: TOKENS.spacing.lg,
  },
  segmentedGroup: {
    flex: 1,
  },
  segmentedTrack: {
    flexDirection: 'row',
    backgroundColor: TOKENS.colors.s2,
    borderRadius: TOKENS.radii.sm,
    padding: 3,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  segmentBtn: {
    flex: 1,
    paddingVertical: 7,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: 6,
  },
  segmentBtnActive: {
    backgroundColor: TOKENS.colors.s3,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairlineFocus,
  },
  segmentText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textSecondary,
  },
  segmentTextActive: {
    fontFamily: TOKENS.fonts.semiBold,
    color: TOKENS.colors.textPrimary,
  },
  actionsRow: {
    flexDirection: 'row',
    gap: TOKENS.spacing.md,
  },
  primaryBtn: {
    flex: 1,
    backgroundColor: TOKENS.colors.accent,
    height: 48,
    borderRadius: TOKENS.radii.md,
    alignItems: 'center',
    justifyContent: 'center',
  },
  primaryBtnText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.canvas,
  },
  secondaryBtn: {
    backgroundColor: TOKENS.colors.s2,
    height: 48,
    paddingHorizontal: TOKENS.spacing.lg,
    borderRadius: TOKENS.radii.md,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  secondaryBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.textPrimary,
  },
})
