/**
 * Profile Screen.
 * User name editor, demo data controls (Reset, Clear), monthly spending limit,
 * and disabled Export/Import rows ("Coming later").
 * Enhanced with ScalePressable and smooth spring physics.
 */

import React, { useState } from 'react'
import {
  View,
  Text,
  TextInput,
  StyleSheet,
  ScrollView,
  Alert,
  Switch,
} from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import Animated, { FadeIn } from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../src/theme/tokens'
import { TopBar } from '../src/components/TopBar'
import { Section } from '../src/components/Section'
import { ScalePressable } from '../src/components/ScalePressable'
import { SwipeToConfirm } from '../src/components/SwipeToConfirm'
import { IconSheetModal } from '../src/components/IconSheetModal'
import { UserAvatarIcon } from '../src/icons'
import { useToast } from '../src/components/Toast'
import { useProfile, useExpenses, usePortfolio, useLearnedCategories, useDataProvider } from '../src/data/context'
import { formatPaise, parsePaise, paiseToInputString } from '../src/modules/money'

export default function ProfileScreen() {
  const provider = useDataProvider()
  const { profile, updateProfile } = useProfile()
  const { expenses } = useExpenses()
  const { assets, totals } = usePortfolio()
  const { learned } = useLearnedCategories()

  const [budgetInput, setBudgetInput] = useState(
    profile.monthlyBudgetPaise > 0 ? paiseToInputString(profile.monthlyBudgetPaise) : ''
  )
  const [iconSheetVisible, setIconSheetVisible] = useState(false)
  const { showToast } = useToast()

  const handleNameChange = (name: string) => {
    updateProfile({ name })
  }

  const handleBudgetChange = (text: string) => {
    setBudgetInput(text)
    const paise = parsePaise(text)
    updateProfile({ monthlyBudgetPaise: paise })
  }

  const handleResetDemoData = async () => {
    Alert.alert(
      'Reset Demo Data',
      'This will reset all expenses, investments, and assets back to the populated initial demo state.',
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Reset',
          onPress: async () => {
            await provider.resetDemoData()
            setBudgetInput(paiseToInputString(4500000))
          },
        },
      ]
    )
  }

  const handleClearDemoData = async () => {
    Alert.alert(
      'Clear Demo Data',
      'This will clear all expenses, investments, and assets to let you test empty states across all screens.',
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Clear All',
          style: 'destructive',
          onPress: async () => {
            await provider.clearDemoData()
          },
        },
      ]
    )
  }

  const handleToggleReduceEffects = (value: boolean) => {
    updateProfile({ reduceEffects: value })
  }

  const handleToggleSimulateLoading = (value: boolean) => {
    updateProfile({ simulateLoading: value })
  }

  const handleToggleSimulateError = (value: boolean) => {
    updateProfile({ simulateError: value })
  }

  const handleLoadStressTest = async () => {
    const total = await provider.loadStressTestExpenses(2000)
    showToast({ message: `Loaded 2,000 transactions (Total: ${total})` })
  }

  const handleConfirmedClear = async () => {
    await provider.clearDemoData()
    showToast({ message: 'Demo data wiped clean' })
  }

  const initial = profile.name ? profile.name.trim()[0]?.toUpperCase() : '?'

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar title="Profile" sub="Settings and demo data controls" />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        <Animated.View entering={FadeIn.duration(350)}>
          {/* User Avatar & Name */}
          <View style={styles.avatarSection}>
            <View style={styles.avatarLarge}>
              <UserAvatarIcon size={38} color={TOKENS.colors.textPrimary} />
            </View>

            {/* Demo Data Chip */}
            <View style={styles.demoChip}>
              <View style={styles.demoDot} />
              <Text style={styles.demoChipText}>Demo Data Mode</Text>
            </View>

            <TextInput
              style={styles.nameInput}
              value={profile.name}
              placeholder="Your name"
              placeholderTextColor={TOKENS.colors.textWhite30}
              onChangeText={handleNameChange}
            />
            <Text style={styles.nameHint}>Tap above to edit your name</Text>
          </View>

          {/* Summary Statistics Grid */}
          <View style={styles.statsGrid}>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue} numberOfLines={1} adjustsFontSizeToFit={true}>
                {expenses.length}
              </Text>
              <Text style={styles.gridLabel}>Expenses</Text>
            </View>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue} numberOfLines={1} adjustsFontSizeToFit={true}>
                {assets.length}
              </Text>
              <Text style={styles.gridLabel}>Assets</Text>
            </View>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue} numberOfLines={1} adjustsFontSizeToFit={true}>
                {formatPaise(totals.valuePaise)}
              </Text>
              <Text style={styles.gridLabel}>Net worth</Text>
            </View>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue} numberOfLines={1} adjustsFontSizeToFit={true}>
                {Object.keys(learned).length}
              </Text>
              <Text style={styles.gridLabel}>Learned</Text>
            </View>
          </View>

          {/* Monthly Spending Limit */}
          <Section title="Monthly spending limit">
            <View style={styles.card}>
              <Text style={styles.cardDesc}>
                Optional limit. Displays a live progress ring on your Spending screen.
              </Text>
              <View style={styles.inputWithPrefix}>
                <Text style={styles.currencyPrefix}>₹</Text>
                <TextInput
                  style={styles.fieldInput}
                  placeholder="No limit set"
                  placeholderTextColor={TOKENS.colors.textWhite30}
                  keyboardType="decimal-pad"
                  value={budgetInput}
                  onChangeText={handleBudgetChange}
                />
              </View>
            </View>
          </Section>

          {/* Developer Section */}
          <Section title="Developer">
            <View style={styles.card}>
              {/* Simulate loading */}
              <View style={styles.switchRow}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Simulate loading</Text>
                  <Text style={styles.rowSub}>
                    Shows skeleton shimmer placeholders across all screens to test loading feel.
                  </Text>
                </View>
                <Switch
                  value={Boolean(profile.simulateLoading)}
                  onValueChange={handleToggleSimulateLoading}
                  trackColor={{ false: 'rgba(255, 255, 255, 0.1)', true: TOKENS.colors.lime }}
                  thumbColor="#ffffff"
                />
              </View>

              {/* Load 2,000 transactions (stress test) */}
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Load 2,000 transactions"
                onPress={handleLoadStressTest}
                haptic="medium"
                style={[styles.actionRow, styles.rowBorder]}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Load 2,000 transactions</Text>
                  <Text style={styles.actionSub}>Stress-test 120 FPS virtualization with massive volume</Text>
                </View>
                <Text style={styles.actionBadgeLime}>Stress test</Text>
              </ScalePressable>

              {/* Icon Sheet */}
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Open icon sheet"
                onPress={() => setIconSheetVisible(true)}
                haptic="light"
                style={[styles.actionRow, styles.rowBorder]}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Icon Sheet (12 SVGs)</Text>
                  <Text style={styles.actionSub}>Inspect hand-drawn vector icons at 1x and 3x scale</Text>
                </View>
                <Text style={styles.actionBadgeLime}>Inspect</Text>
              </ScalePressable>

              {/* Reduce effects */}
              <View style={[styles.switchRow, styles.rowBorder]}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Reduce effects</Text>
                  <Text style={styles.rowSub}>
                    Turns off rolling numbers, line draws, and shifts for simple 150ms fades.
                  </Text>
                </View>
                <Switch
                  value={profile.reduceEffects}
                  onValueChange={handleToggleReduceEffects}
                  trackColor={{ false: 'rgba(255, 255, 255, 0.1)', true: TOKENS.colors.lime }}
                  thumbColor="#ffffff"
                />
              </View>

              {/* Simulate sync error */}
              <View style={[styles.switchRow, styles.rowBorder]}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Simulate sync failure</Text>
                  <Text style={styles.rowSub}>
                    Forces Portfolio pull-to-refresh to fail and display a quiet error banner with Retry.
                  </Text>
                </View>
                <Switch
                  value={!!profile.simulateError}
                  onValueChange={handleToggleSimulateError}
                  trackColor={{ false: 'rgba(255, 255, 255, 0.1)', true: TOKENS.colors.negative }}
                  thumbColor="#ffffff"
                />
              </View>

              {/* Reset demo data */}
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Reset demo data"
                onPress={handleResetDemoData}
                haptic="medium"
                style={[styles.actionRow, styles.rowBorder]}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Reset demo data</Text>
                  <Text style={styles.actionSub}>Restores initial mock data and transactions</Text>
                </View>
                <Text style={styles.actionBadgeLime}>Reset</Text>
              </ScalePressable>

              {/* Clear demo data (Swipe-to-confirm) */}
              <View style={[styles.swipeRow, styles.rowBorder]}>
                <View style={styles.actionDetails}>
                  <Text style={[styles.actionTitle, { color: TOKENS.colors.negative }]}>
                    Clear demo data
                  </Text>
                  <Text style={styles.actionSub}>
                    Swipe to wipe all transactions and assets for testing empty states
                  </Text>
                </View>
                <View style={styles.swipeContainer}>
                  <SwipeToConfirm
                    label="Slide to wipe"
                    confirmText="Wiped"
                    onConfirm={handleConfirmedClear}
                  />
                </View>
              </View>
            </View>
          </Section>

          {/* Export & Import (Disabled rows) */}
          <Section title="Backup & migration">
            <View style={styles.card}>
              <View style={[styles.actionRow, styles.rowDisabled]}>
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitleDisabled}>Export all data to JSON</Text>
                  <Text style={styles.actionSubDisabled}>
                    Offline JSON backup of your mock transactions and assets
                  </Text>
                </View>
                <Text style={styles.comingLaterBadge}>Coming soon</Text>
              </View>

              <View style={[styles.actionRow, styles.rowBorder, styles.rowDisabled]}>
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitleDisabled}>Import from JSON backup</Text>
                  <Text style={styles.actionSubDisabled}>
                    Restore transactions and asset history from file
                  </Text>
                </View>
                <Text style={styles.comingLaterBadge}>Coming soon</Text>
              </View>
            </View>
          </Section>
        </Animated.View>
      </ScrollView>

      <IconSheetModal
        visible={iconSheetVisible}
        onClose={() => setIconSheetVisible(false)}
      />
    </SafeAreaView>
  )
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    paddingHorizontal: TOKENS.spacing.lg,
    paddingBottom: 110,
  },
  avatarSection: {
    alignItems: 'center',
    marginVertical: TOKENS.spacing.xl,
  },
  avatarLarge: {
    width: 72,
    height: 72,
    borderRadius: 36,
    backgroundColor: '#16191d',
    borderWidth: 1.5,
    borderColor: 'rgba(255, 255, 255, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: TOKENS.spacing.md,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.3,
    shadowRadius: 10,
    elevation: 4,
  },
  avatarLargeText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 26,
    color: '#ededec',
  },
  demoChip: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    marginBottom: TOKENS.spacing.md,
  },
  demoDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.lime,
    marginRight: 6,
  },
  demoChipText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textWhite60,
  },
  nameInput: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 22,
    color: TOKENS.colors.text,
    textAlign: 'center',
    paddingVertical: 4,
    paddingHorizontal: 12,
  },
  nameHint: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite30,
    marginTop: 2,
  },
  statsGrid: {
    flexDirection: 'row',
    backgroundColor: '#121518',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    padding: TOKENS.spacing.md,
    marginBottom: TOKENS.spacing.xl,
  },
  gridItem: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  gridValue: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 14,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  gridLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10.5,
    color: TOKENS.colors.textWhite45,
    marginTop: 3,
  },
  card: {
    backgroundColor: '#121518',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    overflow: 'hidden',
  },
  cardDesc: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textWhite45,
    paddingHorizontal: 16,
    paddingTop: 14,
    paddingBottom: 4,
  },
  inputWithPrefix: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
    paddingBottom: 14,
    paddingTop: 4,
  },
  currencyPrefix: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 16,
    color: TOKENS.colors.lime,
    marginRight: 6,
  },
  fieldInput: {
    flex: 1,
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 15,
    color: TOKENS.colors.text,
    paddingVertical: 6,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: 16,
  },
  switchTextContainer: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
    minWidth: 0,
  },
  rowTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.text,
  },
  rowSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  actionRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingVertical: 14,
  },
  swipeRow: {
    padding: 16,
    gap: 12,
  },
  swipeContainer: {
    width: '100%',
  },
  actionDetails: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
    minWidth: 0,
  },
  actionTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.text,
  },
  actionSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  actionBadgeLime: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11.5,
    color: TOKENS.colors.lime,
    flexShrink: 0,
  },
  actionBadgeBad: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11.5,
    color: TOKENS.colors.bad,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.04)',
  },
  rowDisabled: {
    opacity: 0.5,
  },
  actionTitleDisabled: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.textWhite45,
  },
  actionSubDisabled: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite30,
    marginTop: 2,
  },
  comingLaterBadge: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10.5,
    color: TOKENS.colors.textWhite30,
    flexShrink: 0,
  },
})
