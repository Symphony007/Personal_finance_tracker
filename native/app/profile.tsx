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
              <Text style={styles.avatarLargeText}>{initial}</Text>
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
              <Text style={styles.gridValue}>{expenses.length}</Text>
              <Text style={styles.gridLabel}>Expenses</Text>
            </View>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue}>{assets.length}</Text>
              <Text style={styles.gridLabel}>Assets</Text>
            </View>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue}>{formatPaise(totals.valuePaise)}</Text>
              <Text style={styles.gridLabel}>Net worth</Text>
            </View>
            <View style={styles.gridItem}>
              <Text style={styles.gridValue}>{Object.keys(learned).length}</Text>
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

          {/* Accessibility & Performance */}
          <Section title="Display & motion">
            <View style={styles.card}>
              <View style={styles.switchRow}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Reduce effects</Text>
                  <Text style={styles.rowSub}>
                    Disables blurs, glows, and parallax for lightweight 60fps performance.
                  </Text>
                </View>
                <Switch
                  value={profile.reduceEffects}
                  onValueChange={handleToggleReduceEffects}
                  trackColor={{ false: 'rgba(255, 255, 255, 0.1)', true: TOKENS.colors.lime }}
                  thumbColor="#ffffff"
                />
              </View>
            </View>
          </Section>

          {/* Demo Controls Section */}
          <Section title="Demo controls">
            <View style={styles.card}>
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Reset demo data"
                onPress={handleResetDemoData}
                haptic="medium"
                style={styles.actionRow}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Reset demo data</Text>
                  <Text style={styles.actionSub}>Restores all mock data, transactions, and holdings</Text>
                </View>
                <Text style={styles.actionBadgeLime}>Reset</Text>
              </ScalePressable>

              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Clear demo data"
                onPress={handleClearDemoData}
                haptic="heavy"
                style={[
                  styles.actionRow,
                  styles.rowBorder,
                ]}
              >
                <View style={styles.actionDetails}>
                  <Text style={[styles.actionTitle, { color: TOKENS.colors.bad }]}>
                    Clear demo data
                  </Text>
                  <Text style={styles.actionSub}>
                    Empties all lists to review empty states
                  </Text>
                </View>
                <Text style={styles.actionBadgeBad}>Clear</Text>
              </ScalePressable>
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
    paddingHorizontal: TOKENS.spacing.xl,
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
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    borderWidth: 1.5,
    borderColor: TOKENS.colors.lime,
    alignItems: 'center',
    justifyContent: 'center',
    marginBottom: TOKENS.spacing.md,
  },
  avatarLargeText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 28,
    color: TOKENS.colors.lime,
  },
  demoChip: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: TOKENS.colors.surfaceRaised,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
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
    fontSize: TOKENS.fontSizes.xl,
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
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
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
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  gridLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  card: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  cardDesc: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    paddingHorizontal: TOKENS.spacing.lg,
    paddingTop: TOKENS.spacing.md,
    paddingBottom: 4,
  },
  inputWithPrefix: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
    paddingBottom: TOKENS.spacing.md,
    paddingTop: 4,
  },
  currencyPrefix: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.lime,
    marginRight: 6,
  },
  fieldInput: {
    flex: 1,
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.text,
    paddingVertical: 8,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: TOKENS.spacing.lg,
  },
  switchTextContainer: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  rowTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  rowSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  actionRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.lg,
    paddingVertical: 14,
  },
  actionDetails: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  actionTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  actionSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  actionBadgeLime: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.lime,
  },
  actionBadgeBad: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.bad,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  rowDisabled: {
    opacity: 0.5,
  },
  actionTitleDisabled: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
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
    fontSize: 10,
    color: TOKENS.colors.textWhite30,
  },
})
