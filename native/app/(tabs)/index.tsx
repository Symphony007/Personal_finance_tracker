/**
 * Home Screen.
 * Net worth hero card, asset allocation, insights teaser, quick navigation,
 * static demo prices, and recent activity.
 * Enhanced with Skeleton loading, AnimatedPaiseText tickers, and ScalePressable physics.
 */

import React, { useMemo, useState, useEffect } from 'react'
import { View, Text, StyleSheet, ScrollView } from 'react-native'
import { useRouter } from 'expo-router'
import { SafeAreaView } from 'react-native-safe-area-context'
import Animated, { FadeIn, FadeInDown } from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { Delta } from '../../src/components/Delta'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { ScalePressable } from '../../src/components/ScalePressable'
import { SkeletonHeroCard, SkeletonRow } from '../../src/components/Skeleton'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { useProfile, usePortfolio, useExpenses, useInsights } from '../../src/data/context'
import { useSheets } from '../../src/components/SheetContext'
import { formatPaise } from '../../src/modules/money'
import { calculateMonthlyTotal, calculateSameElapsedDaysComparison } from '../../src/modules/stats'
import { netInvestedThisMonth } from '../../src/modules/portfolio'
import Svg, { Path } from 'react-native-svg'

export default function HomeScreen() {
  const router = useRouter()
  const { profile } = useProfile()
  const { holdings, totals, typeAllocation, transactions } = usePortfolio()
  const { expenses } = useExpenses()
  const { insights } = useInsights()
  const { openAssetDetail } = useSheets()

  const [isLoading, setIsLoading] = useState(true)

  useEffect(() => {
    const timer = setTimeout(() => {
      setIsLoading(false)
    }, 280)
    return () => clearTimeout(timer)
  }, [])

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

  // Combined recent activity (expenses + investment transactions)
  const recentActivity = useMemo(() => {
    const expItems = expenses.map((e) => ({
      id: e.id,
      title: e.note,
      sub: `${e.category} · ${e.method.toUpperCase()} · ${e.date}`,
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

  // Non-savings holdings for Demo prices
  const pricedHoldings = useMemo(
    () => holdings.filter((h) => h.type !== 'savings').slice(0, 4),
    [holdings]
  )

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar
        title={profile.name ? `${greeting()}, ${profile.name.split(' ')[0]}` : greeting()}
        sub="You're on track, keep it up"
      />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {isLoading ? (
          <View style={styles.loadingContainer}>
            <SkeletonHeroCard />
            <View style={{ marginTop: 24 }}>
              <SkeletonRow />
              <SkeletonRow />
              <SkeletonRow />
            </View>
          </View>
        ) : (
          <Animated.View entering={FadeIn.duration(350)}>
            {/* Net Worth Hero Card */}
            <View style={styles.heroCard}>
              <Text style={styles.heroLabel}>Your total net worth</Text>
              <AnimatedPaiseText
                valuePaise={totals.valuePaise}
                style={styles.heroAmount}
              />
              <View style={styles.deltaRow}>
                <Delta amountPaise={totals.gainPaise} percentage={totals.gainPercentage} />
                <Text style={styles.heroDeltaSuffix}> all time</Text>
              </View>

              {/* Allocation StackBar */}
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

            {/* Lower Content Surface */}
            <View style={styles.contentCard}>
              {/* Insights Teaser */}
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel="View insights"
                onPress={() => router.push('/insights')}
                haptic="light"
                style={styles.teaserRow}
              >
                <View style={styles.teaserIcon}>
                  <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.lime} strokeWidth={1.8}>
                    <Path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z" />
                  </Svg>
                </View>
                <View style={styles.teaserTextContainer}>
                  <Text style={styles.teaserTitle} numberOfLines={1}>
                    {insights?.notes[0]?.title ?? 'Spending insights ready'}
                  </Text>
                  <Text style={styles.teaserSub}>
                    {formatPaise(Math.max(0, currentMonthInvested))} invested this month
                  </Text>
                </View>
                <Text style={styles.arrowIcon}>›</Text>
              </ScalePressable>

              {/* Quick Links Card */}
              <View style={styles.quickLinks}>
                {/* Spent Link */}
                <ScalePressable
                  accessibilityRole="button"
                  accessibilityLabel="View spending"
                  onPress={() => router.push('/spending')}
                  haptic="light"
                  style={styles.quickLinkRow}
                >
                  <Text style={styles.quickLinkLabel}>Spent this month</Text>
                  {elapsedComparison.prevPeriodTotalPaise > 0 ? (
                    <Text
                      style={[
                        styles.quickLinkDelta,
                        { color: elapsedComparison.isHigher ? TOKENS.colors.bad : TOKENS.colors.good },
                      ]}
                    >
                      {elapsedComparison.isHigher ? '↑' : '↓'}
                      {Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))}%
                    </Text>
                  ) : null}
                  <Text style={styles.quickLinkAmount}>{formatPaise(currentMonthSpent)}</Text>
                  <Text style={styles.arrowIcon}>›</Text>
                </ScalePressable>

                {/* Savings & Investments Link */}
                <ScalePressable
                  accessibilityRole="button"
                  accessibilityLabel="View portfolio"
                  onPress={() => router.push('/portfolio')}
                  haptic="light"
                  style={[styles.quickLinkRow, styles.quickLinkRowBorder]}
                >
                  <Text style={styles.quickLinkLabel}>Savings & investments</Text>
                  <Text style={styles.quickLinkAmount}>{formatPaise(totals.valuePaise)}</Text>
                  <Text style={styles.arrowIcon}>›</Text>
                </ScalePressable>
              </View>

              {/* Demo Prices (NO live calls, static mock with Demo tag) */}
              {pricedHoldings.length > 0 && (
                <Section title="Demo prices">
                  <View style={styles.pricesCard}>
                    {pricedHoldings.map((h, idx) => (
                      <ScalePressable
                        key={h.id}
                        onPress={() => openAssetDetail(h)}
                        haptic="selection"
                        style={[
                          styles.priceRow,
                          idx > 0 && styles.rowBorder,
                        ]}
                      >
                        <Text style={styles.priceAssetName} numberOfLines={1}>
                          {h.name}
                        </Text>
                        <View style={styles.priceRight}>
                          <Text style={styles.priceAmount}>{formatPaise(h.pricePaise)}</Text>
                          <View style={styles.demoTag}>
                            <Text style={styles.demoTagText}>Demo</Text>
                          </View>
                        </View>
                      </ScalePressable>
                    ))}
                  </View>
                </Section>
              )}

              {/* Recent Activity */}
              <Section
                title="Recent activity"
                action={
                  <ScalePressable onPress={() => router.push('/spending')} haptic="light">
                    <Text style={styles.viewAllText}>View all</Text>
                  </ScalePressable>
                }
              >
                <View style={styles.activityCard}>
                  {recentActivity.length === 0 ? (
                    <Text style={styles.emptyText}>No transactions recorded yet.</Text>
                  ) : (
                    recentActivity.map((item, idx) => (
                      <Animated.View
                        key={item.id}
                        entering={FadeInDown.delay(idx * 40).duration(280)}
                        style={[styles.activityRow, idx > 0 && styles.rowBorder]}
                      >
                        <View style={[styles.avatarCircle, { backgroundColor: item.color }]}>
                          <Text style={styles.avatarInitial}>
                            {item.title.trim()[0]?.toUpperCase() ?? '?'}
                          </Text>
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
                      </Animated.View>
                    ))
                  )}
                </View>
              </Section>
            </View>
          </Animated.View>
        )}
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
    paddingBottom: 100, // Padding for floating tab bar
  },
  loadingContainer: {
    paddingHorizontal: TOKENS.spacing.lg,
  },
  heroCard: {
    marginHorizontal: TOKENS.spacing.lg,
    backgroundColor: TOKENS.colors.cardElevated,
    borderRadius: 28,
    padding: TOKENS.spacing.xl,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.35,
    shadowRadius: 12,
    elevation: 6,
  },
  heroLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  heroAmount: {
    fontSize: TOKENS.fontSizes.hero,
    lineHeight: TOKENS.lineHeights.hero,
    color: TOKENS.colors.text,
    letterSpacing: -0.5,
    marginTop: 4,
  },
  deltaRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 6,
  },
  heroDeltaSuffix: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  stackBarContainer: {
    marginTop: TOKENS.spacing.lg,
  },
  contentCard: {
    marginTop: TOKENS.spacing.xl,
    backgroundColor: TOKENS.colors.surface,
    borderTopLeftRadius: 32,
    borderTopRightRadius: 32,
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.07)',
    paddingHorizontal: TOKENS.spacing.xl,
    paddingTop: TOKENS.spacing.xl,
    minHeight: 500,
  },
  teaserRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: TOKENS.spacing.sm,
    marginBottom: TOKENS.spacing.lg,
    minHeight: 44,
  },
  teaserIcon: {
    width: 38,
    height: 38,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.limeSubtle,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: TOKENS.spacing.md,
  },
  teaserTextContainer: {
    flex: 1,
  },
  teaserTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  teaserSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  arrowIcon: {
    fontSize: 20,
    color: TOKENS.colors.textWhite30,
    marginLeft: TOKENS.spacing.sm,
  },
  quickLinks: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    marginBottom: TOKENS.spacing.xl,
    overflow: 'hidden',
  },
  quickLinkRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
    minHeight: 52,
  },
  quickLinkRowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  quickLinkLabel: {
    flex: 1,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  quickLinkDelta: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    marginRight: TOKENS.spacing.sm,
    ...TABULAR_NUMS,
  },
  quickLinkAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  pricesCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  priceRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.lg,
    minHeight: 48,
  },
  priceAssetName: {
    flex: 1,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.md,
  },
  priceRight: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: TOKENS.spacing.xs,
  },
  priceAmount: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  demoTag: {
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    borderRadius: 4,
    paddingHorizontal: 5,
    paddingVertical: 1,
  },
  demoTagText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 9,
    color: TOKENS.colors.textWhite60,
  },
  activityCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  activityRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
    minHeight: 54,
  },
  avatarCircle: {
    width: 36,
    height: 36,
    borderRadius: TOKENS.radii.full,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: TOKENS.spacing.md,
  },
  avatarInitial: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xs,
    color: '#000000',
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
