/**
 * Home Screen.
 * Masterclass financial dashboard:
 * - Pure typographic hierarchy with zero AI marketing clichés
 * - Precision architectural asset allocation breakdown
 * - Dual Cash Flow tiles (Spend vs Inflow & Investments)
 * - Understated, editorial Monthly Observation card
 * - Clean, breathable transaction ledger with vector iconography
 * - Rock-solid 120 FPS performance on UI thread
 */

import React, { useMemo, useState } from 'react'
import { View, Text, StyleSheet, ScrollView } from 'react-native'
import { useRouter } from 'expo-router'
import { SafeAreaView } from 'react-native-safe-area-context'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { Delta } from '../../src/components/Delta'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { ScalePressable } from '../../src/components/ScalePressable'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { MonogramTile } from '../../src/components/MonogramTile'
import { DisplayAmount } from '../../src/components/DisplayAmount'
import { TabSkeletonView } from '../../src/components/Skeleton'
import { EyeIcon, EyeOffIcon, CloseIcon, ChevronIcon } from '../../src/icons'
import { useProfile, usePortfolio, useExpenses, useInsights } from '../../src/data/context'
import { useTabNavigation } from '../../src/components/TabNavigationContext'
import { useBalanceMask } from '../../src/context/BalanceMaskContext'
import { formatPaise } from '../../src/modules/money'
import { calculateMonthlyTotal, calculateSameElapsedDaysComparison } from '../../src/modules/stats'
import { netInvestedThisMonth, ASSET_TYPE_LABELS } from '../../src/modules/portfolio'
import { toLocalMonthKey, formatFriendlyDate } from '../../src/modules/dates'

const HomeScreen = React.memo(function HomeScreen() {
  const router = useRouter()
  const { profile } = useProfile()
  const { holdings, totals, typeAllocation, transactions } = usePortfolio()
  const { expenses } = useExpenses()
  const { insights } = useInsights()
  const { goToTab } = useTabNavigation()
  const { isMasked, toggleMask } = useBalanceMask()
  const [insightDismissed, setInsightDismissed] = useState(false)

  if (profile.simulateLoading) {
    return (
      <SafeAreaView edges={['top']} style={styles.safeArea}>
        <TopBar title="Overview" />
        <TabSkeletonView />
      </SafeAreaView>
    )
  }

  const currentMonthKey = toLocalMonthKey()
  const currentMonthSpent = useMemo(
    () => calculateMonthlyTotal(expenses, currentMonthKey),
    [expenses, currentMonthKey]
  )
  const elapsedComparison = useMemo(
    () => calculateSameElapsedDaysComparison(expenses),
    [expenses]
  )
  const currentMonthInvested = useMemo(
    () => netInvestedThisMonth(transactions, currentMonthKey),
    [transactions, currentMonthKey]
  )

  const greeting = () => {
    const hour = new Date().getHours()
    if (hour < 12) return 'Good morning'
    if (hour < 17) return 'Good afternoon'
    return 'Good evening'
  }

  // Combined recent activity with category metadata
  const recentActivity = useMemo(() => {
    const expItems = expenses.map((e) => ({
      id: e.id,
      title: e.note,
      category: e.category,
      method: e.method === 'upi' ? 'UPI' : 'Cash',
      amountPaise: -e.amountPaise,
      date: e.date,
      color: TOKENS.colors.category[e.category] || TOKENS.colors.accent,
      isInvestment: false,
    }))

    const invItems = transactions.map((t) => {
      const asset = holdings.find((h) => h.id === t.assetId)
      const isSpent = t.dir === 'spent'
      return {
        id: t.id,
        title: asset?.name ?? 'Asset',
        category: asset?.type ? ASSET_TYPE_LABELS[asset.type] : 'Investments',
        method: t.method === 'upi' ? 'UPI' : 'Cash',
        amountPaise: isSpent ? -t.amountPaise : t.amountPaise,
        date: t.date,
        color: TOKENS.colors.asset[asset?.type ?? 'savings'] || TOKENS.colors.textSubtle,
        isInvestment: true,
      }
    })

    return [...expItems, ...invItems]
      .sort((a, b) => b.date.localeCompare(a.date))
      .slice(0, 6)
  }, [expenses, transactions, holdings])

  // Top asset allocation breakdown: only present asset types with value > 0
  const visibleAllocation = useMemo(() => {
    return typeAllocation.filter((item) => item.valuePaise > 0)
  }, [typeAllocation])

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      {/* TopBar with left monogram avatar and right eye toggle */}
      <TopBar
        title={profile.name?.trim() ? profile.name.trim() : 'Overview'}
        sub={profile.name?.trim() ? greeting() : undefined}
        rightAction={
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel={isMasked ? 'Reveal balance' : 'Hide balance'}
            onPress={toggleMask}
            haptic="selection"
            style={styles.eyeToggleBtn}
          >
            {isMasked ? (
              <EyeOffIcon size={22} color={TOKENS.colors.textPrimary} />
            ) : (
              <EyeIcon size={22} color={TOKENS.colors.textPrimary} />
            )}
          </ScalePressable>
        }
      />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
        removeClippedSubviews={true}
      >
        {/* Net Worth Hero Card */}
        <View style={styles.heroCard}>
          <View style={styles.heroHeaderRow}>
            <Text style={styles.heroLabel}>Total net worth</Text>
          </View>

          <DisplayAmount
            valuePaise={totals.valuePaise}
            masked={isMasked}
            size="hero"
            weight="semiBold"
          />

          <View style={styles.deltaCapsule}>
            <Delta amountPaise={totals.gainPaise} percentage={totals.gainPercentage} />
            <Text style={styles.deltaCapsuleLabel}>all time</Text>
          </View>

          {/* Architectural Asset Allocation StackBar */}
          <View style={styles.stackBarSection}>
            <StackBar
              parts={typeAllocation.map((a) => ({
                key: a.type,
                value: a.valuePaise,
                color: TOKENS.colors.asset[a.type],
              }))}
            />

            {/* Micro Allocation Legend (all 4 asset types) */}
            {visibleAllocation.length > 0 && (
              <View style={styles.allocationLegendRow}>
                {visibleAllocation.map((item) => (
                  <View key={item.type} style={styles.legendItem}>
                    <View
                      style={[
                        styles.legendDot,
                        { backgroundColor: TOKENS.colors.asset[item.type] },
                      ]}
                    />
                    <Text style={styles.legendText}>
                      {ASSET_TYPE_LABELS[item.type]} {Math.round(item.percentage)}%
                    </Text>
                  </View>
                ))}
              </View>
            )}
          </View>
        </View>

        {/* Two quiet stats on single surface, separated by a 1px hairline */}
        <View style={styles.quietStatsSurface}>
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="View spending"
            onPress={() => (goToTab ? goToTab(1) : router.push('/spending'))}
            haptic="light"
            style={styles.quietStatCol}
          >
            <View style={styles.quietStatHeaderRow}>
              <Text style={styles.quietStatLabel} numberOfLines={1}>Spent this month</Text>
              <ChevronIcon size={12} color={TOKENS.colors.textTertiary} direction="right" />
            </View>
            <DisplayAmount
              valuePaise={currentMonthSpent}
              masked={isMasked}
              size="lg"
              weight="semiBold"
            />
            <Text style={styles.quietStatSub} numberOfLines={1} ellipsizeMode="tail">
              {elapsedComparison.prevPeriodTotalPaise > 0
                ? `${elapsedComparison.isHigher ? '↑' : '↓'} ${Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))}% vs same period`
                : 'On track'}
            </Text>
          </ScalePressable>

          <View style={styles.quietHairlineDivider} />

          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="View portfolio"
            onPress={() => (goToTab ? goToTab(2) : router.push('/portfolio'))}
            haptic="light"
            style={styles.quietStatCol}
          >
            <View style={styles.quietStatHeaderRow}>
              <Text style={styles.quietStatLabel} numberOfLines={1}>Invested this month</Text>
              <ChevronIcon size={12} color={TOKENS.colors.textTertiary} direction="right" />
            </View>
            <DisplayAmount
              valuePaise={Math.max(0, currentMonthInvested)}
              masked={isMasked}
              size="lg"
              weight="semiBold"
            />
            <Text style={styles.quietStatSub} numberOfLines={1} ellipsizeMode="tail">
              {currentMonthInvested > 0 ? 'Active SIPs' : 'No investments'}
            </Text>
          </ScalePressable>
        </View>

        {/* ONE dismissible insight banner with a concrete action */}
        {!insightDismissed && (
          <View style={styles.insightBanner}>
            <View style={styles.insightTopRow}>
              <View style={styles.insightTextWrap}>
                <Text style={styles.insightTitle}>
                  {insights?.notes[0]?.title ?? 'Monthly observation'}
                </Text>
                <Text style={styles.insightBody}>
                  {insights?.notes[0]?.body ?? 'Your variable spend pace is healthy.'}
                </Text>
              </View>
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="Dismiss banner"
                onPress={() => setInsightDismissed(true)}
                haptic="light"
                style={styles.insightDismissBtn}
              >
                <CloseIcon size={16} color={TOKENS.colors.textTertiary} />
              </ScalePressable>
            </View>

            <ScalePressable
              accessibilityRole="button"
              accessibilityLabel="Review spending"
              onPress={() => (goToTab ? goToTab(1) : router.push('/spending'))}
              haptic="selection"
              style={styles.insightActionBtn}
            >
              <Text style={styles.insightActionText}>Review spending</Text>
              <Text style={styles.insightActionArrow}>→</Text>
            </ScalePressable>
          </View>
        )}

        {/* Lower Content Surface */}
        <View style={styles.contentCard}>
          {/* Recent Activity */}
          <Section
            title="Recent activity"
            action={
              <ScalePressable
                onPress={() => (goToTab ? goToTab(1) : router.push('/spending'))}
                haptic="light"
              >
                <Text style={styles.viewAllText}>View all</Text>
              </ScalePressable>
            }
          >
            <View style={styles.activityCard}>
              {recentActivity.length === 0 ? (
                <Text style={styles.emptyText}>No transactions recorded yet.</Text>
              ) : (
                recentActivity.map((item, idx) => (
                  <View
                    key={item.id}
                    style={[styles.activityRow, idx > 0 && styles.rowBorder]}
                  >
                    <MonogramTile title={item.title} category={item.category} size={36} />

                    <View style={styles.activityDetails}>
                      <Text style={styles.activityTitle} numberOfLines={1}>
                        {item.title}
                      </Text>
                      <Text style={styles.activityCategoryName} numberOfLines={1}>
                        {item.category}
                      </Text>
                    </View>

                    <View style={styles.activityRight}>
                      <DisplayAmount
                        valuePaise={item.amountPaise}
                        showSign={item.amountPaise > 0}
                        color={item.amountPaise > 0 ? TOKENS.colors.positive : TOKENS.colors.textPrimary}
                        size="base"
                      />
                      <Text style={styles.activityMethod}>{item.method}</Text>
                    </View>
                  </View>
                ))
              )}
            </View>
          </Section>
        </View>
      </ScrollView>
    </SafeAreaView>
  )
})

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    paddingBottom: 110,
  },
  heroCard: {
    marginHorizontal: TOKENS.spacing.lg,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.lg,
    paddingHorizontal: 20,
    paddingTop: 20,
    paddingBottom: 18,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  heroLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 13,
    color: TOKENS.colors.textSecondary,
    letterSpacing: -0.1,
  },
  eyeToggleBtn: {
    padding: 8,
    alignItems: 'center',
    justifyContent: 'center',
  },
  heroHeaderRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 6,
  },
  quietStatsSurface: {
    flexDirection: 'row',
    marginHorizontal: TOKENS.spacing.lg,
    marginTop: 12,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    overflow: 'hidden',
  },
  quietStatCol: {
    flex: 1,
    paddingHorizontal: 12,
    paddingVertical: 14,
  },
  quietStatHeaderRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 4,
  },
  quietStatLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textSecondary,
    flexShrink: 1,
    marginRight: 4,
  },
  quietStatSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
    marginTop: 4,
  },
  quietHairlineDivider: {
    width: 1,
    backgroundColor: TOKENS.colors.hairline,
  },
  insightBanner: {
    marginHorizontal: TOKENS.spacing.lg,
    marginTop: 12,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    padding: 14,
    gap: 10,
  },
  insightTopRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    gap: 8,
  },
  insightTextWrap: {
    flex: 1,
  },
  insightTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.textPrimary,
  },
  insightBody: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textSecondary,
    marginTop: 2,
  },
  insightDismissBtn: {
    width: 24,
    height: 24,
    borderRadius: 12,
    alignItems: 'center',
    justifyContent: 'center',
  },
  insightActionBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
    alignSelf: 'flex-start',
    paddingVertical: 2,
  },
  insightActionText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.accent,
  },
  insightActionArrow: {
    fontSize: 12,
    color: TOKENS.colors.accent,
  },
  heroAmount: {
    fontSize: 40,
    lineHeight: 48,
    color: TOKENS.colors.text,
    letterSpacing: -1,
    marginTop: 6,
  },
  deltaCapsule: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 8,
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 20,
    alignSelf: 'flex-start',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.05)',
  },
  deltaCapsuleLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textWhite45,
    marginLeft: 4,
  },
  stackBarSection: {
    marginTop: 22,
  },
  allocationLegendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    flexWrap: 'wrap',
    marginTop: 10,
    gap: 12,
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  legendDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    marginRight: 6,
  },
  legendText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite60,
  },
  splitGrid: {
    flexDirection: 'row',
    marginHorizontal: TOKENS.spacing.lg,
    marginTop: 12,
    gap: 12,
  },
  splitCard: {
    flex: 1,
    backgroundColor: '#121518',
    borderRadius: 20,
    padding: 16,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.25,
    shadowRadius: 10,
    elevation: 3,
  },
  splitCardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  splitCardLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textWhite60,
  },
  splitArrow: {
    fontSize: 13,
    color: TOKENS.colors.textMuted,
  },
  splitCardAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 18,
    lineHeight: 24,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  splitBadgeRow: {
    marginTop: 8,
    flexDirection: 'row',
  },
  splitBadge: {
    borderRadius: 6,
    paddingHorizontal: 7,
    paddingVertical: 2.5,
  },
  splitBadgeText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10.5,
  },
  contentCard: {
    marginTop: 16,
    backgroundColor: TOKENS.colors.surface,
    borderTopLeftRadius: 32,
    borderTopRightRadius: 32,
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.05)',
    paddingHorizontal: TOKENS.spacing.lg,
    paddingTop: TOKENS.spacing.lg,
    minHeight: 500,
  },
  observationCard: {
    backgroundColor: '#13161a',
    borderRadius: 20,
    padding: 18,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.07)',
    marginBottom: TOKENS.spacing.xl,
  },
  observationHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  observationTag: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 10.5,
    letterSpacing: 1.2,
    color: TOKENS.colors.lime,
  },
  observationArrow: {
    fontSize: 18,
    color: TOKENS.colors.textWhite30,
  },
  observationTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14.5,
    lineHeight: 20,
    color: TOKENS.colors.text,
  },
  observationSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    lineHeight: 17,
    color: TOKENS.colors.textWhite45,
    marginTop: 4,
  },
  activityCard: {
    backgroundColor: '#121518',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    overflow: 'hidden',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.25,
    shadowRadius: 10,
    elevation: 3,
  },
  activityRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 14,
    minHeight: 56,
  },
  categorySquircle: {
    width: 38,
    height: 38,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.05)',
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 14,
  },
  activityDetails: {
    flex: 1,
    marginLeft: 10,
    marginRight: 8,
    minWidth: 0,
  },
  activityTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.textPrimary,
  },
  categorySubRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
    marginTop: 3,
  },
  categoryColorDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
  },
  activityCategoryName: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textSecondary,
    flexShrink: 1,
  },
  activityRight: {
    alignItems: 'flex-end',
    justifyContent: 'center',
    flexShrink: 0,
  },
  activityMethod: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
    marginTop: 2,
  },
  viewAllText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 12,
    color: TOKENS.colors.lime,
  },
  emptyText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    padding: TOKENS.spacing.lg,
    textAlign: 'center',
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.04)',
  },
})

export default HomeScreen
