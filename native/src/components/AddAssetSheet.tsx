/**
 * AddAssetSheet component: Bottom sheet for adding new assets.
 * Type selector, static in-app asset search list (NO network calls), and price input.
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
  KeyboardAvoidingView,
  Platform,
} from 'react-native'
import { TOKENS } from '../theme/tokens'
import { AssetType, ASSET_TYPE_LABELS } from '../modules/portfolio'
import { parsePaise } from '../modules/money'
import { usePortfolio } from '../data/context'

interface AddAssetSheetProps {
  visible: boolean
  onClose: () => void
}

// Curated static assets for in-app search (strictly NO network calls!)
const STATIC_ASSET_CATALOG: Record<AssetType, { name: string; ref?: string; defaultPricePaise: number }[]> = {
  mf: [
    { name: 'Parag Parikh Flexi Cap Fund', ref: '122639', defaultPricePaise: 8420 },
    { name: 'UTI Nifty 50 Index Fund', ref: '120716', defaultPricePaise: 19580 },
    { name: 'Mirae Asset Large Cap Fund', ref: '118834', defaultPricePaise: 11450 },
    { name: 'HDFC Mid-Cap Opportunities Fund', ref: '101625', defaultPricePaise: 16820 },
    { name: 'Quant Small Cap Fund', ref: '120823', defaultPricePaise: 24500 },
    { name: 'SBI Bluechip Fund', ref: '103504', defaultPricePaise: 9230 },
  ],
  stock: [
    { name: 'Tata Consultancy Services (TCS)', defaultPricePaise: 412000 },
    { name: 'Reliance Industries (RELIANCE)', defaultPricePaise: 298000 },
    { name: 'Infosys (INFY)', defaultPricePaise: 185000 },
    { name: 'HDFC Bank (HDFCBANK)', defaultPricePaise: 168000 },
    { name: 'ICICI Bank (ICICIBANK)', defaultPricePaise: 124000 },
    { name: 'Tata Motors (TATAMOTORS)', defaultPricePaise: 98000 },
  ],
  crypto: [
    { name: 'Bitcoin (BTC)', ref: 'bitcoin', defaultPricePaise: 789000000 },
    { name: 'Ethereum (ETH)', ref: 'ethereum', defaultPricePaise: 31000000 },
    { name: 'Solana (SOL)', ref: 'solana', defaultPricePaise: 1850000 },
    { name: 'Cardano (ADA)', ref: 'cardano', defaultPricePaise: 4500 },
    { name: 'Polygon (POL)', ref: 'matic-network', defaultPricePaise: 3800 },
  ],
  savings: [
    { name: 'HDFC Bank Savings Account', defaultPricePaise: 100 },
    { name: 'State Bank of India (SBI)', defaultPricePaise: 100 },
    { name: 'ICICI Bank Savings Account', defaultPricePaise: 100 },
    { name: 'Axis Bank Savings Account', defaultPricePaise: 100 },
    { name: 'Kotak Mahindra Bank', defaultPricePaise: 100 },
  ],
}

export function AddAssetSheet({ visible, onClose }: AddAssetSheetProps) {
  const { addAsset } = usePortfolio()

  const [type, setType] = useState<AssetType>('mf')
  const [name, setName] = useState('')
  const [ref, setRef] = useState<string | undefined>()
  const [priceInput, setPriceInput] = useState('')
  const [selectedCatalogItem, setSelectedCatalogItem] = useState(false)
  const [error, setError] = useState<string | null>(null)

  const catalog = STATIC_ASSET_CATALOG[type] || []
  const filteredCatalog = name.trim().length > 0 && !selectedCatalogItem
    ? catalog.filter((item) => item.name.toLowerCase().includes(name.toLowerCase().trim()))
    : []

  const handleSelectCatalogItem = (item: (typeof catalog)[number]) => {
    setName(item.name)
    setRef(item.ref)
    setPriceInput((item.defaultPricePaise / 100).toString())
    setSelectedCatalogItem(true)
    setError(null)
  }

  const handleTypeChange = (newType: AssetType) => {
    setType(newType)
    setName('')
    setRef(undefined)
    setPriceInput('')
    setSelectedCatalogItem(false)
    setError(null)
  }

  const handleAdd = async () => {
    if (!name.trim()) {
      setError('Please enter or select an asset name')
      return
    }

    const manualPricePaise = priceInput.trim() ? parsePaise(priceInput) : undefined

    await addAsset({
      name: name.trim(),
      type,
      ref,
      manualPricePaise,
    })

    // Reset and close
    setName('')
    setRef(undefined)
    setPriceInput('')
    setSelectedCatalogItem(false)
    setError(null)
    onClose()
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
          <View style={styles.handle} />

          <View style={styles.header}>
            <Text style={styles.sheetTitle}>Add asset</Text>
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
            {/* Type Selector */}
            <View style={styles.fieldGroup}>
              <Text style={styles.label}>Asset Type</Text>
              <View style={styles.typeRow}>
                {(['mf', 'stock', 'crypto', 'savings'] as AssetType[]).map((t) => (
                  <Pressable
                    key={t}
                    onPress={() => handleTypeChange(t)}
                    style={[styles.typeBtn, type === t && styles.typeBtnActive]}
                  >
                    <Text style={[styles.typeBtnText, type === t && styles.typeBtnTextActive]}>
                      {{ mf: 'Fund', stock: 'Stock', crypto: 'Crypto', savings: 'Savings' }[t]}
                    </Text>
                  </Pressable>
                ))}
              </View>
            </View>

            {/* Asset Name / Search */}
            <View style={styles.fieldGroup}>
              <Text style={styles.label}>Name</Text>
              <TextInput
                style={styles.input}
                placeholder={
                  type === 'crypto'
                    ? 'Search or enter coin (e.g. Bitcoin)'
                    : type === 'mf'
                    ? 'Search or enter fund (e.g. Nifty 50)'
                    : type === 'stock'
                    ? 'Search or enter stock (e.g. TCS)'
                    : 'Account name (e.g. HDFC Savings)'
                }
                placeholderTextColor={TOKENS.colors.textWhite30}
                value={name}
                onChangeText={(text) => {
                  setName(text)
                  setSelectedCatalogItem(false)
                  if (error) setError(null)
                }}
              />
              {error ? <Text style={styles.errorText}>{error}</Text> : null}

              {/* In-app static search suggestions */}
              {filteredCatalog.length > 0 && (
                <View style={styles.catalogList}>
                  {filteredCatalog.map((item) => (
                    <Pressable
                      key={item.name}
                      onPress={() => handleSelectCatalogItem(item)}
                      style={({ pressed }) => [styles.catalogItem, pressed && styles.catalogItemPressed]}
                    >
                      <Text style={styles.catalogItemText}>{item.name}</Text>
                      <Text style={styles.catalogItemBadge}>Select</Text>
                    </Pressable>
                  ))}
                </View>
              )}
            </View>

            {/* Price (if applicable) */}
            {type !== 'savings' && (
              <View style={styles.fieldGroup}>
                <Text style={styles.label}>Current Price per unit (₹)</Text>
                <TextInput
                  style={styles.input}
                  placeholder="e.g. 150.00"
                  placeholderTextColor={TOKENS.colors.textWhite30}
                  keyboardType="decimal-pad"
                  value={priceInput}
                  onChangeText={setPriceInput}
                />
              </View>
            )}

            {/* Buttons */}
            <View style={styles.actionsRow}>
              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Cancel"
                onPress={onClose}
                style={({ pressed }) => [styles.secondaryBtn, pressed && styles.buttonPressed]}
              >
                <Text style={styles.secondaryBtnText}>Cancel</Text>
              </Pressable>

              <Pressable
                accessibilityRole="button"
                accessibilityLabel="Add asset"
                onPress={handleAdd}
                style={({ pressed }) => [styles.primaryBtn, pressed && styles.buttonPressed]}
              >
                <Text style={styles.primaryBtnText}>Add asset</Text>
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
    maxHeight: '85%',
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
  typeRow: {
    flexDirection: 'row',
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.md,
    padding: 3,
    minHeight: 44,
  },
  typeBtn: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: TOKENS.radii.sm,
    height: 38,
  },
  typeBtnActive: {
    backgroundColor: 'rgba(255, 255, 255, 0.16)',
  },
  typeBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  typeBtnTextActive: {
    color: TOKENS.colors.text,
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
  catalogList: {
    marginTop: TOKENS.spacing.xs,
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  catalogItem: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.md,
    minHeight: 44,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
  },
  catalogItemPressed: {
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
  },
  catalogItemText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    flex: 1,
  },
  catalogItemBadge: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.lime,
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
