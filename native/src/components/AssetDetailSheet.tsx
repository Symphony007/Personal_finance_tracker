/**
 * AssetDetailSheet component: Bottom sheet for reviewing an asset,
 * recording transactions, viewing transaction history, and deleting items with undo toast.
 * Enhanced with ScalePressable and tactile haptic feedback.
 */

import React, { useState } from 'react'
import {
  View,
  Text,
  TextInput,
  StyleSheet,
  ScrollView,
  Modal,
  Alert,
  KeyboardAvoidingView,
  Platform,
} from 'react-native'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'
import { Holding, ASSET_TYPE_LABELS } from '../modules/portfolio'
import { formatPaise, parsePaise } from '../modules/money'
import { formatUnits } from '../modules/stats'
import { getTodayLocal, formatFriendlyDate } from '../modules/dates'
import { Delta } from './Delta'
import { usePortfolio } from '../data/context'
import { useToast } from './Toast'
import { ScalePressable } from './ScalePressable'

interface AssetDetailSheetProps {
  holding: Holding | null
  visible: boolean
  onClose: () => void
}

export function AssetDetailSheet({ holding, visible, onClose }: AssetDetailSheetProps) {
  const { addInvestmentTx, deleteInvestmentTx, restoreInvestmentTx, removeAsset } = usePortfolio()
  const { showToast } = useToast()

  const [dir, setDir] = useState<'spent' | 'received'>('spent')
  const [method, setMethod] = useState<'upi' | 'cash'>('upi')
  const [amountInput, setAmountInput] = useState('')
  const [unitsInput, setUnitsInput] = useState('')
  const [note, setNote] = useState('')
  const [date, setDate] = useState(getTodayLocal())
  const [error, setError] = useState<string | null>(null)

  if (!visible || !holding) return null

  const isSavings = holding.type === 'savings'
  const isPriced = !isSavings

  const handleRecordTransaction = async () => {
    const amountPaise = parsePaise(amountInput)
    if (amountPaise <= 0) {
      setError('Enter a valid transaction amount')
      return
    }

    let units = parseFloat(unitsInput)
    if (isSavings) {
      units = amountPaise / 100
    } else if (isNaN(units) || units <= 0) {
      // Auto-calculate units from current price
      units = holding.pricePaise > 0 ? (amountPaise / holding.pricePaise) : 1
    }

    await addInvestmentTx({
      assetId: holding.id,
      dir,
      amountPaise,
      units,
      method,
      date,
      note: note.trim(),
    })

    // Reset inputs
    setAmountInput('')
    setUnitsInput('')
    setNote('')
    setError(null)
  }

  const handleDeleteTx = async (txId: string) => {
    const tx = holding.transactions.find((t) => t.id === txId)
    if (!tx) return

    await deleteInvestmentTx(txId)
    showToast({
      message: `Deleted transaction`,
      actionLabel: 'Undo',
      onAction: async () => {
        await restoreInvestmentTx(tx)
      },
      durationMs: 5000,
    })
  }

  const handleRemoveAsset = () => {
    Alert.alert(
      'Remove asset',
      `Are you sure you want to remove ${holding.name} and all its transaction history?`,
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Remove',
          style: 'destructive',
          onPress: async () => {
            await removeAsset(holding.id)
            onClose()
          },
        },
      ]
    )
  }

  return (
    <Modal visible={visible} transparent animationType="slide" onRequestClose={onClose}>
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        style={styles.backdrop}
      >
        <ScalePressable style={styles.scrim} onPress={onClose} activeOpacity={1} activeScale={1}>
          <View />
        </ScalePressable>
        <View style={styles.sheet}>
          <View style={styles.handle} />

          {/* Header */}
          <View style={styles.header}>
            <View style={styles.headerTextContainer}>
              <Text style={styles.assetName} numberOfLines={1}>
                {holding.name}
              </Text>
              <Text style={styles.assetTypeBadge}>{ASSET_TYPE_LABELS[holding.type]}</Text>
            </View>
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
            {/* Stats Overview */}
            <View style={styles.statsCard}>
              <View style={styles.statCol}>
                <Text style={styles.statLabel}>Current Value</Text>
                <Text style={styles.statValue}>{formatPaise(holding.valuePaise)}</Text>
              </View>
              <View style={styles.statCol}>
                <Text style={styles.statLabel}>Invested</Text>
                <Text style={styles.statValue}>{formatPaise(holding.investedPaise)}</Text>
              </View>
              <View style={styles.statCol}>
                <Text style={styles.statLabel}>Gain</Text>
                <Delta amountPaise={holding.gainPaise} percentage={holding.gainPercentage} />
              </View>
            </View>

            {isPriced && (
              <View style={styles.priceSubBar}>
                <Text style={styles.priceSubText}>
                  {formatUnits(holding.units, holding.type === 'crypto')} @{' '}
                  {formatPaise(holding.pricePaise)}
                </Text>
              </View>
            )}

            {/* Record Transaction Form */}
            <View style={styles.formSection}>
              <Text style={styles.sectionHeading}>Record transaction</Text>

              {/* Direction Toggle */}
              <View style={styles.dirToggleRow}>
                <ScalePressable
                  onPress={() => setDir('spent')}
                  haptic="selection"
                  style={[styles.dirBtn, dir === 'spent' && styles.dirBtnActive]}
                >
                  <Text style={[styles.dirBtnText, dir === 'spent' && styles.dirBtnTextActive]}>
                    {isSavings ? 'Deposit' : 'Bought / Invested'}
                  </Text>
                </ScalePressable>
                <ScalePressable
                  onPress={() => setDir('received')}
                  haptic="selection"
                  style={[styles.dirBtn, dir === 'received' && styles.dirBtnActive]}
                >
                  <Text style={[styles.dirBtnText, dir === 'received' && styles.dirBtnTextActive]}>
                    {isSavings ? 'Withdraw' : 'Sold / Received'}
                  </Text>
                </ScalePressable>
              </View>

              {/* Amount & Units */}
              <View style={styles.inputRow}>
                <TextInput
                  style={[styles.input, { flex: 1.2 }]}
                  placeholder="Amount ₹"
                  placeholderTextColor={TOKENS.colors.textWhite30}
                  keyboardType="decimal-pad"
                  value={amountInput}
                  onChangeText={(val) => {
                    setAmountInput(val)
                    if (error) setError(null)
                  }}
                />
                {isPriced && (
                  <TextInput
                    style={[styles.input, { flex: 1, marginLeft: TOKENS.spacing.sm }]}
                    placeholder="Units (auto)"
                    placeholderTextColor={TOKENS.colors.textWhite30}
                    keyboardType="decimal-pad"
                    value={unitsInput}
                    onChangeText={setUnitsInput}
                  />
                )}
              </View>

              {/* Method & Date */}
              <View style={[styles.inputRow, { marginTop: TOKENS.spacing.sm }]}>
                <View style={[styles.methodToggle, { flex: 1, marginRight: TOKENS.spacing.sm }]}>
                  <ScalePressable
                    onPress={() => setMethod('upi')}
                    haptic="selection"
                    style={[styles.methodBtn, method === 'upi' && styles.methodBtnActive]}
                  >
                    <Text style={[styles.methodText, method === 'upi' && styles.methodTextActive]}>
                      UPI
                    </Text>
                  </ScalePressable>
                  <ScalePressable
                    onPress={() => setMethod('cash')}
                    haptic="selection"
                    style={[styles.methodBtn, method === 'cash' && styles.methodBtnActive]}
                  >
                    <Text style={[styles.methodText, method === 'cash' && styles.methodTextActive]}>
                      Cash
                    </Text>
                  </ScalePressable>
                </View>

                <TextInput
                  style={[styles.input, { flex: 1.2 }]}
                  placeholder="YYYY-MM-DD"
                  placeholderTextColor={TOKENS.colors.textWhite30}
                  value={date}
                  onChangeText={setDate}
                />
              </View>

              {/* Note */}
              <TextInput
                style={[styles.input, { marginTop: TOKENS.spacing.sm }]}
                placeholder="Note (optional)"
                placeholderTextColor={TOKENS.colors.textWhite30}
                value={note}
                onChangeText={setNote}
              />

              {error ? <Text style={styles.errorText}>{error}</Text> : null}

              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Save transaction"
                onPress={handleRecordTransaction}
                haptic="medium"
                style={styles.recordBtn}
              >
                <Text style={styles.recordBtnText}>Record transaction</Text>
              </ScalePressable>
            </View>

            {/* Transaction History */}
            <View style={styles.historySection}>
              <Text style={styles.sectionHeading}>History</Text>
              {holding.transactions.length === 0 ? (
                <Text style={styles.emptyText}>No transactions recorded yet.</Text>
              ) : (
                holding.transactions.map((tx) => {
                  const isSpent = tx.dir === 'spent'
                  return (
                    <View key={tx.id} style={styles.historyRow}>
                      <View style={styles.historyIcon}>
                        <Text
                          style={[
                            styles.historyIconText,
                            { color: isSpent ? TOKENS.colors.lime : TOKENS.colors.good },
                          ]}
                        >
                          {isSpent ? '↑' : '↓'}
                        </Text>
                      </View>
                      <View style={styles.historyDetails}>
                        <Text style={styles.historyNote} numberOfLines={1}>
                          {tx.note || (isSpent ? 'Invested' : 'Received')}
                        </Text>
                        <Text style={styles.historySub}>
                          {formatFriendlyDate(tx.date)} · {tx.method.toUpperCase()}
                          {isPriced && tx.units ? ` · ${formatUnits(tx.units, holding.type === 'crypto')}` : ''}
                        </Text>
                      </View>
                      <Text style={styles.historyAmount}>
                        {isSpent ? '-' : '+'}
                        {formatPaise(tx.amountPaise)}
                      </Text>
                      <ScalePressable
                        accessibilityRole="button"
                        accessibilityLabel="Delete transaction"
                        onPress={() => handleDeleteTx(tx.id)}
                        haptic="medium"
                        style={styles.deleteBtn}
                      >
                        <Text style={styles.deleteBtnText}>×</Text>
                      </ScalePressable>
                    </View>
                  )
                })
              )}
            </View>

            {/* Remove Asset */}
            <ScalePressable
              accessibilityRole="button"
              accessibilityLabel="Remove asset"
              onPress={handleRemoveAsset}
              haptic="heavy"
              style={styles.removeAssetBtn}
            >
              <Text style={styles.removeAssetText}>Remove asset and history</Text>
            </ScalePressable>
          </ScrollView>
        </View>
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
  sheet: {
    backgroundColor: TOKENS.colors.sheet,
    borderTopLeftRadius: 28,
    borderTopRightRadius: 28,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.1)',
    maxHeight: '92%',
    paddingBottom: Platform.OS === 'ios' ? 40 : 24,
  },
  handle: {
    width: 36,
    height: 4,
    borderRadius: 2,
    backgroundColor: 'rgba(255, 255, 255, 0.2)',
    alignSelf: 'center',
    marginTop: 10,
    marginBottom: 4,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.xl,
    paddingVertical: TOKENS.spacing.md,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
  },
  headerTextContainer: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  assetName: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.text,
  },
  assetTypeBadge: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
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
  statsCard: {
    flexDirection: 'row',
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    padding: TOKENS.spacing.lg,
  },
  statCol: {
    flex: 1,
  },
  statLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginBottom: 4,
  },
  statValue: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  priceSubBar: {
    marginTop: TOKENS.spacing.sm,
    paddingHorizontal: 4,
  },
  priceSubText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    ...TABULAR_NUMS,
  },
  formSection: {
    marginTop: TOKENS.spacing.xl,
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    padding: TOKENS.spacing.lg,
  },
  sectionHeading: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    marginBottom: TOKENS.spacing.md,
  },
  dirToggleRow: {
    flexDirection: 'row',
    backgroundColor: 'rgba(0, 0, 0, 0.3)',
    borderRadius: TOKENS.radii.md,
    padding: 3,
    marginBottom: TOKENS.spacing.md,
  },
  dirBtn: {
    flex: 1,
    paddingVertical: 8,
    borderRadius: TOKENS.radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
  },
  dirBtnActive: {
    backgroundColor: TOKENS.colors.cardElevated,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
  },
  dirBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  dirBtnTextActive: {
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.semiBold,
  },
  inputRow: {
    flexDirection: 'row',
  },
  input: {
    backgroundColor: TOKENS.colors.cardElevated,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    paddingHorizontal: TOKENS.spacing.md,
    height: 46,
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
  },
  methodToggle: {
    flexDirection: 'row',
    backgroundColor: 'rgba(0, 0, 0, 0.3)',
    borderRadius: TOKENS.radii.md,
    padding: 2,
    height: 46,
  },
  methodBtn: {
    flex: 1,
    borderRadius: TOKENS.radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
  },
  methodBtnActive: {
    backgroundColor: TOKENS.colors.cardElevated,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
  },
  methodText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  methodTextActive: {
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.semiBold,
  },
  errorText: {
    color: TOKENS.colors.bad,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    marginTop: 6,
  },
  recordBtn: {
    marginTop: TOKENS.spacing.md,
    height: 46,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.lime,
    alignItems: 'center',
    justifyContent: 'center',
  },
  recordBtnText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: '#000000',
  },
  historySection: {
    marginTop: TOKENS.spacing.xl,
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    padding: TOKENS.spacing.lg,
  },
  historyRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 10,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
  },
  historyIcon: {
    width: 28,
    height: 28,
    borderRadius: 14,
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: TOKENS.spacing.md,
  },
  historyIconText: {
    fontSize: 14,
    fontFamily: TOKENS.fonts.semiBold,
  },
  historyDetails: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  historyNote: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  historySub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
    ...TABULAR_NUMS,
  },
  historyAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.sm,
    ...TABULAR_NUMS,
  },
  deleteBtn: {
    width: 28,
    height: 28,
    alignItems: 'center',
    justifyContent: 'center',
  },
  deleteBtnText: {
    color: TOKENS.colors.textWhite30,
    fontSize: 16,
  },
  removeAssetBtn: {
    marginTop: TOKENS.spacing.xxl,
    paddingVertical: TOKENS.spacing.md,
    alignItems: 'center',
  },
  removeAssetText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.bad,
  },
  emptyText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    textAlign: 'center',
    paddingVertical: TOKENS.spacing.md,
  },
})
