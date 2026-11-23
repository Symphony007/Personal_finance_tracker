/**
 * AddExpenseSheet component: Bottom sheet for adding or editing expenses.
 * Amount first with decimal keypad, note, auto-guess category chips,
 * Today/Yesterday buttons, UPI/Cash toggle, and "Save and add another".
 * Enhanced with ScalePressable and tactile haptic feedback.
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
} from 'react-native'
import { TOKENS } from '../theme/tokens'
import { CATEGORIES, guessCategory } from '../modules/categorize'
import { parsePaise, paiseToInputString } from '../modules/money'
import { Expense } from '../modules/stats'
import { useExpenses, useLearnedCategories } from '../data/context'
import { ScalePressable } from './ScalePressable'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
} from 'react-native-reanimated'

interface AddExpenseSheetProps {
  visible: boolean
  onClose: () => void
  editingExpense?: Expense | null
}

export function AddExpenseSheet({ visible, onClose, editingExpense }: AddExpenseSheetProps) {
  const { addExpense, updateExpense } = useExpenses()
  const { learned, learn } = useLearnedCategories()

  const [amountInput, setAmountInput] = useState('')
  const [note, setNote] = useState('')
  const [category, setCategory] = useState<string>('Other')
  const [method, setMethod] = useState<'upi' | 'cash'>('upi')
  const [date, setDate] = useState(new Date().toISOString().slice(0, 10))
  const [error, setError] = useState<string | null>(null)
  const [categoryManuallySelected, setCategoryManuallySelected] = useState(false)

  // Calming, peaceful spring animation for sheet opening without sudden jerks
  const sheetTranslateY = useSharedValue(320)
  const backdropOpacity = useSharedValue(0)

  useEffect(() => {
    if (visible) {
      sheetTranslateY.value = withSpring(0, { damping: 25, stiffness: 240, mass: 0.8 })
      backdropOpacity.value = withTiming(1, { duration: 220 })
    } else {
      sheetTranslateY.value = 320
      backdropOpacity.value = 0
    }
  }, [visible, sheetTranslateY, backdropOpacity])

  const animatedSheetStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: sheetTranslateY.value }],
  }))

  const animatedBackdropStyle = useAnimatedStyle(() => ({
    opacity: backdropOpacity.value,
  }))

  // Initialize form when opening or editing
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
        setCategory('Other')
        setMethod('upi')
        setDate(new Date().toISOString().slice(0, 10))
        setCategoryManuallySelected(false)
      }
      setError(null)
    }
  }, [visible, editingExpense])

  // Handle note change with category auto-guess
  const handleNoteChange = (text: string) => {
    setNote(text)
    if (!categoryManuallySelected && text.trim().length > 0) {
      const guessed = guessCategory(text, learned)
      setCategory(guessed)
    }
  }

  // Handle manual category selection (remembers if note is present)
  const handleCategorySelect = (selectedCat: string) => {
    setCategory(selectedCat)
    setCategoryManuallySelected(true)
  }

  const handleSetToday = () => {
    setDate(new Date().toISOString().slice(0, 10))
  }

  const handleSetYesterday = () => {
    const yesterday = new Date(Date.now() - 86400000)
    setDate(yesterday.toISOString().slice(0, 10))
  }

  const handleSave = async (andAddAnother: boolean = false) => {
    const amountPaise = parsePaise(amountInput)
    if (amountPaise === null || amountPaise <= 0) {
      setError('Please enter a valid amount')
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
      onClose()
    } else {
      await addExpense({
        amountPaise,
        note: note.trim() || category,
        category,
        method,
        date,
      })

      if (andAddAnother) {
        setAmountInput('')
        setNote('')
        setCategory('Other')
        setCategoryManuallySelected(false)
        setError(null)
      } else {
        onClose()
      }
    }
  }

  return (
    <Modal
      visible={visible}
      animationType="fade"
      transparent
      onRequestClose={onClose}
    >
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        style={styles.backdrop}
      >
        <ScalePressable style={styles.scrim} onPress={onClose} activeOpacity={1} activeScale={1}>
          <View />
        </ScalePressable>

        <Animated.View style={[styles.sheetContainer, animatedSheetStyle]}>
          {/* Header */}
          <View style={styles.sheetHeader}>
            <Text style={styles.sheetTitle}>
              {editingExpense ? 'Edit expense' : 'New expense'}
            </Text>
            <ScalePressable
              accessibilityRole="button"
              accessibilityLabel="Close"
              onPress={onClose}
              haptic="selection"
              style={styles.closeButton}
            >
              <Text style={styles.closeText}>✕</Text>
            </ScalePressable>
          </View>

          <ScrollView
            style={styles.scroll}
            contentContainerStyle={styles.scrollContent}
            keyboardShouldPersistTaps="handled"
          >
            {/* Amount First */}
            <View style={styles.fieldGroup}>
              <Text style={styles.label}>Amount</Text>
              <View style={styles.amountInputContainer}>
                <Text style={styles.rupeePrefix}>₹</Text>
                <TextInput
                  style={styles.amountInput}
                  placeholder="0.00"
                  placeholderTextColor={TOKENS.colors.textWhite30}
                  keyboardType="decimal-pad"
                  value={amountInput}
                  onChangeText={(val) => {
                    setAmountInput(val)
                    if (error) setError(null)
                  }}
                />
              </View>
              {error ? <Text style={styles.errorText}>{error}</Text> : null}
            </View>

            {/* Note */}
            <View style={styles.fieldGroup}>
              <Text style={styles.label}>What was it for?</Text>
              <TextInput
                style={styles.input}
                placeholder="e.g. Swiggy dinner, Uber to airport"
                placeholderTextColor={TOKENS.colors.textWhite30}
                value={note}
                onChangeText={handleNoteChange}
              />
            </View>

            {/* Category Chips with Auto Guess */}
            <View style={styles.fieldGroup}>
              <View style={styles.categoryHeader}>
                <Text style={styles.label}>Category</Text>
                <Text style={styles.autoGuessNotice}>
                  {categoryManuallySelected ? 'Selected' : 'Auto guessed'}
                </Text>
              </View>
              <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                contentContainerStyle={styles.chipsScroll}
              >
                {CATEGORIES.map((cat) => {
                  const isSelected = category === cat
                  const color = TOKENS.colors.category[cat] || TOKENS.colors.lime
                  return (
                    <ScalePressable
                      key={cat}
                      onPress={() => handleCategorySelect(cat)}
                      haptic="selection"
                      style={[
                        styles.chip,
                        isSelected && {
                          backgroundColor: color,
                          borderColor: color,
                        },
                      ]}
                    >
                      <Text
                        style={[
                          styles.chipText,
                          isSelected && { color: '#000000', fontFamily: TOKENS.fonts.semiBold },
                        ]}
                      >
                        {cat}
                      </Text>
                    </ScalePressable>
                  )
                })}
              </ScrollView>
            </View>

            {/* Payment Method & Date */}
            <View style={styles.row}>
              {/* UPI / Cash Toggle */}
              <View style={[styles.fieldGroup, { flex: 1, marginRight: TOKENS.spacing.md }]}>
                <Text style={styles.label}>Payment method</Text>
                <View style={styles.toggleRow}>
                  <ScalePressable
                    onPress={() => setMethod('upi')}
                    haptic="selection"
                    style={[styles.toggleBtn, method === 'upi' && styles.toggleBtnActive]}
                  >
                    <Text style={[styles.toggleText, method === 'upi' && styles.toggleTextActive]}>
                      UPI
                    </Text>
                  </ScalePressable>
                  <ScalePressable
                    onPress={() => setMethod('cash')}
                    haptic="selection"
                    style={[styles.toggleBtn, method === 'cash' && styles.toggleBtnActive]}
                  >
                    <Text style={[styles.toggleText, method === 'cash' && styles.toggleTextActive]}>
                      Cash
                    </Text>
                  </ScalePressable>
                </View>
              </View>

              {/* Date Quick Buttons */}
              <View style={[styles.fieldGroup, { flex: 1.2 }]}>
                <Text style={styles.label}>Date ({date})</Text>
                <View style={styles.dateButtonsRow}>
                  <ScalePressable
                    onPress={handleSetToday}
                    haptic="selection"
                    style={[
                      styles.dateBtn,
                      date === new Date().toISOString().slice(0, 10) && styles.dateBtnActive,
                    ]}
                  >
                    <Text style={styles.dateBtnText}>Today</Text>
                  </ScalePressable>
                  <ScalePressable
                    onPress={handleSetYesterday}
                    haptic="selection"
                    style={styles.dateBtn}
                  >
                    <Text style={styles.dateBtnText}>Yesterday</Text>
                  </ScalePressable>
                </View>
              </View>
            </View>

            {/* Action Buttons */}
            <View style={styles.actionsRow}>
              {!editingExpense ? (
                <ScalePressable
                  accessibilityRole="button"
                  accessibilityLabel="Save and add another"
                  onPress={() => handleSave(true)}
                  haptic="medium"
                  style={styles.secondaryBtn}
                >
                  <Text style={styles.secondaryBtnText}>Save & Add Another</Text>
                </ScalePressable>
              ) : null}

              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Save"
                onPress={() => handleSave(false)}
                haptic="medium"
                style={styles.primaryBtn}
              >
                <Text style={styles.primaryBtnText}>
                  {editingExpense ? 'Save changes' : 'Add expense'}
                </Text>
              </ScalePressable>
            </View>
          </ScrollView>
        </Animated.View>
      </KeyboardAvoidingView>
    </Modal>
  )
}

const styles = StyleSheet.create({
  backdrop: {
    flex: 1,
    backgroundColor: TOKENS.colors.overlay,
    justifyContent: 'flex-end',
  },
  scrim: {
    flex: 1,
  },
  sheetContainer: {
    backgroundColor: TOKENS.colors.sheet,
    borderTopLeftRadius: 28,
    borderTopRightRadius: 28,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.1)',
    maxHeight: '90%',
    paddingBottom: Platform.OS === 'ios' ? 40 : 24,
  },
  sheetHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.lg,
    paddingBottom: TOKENS.spacing.md,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
  },
  sheetTitle: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.text,
  },
  closeButton: {
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  closeText: {
    color: TOKENS.colors.textWhite60,
    fontSize: 16,
  },
  scroll: {
    paddingHorizontal: TOKENS.spacing.xl,
  },
  scrollContent: {
    paddingVertical: TOKENS.spacing.lg,
  },
  fieldGroup: {
    marginBottom: TOKENS.spacing.lg,
  },
  label: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite60,
    marginBottom: 6,
  },
  amountInputContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    paddingHorizontal: TOKENS.spacing.lg,
    height: 56,
  },
  rupeePrefix: {
    fontSize: 24,
    color: TOKENS.colors.lime,
    fontFamily: TOKENS.fonts.semiBold,
    marginRight: 6,
  },
  amountInput: {
    flex: 1,
    fontSize: 26,
    fontFamily: TOKENS.fonts.semiBold,
    color: TOKENS.colors.text,
  },
  errorText: {
    color: TOKENS.colors.bad,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    marginTop: 4,
  },
  input: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    paddingHorizontal: TOKENS.spacing.lg,
    height: 48,
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.base,
  },
  categoryHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 6,
  },
  autoGuessNotice: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.lime,
  },
  chipsScroll: {
    gap: 8,
    paddingVertical: 2,
  },
  chip: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: TOKENS.radii.full,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  chipText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  toggleRow: {
    flexDirection: 'row',
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    padding: 3,
    height: 44,
  },
  toggleBtn: {
    flex: 1,
    borderRadius: TOKENS.radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
  },
  toggleBtnActive: {
    backgroundColor: TOKENS.colors.cardElevated,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
  },
  toggleText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  toggleTextActive: {
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.semiBold,
  },
  dateButtonsRow: {
    flexDirection: 'row',
    gap: 8,
    height: 44,
  },
  dateBtn: {
    flex: 1,
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    alignItems: 'center',
    justifyContent: 'center',
  },
  dateBtnActive: {
    borderColor: TOKENS.colors.lime,
  },
  dateBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  actionsRow: {
    flexDirection: 'row',
    gap: 12,
    marginTop: TOKENS.spacing.md,
  },
  secondaryBtn: {
    flex: 1,
    height: 50,
    borderRadius: TOKENS.radii.full,
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    alignItems: 'center',
    justifyContent: 'center',
  },
  secondaryBtnText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  primaryBtn: {
    flex: 1,
    height: 50,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.lime,
    alignItems: 'center',
    justifyContent: 'center',
  },
  primaryBtnText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: '#000000',
  },
})
