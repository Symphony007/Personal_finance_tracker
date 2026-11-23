/**
 * AddAssetSheet component: Bottom sheet for adding new assets.
 * Type selector, static in-app asset search list (NO network calls), and price input.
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
  KeyboardAvoidingView,
  Platform,
} from 'react-native'
import { TOKENS } from '../theme/tokens'
import { AssetType } from '../modules/portfolio'
import { parsePaise } from '../modules/money'
import { usePortfolio } from '../data/context'
import { ScalePressable } from './ScalePressable'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
} from 'react-native-reanimated'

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
  const [error, setError] = useState<string | null>(null)
  const [selectedCatalogItem, setSelectedCatalogItem] = useState(false)

  // Calming, peaceful spring animation for sheet opening without sudden jerks
  const sheetTranslateY = useSharedValue(320)

  React.useEffect(() => {
    if (visible) {
      sheetTranslateY.value = withSpring(0, { damping: 25, stiffness: 240, mass: 0.8 })
    } else {
      sheetTranslateY.value = 320
    }
  }, [visible, sheetTranslateY])

  const animatedSheetStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: sheetTranslateY.value }],
  }))

  const handleTypeChange = (newType: AssetType) => {
    setType(newType)
    setName('')
    setRef(undefined)
    setPriceInput('')
    setError(null)
    setSelectedCatalogItem(false)
  }

  const handleSelectCatalogItem = (item: { name: string; ref?: string; defaultPricePaise: number }) => {
    setName(item.name)
    setRef(item.ref)
    setPriceInput((item.defaultPricePaise / 100).toString())
    setSelectedCatalogItem(true)
    setError(null)
  }

  const handleAdd = async () => {
    if (!name.trim()) {
      setError('Please enter asset name')
      return
    }

    let pricePaise = 100 // default 1.00 for savings
    if (type !== 'savings') {
      const parsed = parsePaise(priceInput)
      if (parsed === null || parsed <= 0) {
        setError('Please enter a valid price')
        return
      }
      pricePaise = parsed
    }

    await addAsset({
      name: name.trim(),
      type,
      ref,
      manualPricePaise: pricePaise,
    })

    // Reset and close
    setName('')
    setRef(undefined)
    setPriceInput('')
    setError(null)
    onClose()
  }

  const catalog = STATIC_ASSET_CATALOG[type] || []
  const filteredCatalog =
    name.trim().length > 0 && !selectedCatalogItem
      ? catalog.filter((item) => item.name.toLowerCase().includes(name.toLowerCase()))
      : catalog.slice(0, 4)

  return (
    <Modal visible={visible} transparent animationType="fade" onRequestClose={onClose}>
      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        style={styles.backdrop}
      >
        <ScalePressable style={styles.scrim} onPress={onClose} activeOpacity={1} activeScale={1}>
          <View />
        </ScalePressable>
        <Animated.View style={[styles.sheet, animatedSheetStyle]}>
          <View style={styles.handle} />

          <View style={styles.header}>
            <Text style={styles.sheetTitle}>Add asset</Text>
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
            {/* Type Selector */}
            <View style={styles.fieldGroup}>
              <Text style={styles.label}>Asset Type</Text>
              <View style={styles.typeRow}>
                {(['mf', 'stock', 'crypto', 'savings'] as AssetType[]).map((t) => (
                  <ScalePressable
                    key={t}
                    onPress={() => handleTypeChange(t)}
                    haptic="selection"
                    style={[styles.typeBtn, type === t && styles.typeBtnActive]}
                  >
                    <Text style={[styles.typeBtnText, type === t && styles.typeBtnTextActive]}>
                      {{ mf: 'Fund', stock: 'Stock', crypto: 'Crypto', savings: 'Savings' }[t]}
                    </Text>
                  </ScalePressable>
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
                    <ScalePressable
                      key={item.name}
                      onPress={() => handleSelectCatalogItem(item)}
                      haptic="selection"
                      style={styles.catalogItem}
                    >
                      <Text style={styles.catalogItemText}>{item.name}</Text>
                      <Text style={styles.catalogItemBadge}>Select</Text>
                    </ScalePressable>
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
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Cancel"
                onPress={onClose}
                haptic="selection"
                style={styles.secondaryBtn}
              >
                <Text style={styles.secondaryBtnText}>Cancel</Text>
              </ScalePressable>

              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Add asset"
                onPress={handleAdd}
                haptic="medium"
                style={styles.primaryBtn}
              >
                <Text style={styles.primaryBtnText}>Add asset</Text>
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
  sheet: {
    backgroundColor: TOKENS.colors.sheet,
    borderTopLeftRadius: 28,
    borderTopRightRadius: 28,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.1)',
    maxHeight: '90%',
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
  typeRow: {
    flexDirection: 'row',
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    padding: 3,
    height: 44,
  },
  typeBtn: {
    flex: 1,
    borderRadius: TOKENS.radii.sm,
    alignItems: 'center',
    justifyContent: 'center',
  },
  typeBtnActive: {
    backgroundColor: TOKENS.colors.cardElevated,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
  },
  typeBtnText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  typeBtnTextActive: {
    color: TOKENS.colors.text,
    fontFamily: TOKENS.fonts.semiBold,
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
  catalogList: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    marginTop: 8,
    overflow: 'hidden',
  },
  catalogItem: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.md,
    paddingVertical: 10,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.borderSubtle,
  },
  catalogItemText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
    flex: 1,
    marginRight: 8,
  },
  catalogItemBadge: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10,
    color: TOKENS.colors.lime,
  },
  errorText: {
    color: TOKENS.colors.bad,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    marginTop: 4,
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
