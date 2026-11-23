/**
 * AddExpenseSheet component: Bottom sheet for adding or editing expenses.
 * Amount first with decimal keypad, note, auto-guess category chips,
 * Today/Yesterday buttons, UPI/Cash toggle, and "Save and add another".
 */

import React, { useState, useEffect } from 'react'
import {
  View,
  Text,
  TextInput,
  StyleSheet,
  Pressable,
  ScrollView,
  Modal,
  KeyboardAvoidingView,
  Platform,
} from 'react-native'
import { TOKENS } from '../theme/tokens'
import { CATEGORIES, guessCategory, learnCategory } from '../modules/categorize'
import { parsePaise, formatPaise, paiseToInputString } from '../modules/money'
import { Expense } from '../modules/stats'
import { useExpenses, useLearnedCategories } from '../data/context'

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

  // Auto-guess category as user types note unless manually picked
  const handleNoteChange = (text: string) => {
    setNote(text)
    if (!categoryManuallySelected) {
      const guessed = guessCategory(text, learned)
      setCategory(guessed)
    }
  }

  const handleCategorySelect = (cat: string) => {
    setCategory(cat)
    setCategoryManuallySelected(true)
  }

  const handleSetToday = () => {
    setDate(new Date().toISOString().slice(0, 10))
  }

  const handleSetYesterday = () => {
    const d = new Date()
    d.setDate(d.getDate() - 1)
    setDate(d.toISOString().slice(0, 10))
  }

  const validate = (): number | null => {
    const paise = parsePaise(amountInput)
    if (paise <= 0) {
      setError('Enter a valid amount greater than ₹0')
      return null
    }
    setError(null)
    return paise
  }

  const handleSave = async (andAddAnother = false) => {
    const amountPaise = validate()
    if (!amountPaise) return

    const finalNote = note.trim() || category

    if (categoryManuallySelected && note.trim()) {
      await learn(note.trim(), category)
    }

    if (editingExpense) {
      await updateExpense(editingExpense.id, {
        amountPaise,
        note: finalNote,
        category,
        method,
        date,
      })
    } else {
      await addExpense({
        amountPaise,
        note: finalNote,
        category,
        method,
        date,
      })
    }

    if (andAddAnother) {
      setAmountInput('')
      setNote('')
      setError(null)
    } else {
      onClose()
    }
  }

  if (!visible) return null

  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose}>
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        style={styles.backdrop}
      >
        <Pressable style={styles.scrim} onPress={onClose} />
        <View style={styles.sheet}>
          {/* Grab handle */}
          <View style={styles.handle} />

          <View style={styles.header}>
            <Text style={styles.sheetTitle}>
              {editingExpense ? 'Edit expense' : 'New expense'}
            </Text>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel="Close"
              onPress={onClose}
              style={({ pressed }) => [styles.closeButton, pressed && styles.buttonPressed]}
            >
              <Text style={styles.closeText}>✕</Text>
            </Pressable>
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
                  autoFocus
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
                    <Pressable
                      key={cat}
                      onPress={() => handleCategorySelect(cat)}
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
                    </Pressable>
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
                  <Pressable
                    onPress={() => setMethod('upi')}
                    style={[styles.toggleBtn, method === 'upi' && styles.toggleBtnActive]}
                  >
                    <Text style={[styles.toggleText, method === 'upi' && styles.toggleTextActive]}>
                      UPI
                    </Text>
                  </Pressable>
                  <Pressable
                    onPress={() => setMethod('cash')}
                    style={[styles.toggleBtn, method === 'cash' && styles.toggleBtnActive]}
                  >
                    <Text style={[styles.toggleText, method === 'cash' && styles.toggleTextActive]}>
                      Cash
                    </Text>
                  </Pressable>
                </View>
              </View>

              {/* Date Quick Buttons */}
              <View style={[styles.fieldGroup, { flex: 1.2 }]}>
                <Text style={styles.label}>Date ({date})</Text>
                <View style={styles.dateButtonsRow}>
                  <Pressable
                    onPress={handleSetToday}
                    style={[
                      styles.dateBtn,
                      date === new Date().toISOString().slice(0, 10) && styles.dateBtnActive,
                    ]}
                  >
                    <Text style={styles.dateBtnText}>Today</Text>
                  </Pressable>
                  <Pressable onPress={handleSetYesterday} style={styles.dateBtn}>
                    <Text style={styles.dateBtnText}>Yesterday</Text>
                  </Pressable>
                </View>
              </View>
            </View>

            {/* Action Buttons */}
            <View style={styles.actionsRow}>
              {!editingExpense ? (
                <Pressable
                  accessibilityRole="button"
                  accessibilityLabel="Save and add another"
                  onPress={() => handleSave(true)}
                  style={({ pressed }) => [styles.secondaryBtn, pressed && styles.buttonPressed]}
                >
                  <Text style={styles.secondaryBtnText}>Save & Add Another</Text>
                </Pressable>
              ) : null}

              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Save"
                onPress={() => handleSave(false)}
                style={({ pressed }) => [styles.primaryBtn, pressed && styles.buttonPressed]}
              >
                <Text style={styles.primaryBtnText}>
                  {editingExpense ? 'Save changes' : 'Add expense'}
                </Text>
              </Pressable>
            </View>
          </ScrollView>
        </View>
      </KeyboardAvoidingView>
    </Modal>
  )
}

const styles = StyleSheet.create({
  backdrop: {
    flex: 1,
    justifyContent: 'flex-end',
    backgroundColor: TOKENS.colors.backdrop,
  },
  scrim: {
    flex: 1,
  },
  sheet: {
    backgroundColor: TOKENS.colors.sheet,
    borderTopLeftRadius: TOKENS.radii.xxl,
    borderTopRightRadius: TOKENS.radii.xxl,
    paddingTop: TOKENS.spacing.sm,
    paddingBottom: TOKENS.spacing.xxl,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    maxHeight: '88%',
  },
  handle: {
    width: 36,
    height: 4,
    borderRadius: 2,
    backgroundColor: 'rgba(255, 255, 255, 0.2)',
    alignSelf: 'center',
    marginBottom: TOKENS.spacing.sm,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.xl,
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
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.full,
  },
  closeText: {
    fontSize: 18,
    color: TOKENS.colors.textWhite45,
  },
  scroll: {
    flexShrink: 1,
  },
  scrollContent: {
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.lg,
    paddingBottom: TOKENS.spacing.xl,
  },
  fieldGroup: {
    marginBottom: TOKENS.spacing.lg,
  },
  label: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite60,
    marginBottom: TOKENS.spacing.xs,
  },
  amountInputContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: TOKENS.colors.surface,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    borderRadius: TOKENS.radii.md,
    paddingHorizontal: TOKENS.spacing.lg,
    height: 56,
  },
  rupeePrefix: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xxl,
    color: TOKENS.colors.lime,
    marginRight: TOKENS.spacing.sm,
  },
  amountInput: {
    flex: 1,
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xxl,
    color: TOKENS.colors.text,
    height: 56,
  },
  input: {
    backgroundColor: TOKENS.colors.surface,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    borderRadius: TOKENS.radii.md,
    paddingHorizontal: TOKENS.spacing.lg,
    minHeight: 48,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.text,
  },
  errorText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.bad,
    marginTop: 4,
  },
  categoryHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  autoGuessNotice: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.lime,
  },
  chipsScroll: {
    flexDirection: 'row',
    gap: TOKENS.spacing.xs,
    paddingVertical: 4,
  },
  chip: {
    paddingHorizontal: TOKENS.spacing.md,
    height: 38,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  chipText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'flex-start',
  },
  toggleRow: {
    flexDirection: 'row',
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.md,
    padding: 3,
    minHeight: 44,
  },
  toggleBtn: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.sm,
    height: 38,
  },
  toggleBtnActive: {
    backgroundColor: 'rgba(255, 255, 255, 0.16)',
  },
  toggleText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  toggleTextActive: {
    color: TOKENS.colors.text,
  },
  dateButtonsRow: {
    flexDirection: 'row',
    gap: TOKENS.spacing.xs,
    minHeight: 44,
  },
  dateBtn: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.md,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    height: 44,
  },
  dateBtnActive: {
    borderColor: TOKENS.colors.lime,
    backgroundColor: TOKENS.colors.limeSubtle,
  },
  dateBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  actionsRow: {
    flexDirection: 'row',
    gap: TOKENS.spacing.md,
    marginTop: TOKENS.spacing.lg,
  },
  secondaryBtn: {
    flex: 1,
    minHeight: 48,
    borderRadius: TOKENS.radii.full,
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  secondaryBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  primaryBtn: {
    flex: 1.2,
    minHeight: 48,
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
  buttonPressed: {
    opacity: 0.8,
  },
})
