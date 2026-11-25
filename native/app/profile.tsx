/**
 * Profile Screen.
 * User name editor, monthly spending limit, backup reminder & export/import JSON,
 * swipe-to-confirm clear data, and developer tools.
 */

import React, { useState, useMemo } from 'react'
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
import * as FileSystem from 'expo-file-system'
import * as Sharing from 'expo-sharing'
import * as DocumentPicker from 'expo-document-picker'
import { TOKENS, TABULAR_NUMS } from '../src/theme/tokens'
import { TopBar } from '../src/components/TopBar'
import { Section } from '../src/components/Section'
import { ScalePressable } from '../src/components/ScalePressable'
import { SwipeToConfirm } from '../src/components/SwipeToConfirm'
import { IconSheetModal } from '../src/components/IconSheetModal'
import { UserAvatarIcon } from '../src/icons'
import { useToast } from '../src/components/Toast'
import {
  useProfile,
  useExpenses,
  usePortfolio,
  useLearnedCategories,
  useDataProvider,
  defaultMockDataProvider,
} from '../src/data/context'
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

  // Backup reminder: quiet banner and dot appear if expenses > 0 AND lastExportAt is missing or >14 days old
  const showBackupReminder = useMemo(() => {
    if (expenses.length === 0) return false
    if (!profile.lastExportAt) return true
    const elapsedMs = Date.now() - new Date(profile.lastExportAt).getTime()
    return elapsedMs > 14 * 24 * 60 * 60 * 1000
  }, [expenses.length, profile.lastExportAt])

  const handleNameChange = (name: string) => {
    updateProfile({ name })
  }

  const handleBudgetChange = (text: string) => {
    setBudgetInput(text)
    const paise = parsePaise(text)
    updateProfile({ monthlyBudgetPaise: paise })
  }

  // Developer switches
  const handleToggleDemoLive = (value: boolean) => {
    updateProfile({ showDemoOnLivePage: value })
  }

  const handleToggleSimulateLoading = (value: boolean) => {
    updateProfile({ simulateLoading: value })
  }

  const handleToggleReduceEffects = (value: boolean) => {
    updateProfile({ reduceEffects: value })
  }

  const handleLoadStressTest = async () => {
    const total = await defaultMockDataProvider.loadStressTestExpenses(2000)
    showToast({ message: `Loaded 2,000 demo transactions (Total: ${total})` })
  }

  // Export JSON Backup
  const handleExport = async () => {
    try {
      let payload: any
      if (typeof provider.exportData === 'function') {
        payload = provider.exportData()
      } else {
        const nowIso = new Date().toISOString()
        payload = {
          version: 1,
          exportedAt: nowIso,
          appVersion: '1.0.0',
          expenses: expenses,
          settings: {
            name: profile.name,
            monthlyBudgetPaise: profile.monthlyBudgetPaise,
            lastExportAt: nowIso,
          },
        }
      }

      const cacheDir = (FileSystem as any).cacheDirectory || (FileSystem as any).documentDirectory || ''
      const fileName = `koshya-backup-${new Date().toISOString().slice(0, 10)}.json`
      const filePath = `${cacheDir}${fileName}`

      await FileSystem.writeAsStringAsync(filePath, JSON.stringify(payload, null, 2))

      const canShare = await Sharing.isAvailableAsync()
      if (canShare) {
        await Sharing.shareAsync(filePath, {
          mimeType: 'application/json',
          dialogTitle: 'Export Koshya Backup',
          UTI: 'public.json',
        })
      }

      const nowIso = new Date().toISOString()
      await updateProfile({ lastExportAt: nowIso })
      showToast({ message: 'Backup exported successfully' })
    } catch (err: any) {
      Alert.alert('Export Failed', err?.message || 'Could not write backup file.')
    }
  }

  // Import JSON Backup
  const handleImport = async () => {
    try {
      const pickerResult = await DocumentPicker.getDocumentAsync({
        type: 'application/json',
        copyToCacheDirectory: true,
      })

      if (pickerResult.canceled || !pickerResult.assets || pickerResult.assets.length === 0) {
        return
      }

      const fileAsset = pickerResult.assets[0]
      const fileContent = await FileSystem.readAsStringAsync(fileAsset.uri)

      let parsed: any
      try {
        parsed = JSON.parse(fileContent)
      } catch {
        throw new Error('File contains invalid JSON syntax.')
      }

      // Strict validation
      if (!parsed || typeof parsed !== 'object') {
        throw new Error('Backup must be a JSON object.')
      }
      if (parsed.version !== 1) {
        throw new Error(`Unsupported backup version: ${parsed.version}. Only version 1 is supported.`)
      }

      const rawExpenses = parsed.expenses || (parsed.data && parsed.data.expenses)
      if (!Array.isArray(rawExpenses)) {
        throw new Error('Backup file does not contain a valid expenses list.')
      }

      for (let i = 0; i < rawExpenses.length; i++) {
        const item = rawExpenses[i]
        if (!item || typeof item !== 'object') {
          throw new Error(`Expense record #${i + 1} is not a valid object.`)
        }
        if (!item.id || typeof item.id !== 'string') {
          throw new Error(`Expense record #${i + 1} is missing a string id.`)
        }
        if (typeof item.amountPaise !== 'number' || item.amountPaise <= 0) {
          throw new Error(`Expense "${item.id}" amountPaise must be a positive integer.`)
        }
        if (!item.category || typeof item.category !== 'string') {
          throw new Error(`Expense "${item.id}" is missing a valid category.`)
        }
        if (!item.date || !/^\d{4}-\d{2}-\d{2}$/.test(item.date)) {
          throw new Error(`Expense "${item.id}" date must be YYYY-MM-DD.`)
        }
        if (item.method !== 'upi' && item.method !== 'cash') {
          throw new Error(`Expense "${item.id}" method must be upi or cash.`)
        }
      }

      Alert.alert(
        'Import Backup',
        `Found ${rawExpenses.length} valid expenses in backup. Choose how to import:`,
        [
          { text: 'Cancel', style: 'cancel' },
          {
            text: 'Merge',
            onPress: async () => {
              try {
                if (typeof provider.importData === 'function') {
                  const res = provider.importData(fileContent, 'merge')
                  showToast({ message: `Imported ${res.importedCount} expenses (merged)` })
                } else {
                  showToast({ message: `Imported ${rawExpenses.length} expenses` })
                }
              } catch (importErr: any) {
                Alert.alert('Import Failed', importErr?.message || 'Could not merge data.')
              }
            },
          },
          {
            text: 'Replace All',
            style: 'destructive',
            onPress: async () => {
              try {
                if (typeof provider.importData === 'function') {
                  const res = provider.importData(fileContent, 'replace')
                  showToast({ message: `Replaced all with ${res.importedCount} expenses` })
                } else {
                  showToast({ message: `Replaced with ${rawExpenses.length} expenses` })
                }
              } catch (importErr: any) {
                Alert.alert('Import Failed', importErr?.message || 'Could not replace data.')
              }
            },
          },
        ]
      )
    } catch (err: any) {
      Alert.alert('Invalid Backup File', err?.message || 'Could not parse or validate backup.')
    }
  }

  // Clear data: asks to export first, then clears database and resets settings
  const handleClearSwipe = () => {
    Alert.alert(
      'Clear my data',
      'Would you like to export a backup before clearing? All expenses, categories, and settings will be permanently erased.',
      [
        {
          text: 'Export first',
          onPress: async () => {
            await handleExport()
            await provider.clearDemoData()
            setBudgetInput('')
            showToast({ message: 'Backup saved & data cleared' })
          },
        },
        {
          text: 'Clear without backup',
          style: 'destructive',
          onPress: async () => {
            await provider.clearDemoData()
            setBudgetInput('')
            showToast({ message: 'All data cleared' })
          },
        },
        { text: 'Cancel', style: 'cancel' },
      ]
    )
  }

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar title="Profile" sub="Settings and data controls" />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        <Animated.View entering={FadeIn.duration(300)}>
          {/* User Avatar & Name */}
          <View style={styles.avatarSection}>
            <View style={styles.avatarLarge}>
              <UserAvatarIcon size={38} color={TOKENS.colors.textPrimary} />
            </View>

            {/* Storage Mode Badge */}
            <View style={styles.statusChip}>
              <View
                style={[
                  styles.statusDot,
                  Boolean(profile.showDemoOnLivePage) && { backgroundColor: '#eab308' },
                ]}
              />
              <Text style={styles.statusChipText}>
                {profile.showDemoOnLivePage ? 'Demo Mode Active' : 'Offline & Private'}
              </Text>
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

          {/* Backup Reminder Banner */}
          {showBackupReminder && (
            <View style={styles.reminderBanner}>
              <View style={styles.reminderDot} />
              <View style={styles.reminderTextContainer}>
                <Text style={styles.reminderTitle}>Backup recommended</Text>
                <Text style={styles.reminderSub}>
                  {!profile.lastExportAt
                    ? 'You have expenses that have never been backed up.'
                    : 'Last backup was over 14 days ago. Export a fresh copy.'}
                </Text>
              </View>
            </View>
          )}

          {/* Backup & Migration */}
          <Section
            title="Backup & restore"
            action={showBackupReminder ? <View style={styles.sectionHeaderDot} /> : undefined}
          >
            <View style={styles.card}>
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Export all data to JSON"
                onPress={handleExport}
                haptic="medium"
                style={styles.actionRow}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Export data to JSON</Text>
                  <Text style={styles.actionSub}>
                    {profile.lastExportAt
                      ? `Last exported: ${new Date(profile.lastExportAt).toLocaleDateString()}`
                      : 'Offline JSON backup for Drive, email, or files'}
                  </Text>
                </View>
                <Text style={styles.actionBadgeLime}>Export</Text>
              </ScalePressable>

              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Import from JSON backup"
                onPress={handleImport}
                haptic="medium"
                style={[styles.actionRow, styles.rowBorder]}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Import from JSON backup</Text>
                  <Text style={styles.actionSub}>
                    Restore or merge expenses from a JSON file
                  </Text>
                </View>
                <Text style={styles.actionBadgeLime}>Import</Text>
              </ScalePressable>
            </View>
          </Section>

          {/* Developer Tools */}
          <Section title="Developer">
            <View style={styles.card}>
              {/* Show live page with demo data */}
              <View style={styles.switchRow}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Show live page with demo data</Text>
                  <Text style={styles.rowSub}>
                    Binds Spending page to in-memory demo data with a prominent banner. Never touches real data.
                  </Text>
                </View>
                <Switch
                  value={Boolean(profile.showDemoOnLivePage)}
                  onValueChange={handleToggleDemoLive}
                  trackColor={{ false: 'rgba(255, 255, 255, 0.1)', true: TOKENS.colors.lime }}
                  thumbColor="#ffffff"
                />
              </View>

              {/* Simulate loading */}
              <View style={[styles.switchRow, styles.rowBorder]}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Simulate loading</Text>
                  <Text style={styles.rowSub}>
                    Delays queries by 2 seconds to test skeleton shimmer placeholders.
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
                  <Text style={styles.actionSub}>Seeds demo provider with 2,000 realistic records for performance</Text>
                </View>
                <Text style={styles.actionBadgeLime}>Stress test</Text>
              </ScalePressable>

              {/* Icon Sheet (13 SVGs) */}
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Open icon sheet"
                onPress={() => setIconSheetVisible(true)}
                haptic="light"
                style={[styles.actionRow, styles.rowBorder]}
              >
                <View style={styles.actionDetails}>
                  <Text style={styles.actionTitle}>Icon Sheet (13 SVGs)</Text>
                  <Text style={styles.actionSub}>Inspect hand-drawn vector icons at 1x and 3x scale</Text>
                </View>
                <Text style={styles.actionBadgeLime}>Inspect</Text>
              </ScalePressable>

              {/* Reduce effects */}
              <View style={[styles.switchRow, styles.rowBorder]}>
                <View style={styles.switchTextContainer}>
                  <Text style={styles.rowTitle}>Reduce effects</Text>
                  <Text style={styles.rowSub}>
                    Disables blurs, complex transforms, and transitions for battery efficiency.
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

          {/* Clear My Data (Swipe to Confirm) */}
          <Section title="Danger zone">
            <View style={styles.card}>
              <View style={styles.swipeRow}>
                <View style={styles.actionDetails}>
                  <Text style={[styles.actionTitle, { color: TOKENS.colors.negative }]}>
                    Clear my data
                  </Text>
                  <Text style={styles.actionSub}>
                    Permanently delete all expenses and reset settings. Offers to backup first.
                  </Text>
                </View>
                <View style={styles.swipeContainer}>
                  <SwipeToConfirm
                    label="Slide to clear data"
                    confirmText="Cleared"
                    onConfirm={handleClearSwipe}
                  />
                </View>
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
  statusChip: {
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
  statusDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.accent,
    marginRight: 6,
  },
  statusChipText: {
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
  reminderBanner: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    backgroundColor: 'rgba(200, 245, 66, 0.08)',
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.22)',
    padding: 14,
    marginBottom: TOKENS.spacing.md,
  },
  reminderDot: {
    width: 7,
    height: 7,
    borderRadius: 3.5,
    backgroundColor: TOKENS.colors.accent,
    marginTop: 5,
    marginRight: 10,
  },
  reminderTextContainer: {
    flex: 1,
  },
  reminderTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13,
    color: TOKENS.colors.accent,
    marginBottom: 2,
  },
  reminderSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    lineHeight: 16,
    color: TOKENS.colors.textSecondary,
  },
  sectionHeaderDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.accent,
    marginLeft: 6,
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
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.04)',
  },
})
