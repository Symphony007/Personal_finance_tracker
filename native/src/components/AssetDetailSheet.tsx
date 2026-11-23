/**
 * AssetDetailSheet component: Bottom sheet for reviewing an asset,
 * recording transactions, viewing transaction history, and deleting items with undo toast.
 */

import React, { useState } from 'react'
import {
  View,
  Text,
  TextInput,
  StyleSheet,
  Pressable,
  ScrollView,
  Modal,
  Alert,
  KeyboardAvoidingView,
  Platform,
} from 'react-native'
import { TOKENS, TABULAR_NUMS } from '../theme/tokens'
import { Holding, ASSET_TYPE_LABELS } from '../modules/portfolio'
import { formatPaise, parsePaise } from '../modules/money'
import { Delta } from './Delta'
import { usePortfolio } from '../data/context'
import { useToast } from './Toast'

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
  const [date, setDate] = useState(new Date().toISOString().slice(0, 10))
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
      note: note.trim() || (dir === 'spent' ? 'Investment' : 'Withdrawal'),
    })

    // Reset fields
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
      message: `Deleted ${formatPaise(tx.amountPaise)} transaction`,
      actionLabel: 'Undo',
      onAction: async () => {
        await restoreInvestmentTx(tx)
      },
      durationMs: 5000,
    })
  }

  const handleRemoveAsset = () => {
    Alert.alert(
      'Remove Asset',
      `Are you sure you want to remove "${holding.name}" and all its transaction history?`,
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
        <Pressable style={styles.scrim} onPress={onClose} />
        <View style={styles.sheet}>
          <View style={styles.handle} />

          <View style={styles.header}>
            <View style={styles.headerTitles}>
              <View style={styles.typeBadgeRow}>
                <Text style={styles.assetTypeLabel}>{ASSET_TYPE_LABELS[holding.type]}</Text>
                <View style={styles.demoBadge}>
                  <Text style={styles.demoBadgeText}>Demo</Text>
                </View>
              </View>
              <Text style={styles.assetName} numberOfLines={2}>
                {holding.name}
              </Text>
            </View>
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
                  {holding.units.toLocaleString('en-IN', { maximumFractionDigits: 4 })} units @{' '}
                  {formatPaise(holding.pricePaise)}
                </Text>
              </View>
            )}

            {/* Record Transaction Form */}
            <View style={styles.formSection}>
              <Text style={styles.sectionHeading}>Record transaction</Text>

              {/* Direction Toggle */}
              <View style={styles.dirToggleRow}>
                <Pressable
                  onPress={() => setDir('spent')}
                  style={[styles.dirBtn, dir === 'spent' && styles.dirBtnActive]}
                >
                  <Text style={[styles.dirBtnText, dir === 'spent' && styles.dirBtnTextActive]}>
                    {isSavings ? 'Deposit' : 'Bought / Invested'}
                  </Text>
                </Pressable>
                <Pressable
                  onPress={() => setDir('received')}
                  style={[styles.dirBtn, dir === 'received' && styles.dirBtnActive]}
                >
                  <Text style={[styles.dirBtnText, dir === 'received' && styles.dirBtnTextActive]}>
                    {isSavings ? 'Withdraw' : 'Sold / Received'}
                  </Text>
                </Pressable>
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
                  <Pressable
                    onPress={() => setMethod('upi')}
                    style={[styles.methodBtn, method === 'upi' && styles.methodBtnActive]}
                  >
                    <Text style={[styles.methodText, method === 'upi' && styles.methodTextActive]}>
                      UPI
                    </Text>
                  </Pressable>
                  <Pressable
                    onPress={() => setMethod('cash')}
                    style={[styles.methodBtn, method === 'cash' && styles.methodBtnActive]}
                  >
                    <Text style={[styles.methodText, method === 'cash' && styles.methodTextActive]}>
                      Cash
                    </Text>
                  </Pressable>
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

              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Save transaction"
                onPress={handleRecordTransaction}
                style={({ pressed }) => [styles.recordBtn, pressed && styles.buttonPressed]}
              >
                <Text style={styles.recordBtnText}>Record transaction</Text>
              </Pressable>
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
                          {tx.method.toUpperCase()} · {tx.date}
                          {isPriced && tx.units ? ` · ${tx.units.toFixed(3)} units` : ''}
                        </Text>
                      </View>
                      <Text style={styles.historyAmount}>
                        {isSpent ? '-' : '+'}
                        {formatPaise(tx.amountPaise)}
                      </Text>
                      <Pressable
                        accessibilityRole="button"
                        accessibilityLabel="Delete transaction"
                        onPress={() => handleDeleteTx(tx.id)}
                        style={({ pressed }) => [styles.deleteBtn, pressed && styles.buttonPressed]}
                      >
                        <Text style={styles.deleteBtnText}>×</Text>
                      </Pressable>
                    </View>
                  )
                })
              )}
            </View>

            {/* Remove Asset */}
            <Pressable
              accessibilityRole="button"
              accessibilityLabel="Remove asset"
              onPress={handleRemoveAsset}
              style={({ pressed }) => [styles.removeAssetBtn, pressed && styles.buttonPressed]}
            >
              <Text style={styles.removeAssetText}>Remove asset and history</Text>
            </Pressable>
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
    maxHeight: '90%',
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
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.xl,
    paddingBottom: TOKENS.spacing.md,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
  },
  headerTitles: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  typeBadgeRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: TOKENS.spacing.xs,
  },
  assetTypeLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    textTransform: 'uppercase',
  },
  demoBadge: {
    backgroundColor: 'rgba(255, 255, 255, 0.1)',
    borderRadius: 4,
    paddingHorizontal: 5,
    paddingVertical: 1,
  },
  demoBadgeText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 9,
    color: TOKENS.colors.textWhite60,
  },
  assetName: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.text,
    marginTop: 2,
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
  statsCard: {
    flexDirection: 'row',
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    justifyContent: 'space-between',
  },
  statCol: {
    flex: 1,
  },
  statLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    marginBottom: 4,
  },
  statValue: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  priceSubBar: {
    marginTop: TOKENS.spacing.xs,
    paddingHorizontal: 2,
  },
  priceSubText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite60,
  },
  formSection: {
    marginTop: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.lg,
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  sectionHeading: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.textWhite60,
    marginBottom: TOKENS.spacing.md,
  },
  dirToggleRow: {
    flexDirection: 'row',
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.md,
    padding: 3,
    marginBottom: TOKENS.spacing.sm,
    minHeight: 44,
  },
  dirBtn: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.sm,
    height: 38,
  },
  dirBtnActive: {
    backgroundColor: 'rgba(255, 255, 255, 0.16)',
  },
  dirBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  dirBtnTextActive: {
    color: TOKENS.colors.text,
  },
  inputRow: {
    flexDirection: 'row',
    alignItems: 'center',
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
  methodToggle: {
    flexDirection: 'row',
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.md,
    padding: 3,
    minHeight: 48,
    alignItems: 'center',
  },
  methodBtn: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.sm,
    height: 42,
  },
  methodBtnActive: {
    backgroundColor: 'rgba(255, 255, 255, 0.16)',
  },
  methodText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  methodTextActive: {
    color: TOKENS.colors.text,
  },
  errorText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.bad,
    marginTop: 4,
  },
  recordBtn: {
    marginTop: TOKENS.spacing.md,
    minHeight: 48,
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
    paddingTop: TOKENS.spacing.lg,
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  emptyText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    paddingVertical: TOKENS.spacing.md,
  },
  historyRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: TOKENS.spacing.sm,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
    minHeight: 44,
  },
  historyIcon: {
    width: 24,
    alignItems: 'center',
    justifyContent: 'center',
  },
  historyIconText: {
    fontSize: 16,
    fontFamily: TOKENS.fonts.semiBold,
  },
  historyDetails: {
    flex: 1,
    marginHorizontal: TOKENS.spacing.sm,
  },
  historyNote: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  historySub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  historyAmount: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.sm,
    ...TABULAR_NUMS,
  },
  deleteBtn: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  deleteBtnText: {
    fontSize: 20,
    color: TOKENS.colors.textWhite30,
    lineHeight: 22,
  },
  removeAssetBtn: {
    marginTop: TOKENS.spacing.xl,
    minHeight: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  removeAssetText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.bad,
  },
  buttonPressed: {
    opacity: 0.8,
  },
})
