/**
 * Home Screen.
 * Modern financial cockpit featuring:
 * - Left avatar with greeting in TopBar
 * - Hero Net Worth card with embedded neon-lime trend sparkline
 * - 2-Column Split overview cards (Spent vs Invested)
 * - Smart AI Financial Insights teaser card
 * - Category-badged Recent Transactions
 * - Zero lag, 120 FPS hardware acceleration
 */

import React, { useMemo } from 'react'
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
import { CategoryIcon } from '../../src/components/CategoryIcon'
import { useProfile, usePortfolio, useExpenses, useInsights } from '../../src/data/context'
import { useTabNavigation } from '../../src/components/TabNavigationContext'
import { formatPaise } from '../../src/modules/money'
import { calculateMonthlyTotal, calculateSameElapsedDaysComparison } from '../../src/modules/stats'
import { netInvestedThisMonth } from '../../src/modules/portfolio'
import Svg, { Path, Circle, Defs, LinearGradient, Stop } from 'react-native-svg'

const HomeScreen = React.memo(function HomeScreen() {
  const router = useRouter()
  const { profile } = useProfile()
  const { holdings, totals, typeAllocation, transactions } = usePortfolio()
  const { expenses } = useExpenses()
  const { insights } = useInsights()
  const { goToTab } = useTabNavigation()

  const currentMonthKey = new Date().toISOString().slice(0, 7)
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
      sub: `${e.category} · ${e.method.toUpperCase()} · ${e.date}`,
      category: e.category,
      amountPaise: -e.amountPaise,
      date: e.date,
      color: TOKENS.colors.category[e.category] || TOKENS.colors.lime,
      isInvestment: false,
    }))

    const invItems = transactions.map((t) => {
      const asset = holdings.find((h) => h.id === t.assetId)
      const isSpent = t.dir === 'spent'
      return {
        id: t.id,
        title: asset?.name ?? 'Asset',
        sub: `${isSpent ? 'Invested' : 'Received'} · ${t.method.toUpperCase()} · ${t.date}`,
        category: asset?.type ?? 'Investments',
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

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      {/* TopBar with left avatar, adjacent greeting, and right hamburger menu */}
      <TopBar
        title={profile.name ? profile.name : 'Welcome'}
        sub={greeting()}
      />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
        removeClippedSubviews={true}
      >
        {/* Net Worth Hero Card with Embedded Neon Sparkline */}
        <View style={styles.heroCard}>
          <View style={styles.heroHeader}>
            <Text style={styles.heroLabel}>Your total net worth</Text>
            <View style={styles.activePill}>
              <View style={styles.activeDot} />
              <Text style={styles.activePillText}>Live</Text>
            </View>
          </View>

          <AnimatedPaiseText
            valuePaise={totals.valuePaise}
            style={styles.heroAmount}
          />

          <View style={styles.deltaRow}>
            <Delta amountPaise={totals.gainPaise} percentage={totals.gainPercentage} />
            <Text style={styles.heroDeltaSuffix}> all time</Text>
          </View>

          {/* Embedded Neon-Lime Trend Sparkline Wave */}
          <View style={styles.sparklineContainer}>
            <Svg width="100%" height={52} viewBox="0 0 320 52" preserveAspectRatio="none">
              <Defs>
                <LinearGradient id="heroWaveGrad" x1="0" y1="0" x2="0" y2="52" gradientUnits="userSpaceOnUse">
                  <Stop offset="0" stopColor={TOKENS.colors.lime} stopOpacity="0.22" />
                  <Stop offset="1" stopColor={TOKENS.colors.lime} stopOpacity="0.0" />
                </LinearGradient>
              </Defs>
              <Path
                d="M0 40 C45 38, 80 44, 120 28 C160 12, 195 32, 235 18 C275 8, 295 14, 320 6 L320 52 L0 52 Z"
                fill="url(#heroWaveGrad)"
              />
              <Path
                d="M0 40 C45 38, 80 44, 120 28 C160 12, 195 32, 235 18 C275 8, 295 14, 320 6"
                stroke={TOKENS.colors.lime}
                strokeWidth="2.5"
                fill="none"
              />
              <Circle cx="320" cy="6" r="3.5" fill={TOKENS.colors.lime} />
              <Circle cx="320" cy="6" r="7.5" fill={TOKENS.colors.lime} fillOpacity="0.25" />
            </Svg>
          </View>

          {/* Asset Allocation StackBar */}
          <View style={styles.stackBarContainer}>
            <StackBar
              parts={typeAllocation.map((a) => ({
                key: a.type,
                value: a.valuePaise,
                color: TOKENS.colors.asset[a.type],
              }))}
            />
          </View>
        </View>

        {/* 2-Column Split Overview Cards (Spent vs Invested) */}
        <View style={styles.splitGrid}>
          {/* Spent Card */}
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="View spending"
            onPress={() => goToTab ? goToTab(1) : router.push('/spending')}
            haptic="light"
            style={styles.splitCard}
          >
            <View style={styles.splitCardHeader}>
              <Text style={styles.splitCardLabel}>Spent this month</Text>
              <View style={styles.splitArrowBtn}>
                <Text style={styles.splitArrowText}>→</Text>
              </View>
            </View>
            <Text style={styles.splitCardAmount}>{formatPaise(currentMonthSpent)}</Text>
            <View style={styles.splitBadgeRow}>
              {elapsedComparison.prevPeriodTotalPaise > 0 ? (
                <View
                  style={[
                    styles.splitBadge,
                    {
                      backgroundColor: elapsedComparison.isHigher
                        ? TOKENS.colors.badSubtle
                        : TOKENS.colors.goodSubtle,
                    },
                  ]}
                >
                  <Text
                    style={[
                      styles.splitBadgeText,
                      { color: elapsedComparison.isHigher ? TOKENS.colors.bad : TOKENS.colors.good },
                    ]}
                  >
                    {elapsedComparison.isHigher ? '↑' : '↓'}{' '}
                    {Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))}%
                  </Text>
                </View>
              ) : (
                <View style={[styles.splitBadge, { backgroundColor: 'rgba(255, 255, 255, 0.06)' }]}>
                  <Text style={[styles.splitBadgeText, { color: TOKENS.colors.textSubtle }]}>Normal pace</Text>
                </View>
              )}
            </View>
          </ScalePressable>

          {/* Invested Card */}
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="View portfolio"
            onPress={() => goToTab ? goToTab(2) : router.push('/portfolio')}
            haptic="light"
            style={styles.splitCard}
          >
            <View style={styles.splitCardHeader}>
              <Text style={styles.splitCardLabel}>Savings & assets</Text>
              <View style={styles.splitArrowBtn}>
                <Text style={styles.splitArrowText}>→</Text>
              </View>
            </View>
            <Text style={styles.splitCardAmount}>{formatPaise(totals.valuePaise)}</Text>
            <View style={styles.splitBadgeRow}>
              <View style={[styles.splitBadge, { backgroundColor: TOKENS.colors.limeSubtle }]}>
                <Text style={[styles.splitBadgeText, { color: TOKENS.colors.lime }]}>
                  {totals.gainPercentage >= 0 ? '+' : ''}{totals.gainPercentage.toFixed(1)}% all time
                </Text>
              </View>
            </View>
          </ScalePressable>
        </View>

        {/* Lower Content Surface */}
        <View style={styles.contentCard}>
          {/* Smart AI Financial Insights Card */}
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="View insights"
            onPress={() => goToTab ? goToTab(3) : router.push('/insights')}
            haptic="light"
            style={styles.insightsCard}
          >
            <View style={styles.insightsHeader}>
              <View style={styles.insightsTagRow}>
                <View style={styles.insightsIconWrap}>
                  <Svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.lime} strokeWidth={2}>
                    <Path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z" />
                  </Svg>
                </View>
                <Text style={styles.insightsTagText}>AI FINANCIAL INSIGHTS</Text>
              </View>
              <Text style={styles.arrowIcon}>›</Text>
            </View>
            <Text style={styles.insightsTitle} numberOfLines={2}>
              {insights?.notes[0]?.title ?? 'Spending insights ready'}
            </Text>
            <Text style={styles.insightsSub}>
              {formatPaise(Math.max(0, currentMonthInvested))} invested this month · Tap to explore
            </Text>
          </ScalePressable>

          {/* Recent Activity with Category Icons */}
          <Section
            title="Recent activity"
            action={
              <ScalePressable onPress={() => goToTab ? goToTab(1) : router.push('/spending')} haptic="light">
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
                    {/* Category Squircle Icon Badge */}
                    <View style={[styles.categorySquircle, { backgroundColor: `${item.color}16` }]}>
                      <CategoryIcon
                        category={item.category}
                        color={item.color}
                        isInvestment={item.isInvestment}
                        size={18}
                      />
                    </View>

                    <View style={styles.activityDetails}>
                      <Text style={styles.activityTitle} numberOfLines={1}>
                        {item.title}
                      </Text>
                      <Text style={styles.activitySub} numberOfLines={1}>
                        {item.sub}
                      </Text>
                    </View>

                    <Text
                      style={[
                        styles.activityAmount,
                        item.amountPaise > 0 && { color: TOKENS.colors.good },
                      ]}
                    >
                      {item.amountPaise > 0 ? '+' : ''}
                      {formatPaise(item.amountPaise)}
                    </Text>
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
    backgroundColor: 'rgba(21, 24, 28, 0.88)',
    borderRadius: 28,
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.xl,
    paddingBottom: TOKENS.spacing.lg,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.10)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 10 },
    shadowOpacity: 0.55,
    shadowRadius: 20,
    elevation: 8,
  },
  heroHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  heroLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    letterSpacing: 0.2,
  },
  activePill: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: 'rgba(200, 245, 66, 0.10)',
    paddingHorizontal: 8,
    paddingVertical: 3,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.20)',
  },
  activeDot: {
    width: 5,
    height: 5,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.lime,
    marginRight: 5,
  },
  activePillText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10,
    color: TOKENS.colors.lime,
  },
  heroAmount: {
    fontSize: 36,
    lineHeight: 44,
    color: TOKENS.colors.text,
    letterSpacing: -0.6,
    marginTop: 6,
  },
  deltaRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 4,
  },
  heroDeltaSuffix: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  sparklineContainer: {
    marginTop: 10,
    marginBottom: 4,
    height: 52,
    width: '100%',
  },
  stackBarContainer: {
    marginTop: 6,
  },
  splitGrid: {
    flexDirection: 'row',
    marginHorizontal: TOKENS.spacing.lg,
    marginTop: 14,
    gap: 12,
  },
  splitCard: {
    flex: 1,
    backgroundColor: 'rgba(20, 23, 27, 0.85)',
    borderRadius: 20,
    padding: 14,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.08)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.35,
    shadowRadius: 10,
    elevation: 4,
  },
  splitCardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  splitCardLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite60,
  },
  splitArrowBtn: {
    width: 22,
    height: 22,
    borderRadius: 11,
    backgroundColor: 'rgba(255, 255, 255, 0.06)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  splitArrowText: {
    fontSize: 12,
    color: TOKENS.colors.textMuted,
    lineHeight: 14,
  },
  splitCardAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 18,
    lineHeight: 24,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  splitBadgeRow: {
    marginTop: 6,
    flexDirection: 'row',
  },
  splitBadge: {
    borderRadius: 6,
    paddingHorizontal: 6,
    paddingVertical: 2,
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
    borderTopColor: 'rgba(255, 255, 255, 0.07)',
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.xl,
    minHeight: 500,
  },
  insightsCard: {
    backgroundColor: 'rgba(21, 24, 29, 0.90)',
    borderRadius: 20,
    padding: 16,
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.18)',
    marginBottom: TOKENS.spacing.xl,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.4,
    shadowRadius: 14,
    elevation: 5,
  },
  insightsHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  insightsTagRow: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  insightsIconWrap: {
    width: 24,
    height: 24,
    borderRadius: 12,
    backgroundColor: TOKENS.colors.limeSubtle,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 8,
  },
  insightsTagText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 10.5,
    letterSpacing: 1,
    color: TOKENS.colors.lime,
  },
  arrowIcon: {
    fontSize: 18,
    color: TOKENS.colors.textWhite30,
  },
  insightsTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    lineHeight: 20,
    color: TOKENS.colors.text,
  },
  insightsSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    lineHeight: 16,
    color: TOKENS.colors.textWhite45,
    marginTop: 4,
  },
  activityCard: {
    backgroundColor: 'rgba(21, 24, 28, 0.85)',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.08)',
    overflow: 'hidden',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 4 },
    shadowOpacity: 0.35,
    shadowRadius: 12,
    elevation: 4,
  },
  activityRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
    minHeight: 56,
  },
  categorySquircle: {
    width: 38,
    height: 38,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: TOKENS.spacing.md,
  },
  activityDetails: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  activityTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  activitySub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  activityAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  viewAllText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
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
    borderTopColor: TOKENS.colors.borderSubtle,
  },
})

export default HomeScreen
