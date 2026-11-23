/**
 * Profile Screen.
 * User name editor, demo data controls (Reset, Clear), monthly spending limit,
 * and disabled Export/Import rows ("Coming later").
 */

import React, { useState } from 'react'
import {
  View,
  Text,
  TextInput,
  StyleSheet,
  ScrollView,
  Pressable,
  Alert,
  Switch,
} from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { TOKENS, TABULAR_NUMS } from '../src/theme/tokens'
import { TopBar } from '../src/components/TopBar'
import { Section } from '../src/components/Section'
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
            <Pressable
              accessibilityRole="button"
              accessibilityLabel="Reset demo data"
              onPress={handleResetDemoData}
              style={({ pressed }) => [styles.actionRow, pressed && styles.rowPressed]}
            >
              <View style={styles.actionDetails}>
                <Text style={styles.actionTitle}>Reset demo data</Text>
                <Text style={styles.actionSub}>Restores all mock data, transactions, and holdings</Text>
              </View>
              <Text style={styles.actionBadgeLime}>Reset</Text>
            </Pressable>

            <Pressable
              accessibilityRole="button"
              accessibilityLabel="Clear demo data"
              onPress={handleClearDemoData}
              style={({ pressed }) => [
                styles.actionRow,
                styles.rowBorder,
                pressed && styles.rowPressed,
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
            </Pressable>
          </View>
        </Section>

        {/* Export & Import (Disabled rows) */}
        <Section title="Backup & migration">
          <View style={styles.card}>
            <View style={[styles.actionRow, styles.rowDisabled]}>
              <View style={styles.actionDetails}>
                <Text style={styles.rowTitleDisabled}>Export my data (JSON)</Text>
                <Text style={styles.rowSubDisabled}>Download full finance database</Text>
              </View>
              <Text style={styles.comingLaterBadge}>Coming later</Text>
            </View>

            <View style={[styles.actionRow, styles.rowBorder, styles.rowDisabled]}>
              <View style={styles.actionDetails}>
                <Text style={styles.rowTitleDisabled}>Import data (JSON)</Text>
                <Text style={styles.rowSubDisabled}>Restore from external file</Text>
              </View>
              <Text style={styles.comingLaterBadge}>Coming later</Text>
            </View>
          </View>
        </Section>

        <Text style={styles.footerNotice}>
          State lives in memory only. Resets when app restarts.
        </Text>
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
    paddingBottom: 60,
  },
  avatarSection: {
    alignItems: 'center',
    paddingVertical: TOKENS.spacing.lg,
  },
  avatarLarge: {
    width: 76,
    height: 76,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.lime,
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: TOKENS.colors.lime,
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.25,
    shadowRadius: 12,
    elevation: 6,
  },
  avatarLargeText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 32,
    color: '#000000',
  },
  demoChip: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.25)',
    borderRadius: TOKENS.radii.full,
    paddingHorizontal: 10,
    paddingVertical: 3,
    marginTop: TOKENS.spacing.md,
    gap: 6,
  },
  demoDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.lime,
  },
  demoChipText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.lime,
  },
  nameInput: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xl,
    color: TOKENS.colors.text,
    textAlign: 'center',
    marginTop: TOKENS.spacing.md,
    minHeight: 44,
    paddingHorizontal: TOKENS.spacing.lg,
  },
  nameHint: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  statsGrid: {
    flexDirection: 'row',
    borderTopWidth: 1,
    borderBottomWidth: 1,
    borderColor: TOKENS.colors.borderSubtle,
    paddingVertical: TOKENS.spacing.md,
    marginVertical: TOKENS.spacing.xl,
  },
  gridItem: {
    flex: 1,
    alignItems: 'center',
  },
  gridValue: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  gridLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  card: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  cardDesc: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    marginBottom: TOKENS.spacing.sm,
  },
  inputWithPrefix: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: TOKENS.colors.surface,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    borderRadius: TOKENS.radii.md,
    paddingHorizontal: TOKENS.spacing.md,
    minHeight: 48,
  },
  currencyPrefix: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.textWhite45,
    marginRight: TOKENS.spacing.xs,
  },
  fieldInput: {
    flex: 1,
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.text,
    minHeight: 48,
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    minHeight: 44,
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
    paddingVertical: TOKENS.spacing.sm,
    minHeight: 48,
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
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.lime,
  },
  actionBadgeBad: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.bad,
  },
  rowDisabled: {
    opacity: 0.6,
  },
  rowTitleDisabled: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.textWhite60,
  },
  rowSubDisabled: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite30,
    marginTop: 2,
  },
  comingLaterBadge: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10,
    color: TOKENS.colors.textWhite45,
    backgroundColor: 'rgba(255, 255, 255, 0.06)',
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderRadius: TOKENS.radii.sm,
  },
  footerNotice: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite30,
    textAlign: 'center',
    marginTop: TOKENS.spacing.xl,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  rowPressed: {
    opacity: 0.7,
  },
})
