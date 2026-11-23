/**
 * Insights Screen.
 * Spending vs investments breakdown, monthly analysis notes,
 * and category comparison bars (this vs last month).
 * Enhanced with Skeleton loading, AnimatedPaiseText, and smooth Reanimated layouts.
 * Note: Strictly NO "AI" labels anywhere.
 */

import React, { useState, useEffect } from 'react'
import { View, Text, StyleSheet, ScrollView } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import Animated, { FadeIn, FadeInDown } from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { Delta } from '../../src/components/Delta'
import { SkeletonHeroCard, SkeletonRow } from '../../src/components/Skeleton'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { useInsights, usePortfolio } from '../../src/data/context'
import { formatPaise } from '../../src/modules/money'

export default function InsightsScreen() {
  const { insights } = useInsights()
  const { totals } = usePortfolio()

  const [isLoading, setIsLoading] = useState(true)

  useEffect(() => {
    const timer = setTimeout(() => {
      setIsLoading(false)
    }, 280)
    return () => clearTimeout(timer)
  }, [])

  if (!insights) return null

  // Find max amount across category comparisons for proportional bars
  const maxCategoryPaise = Math.max(
    ...insights.categoryComparisons.flatMap((c) => [c.currentMonthPaise, c.prevMonthPaise]),
    100
  )

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar title="Insights" sub="Analysis of your money" />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
        removeClippedSubviews={true}
      >
        {isLoading ? (
          <View style={styles.loadingContainer}>
            <SkeletonHeroCard />
            <View style={{ marginTop: 24 }}>
              <SkeletonRow />
              <SkeletonRow />
            </View>
          </View>
        ) : (
          <Animated.View entering={FadeIn.duration(350)}>
            {/* Spending vs Investments */}
            <Section title="Spending vs investments">
              <View style={styles.card}>
                <View style={styles.statsGrid}>
                  <View style={styles.statCol}>
                    <Text style={styles.statLabel}>Spent</Text>
                    <AnimatedPaiseText
                      valuePaise={insights.totalSpentPaise}
                      style={styles.statValue}
                    />
                  </View>

                  <View style={styles.statCol}>
                    <Text style={styles.statLabel}>Invested</Text>
                    <AnimatedPaiseText
                      valuePaise={insights.totalInvestedPaise}
                      style={styles.statValue}
                    />
                  </View>

                  <View style={styles.statCol}>
                    <Text style={styles.statLabel}>UPI share</Text>
                    <Text style={styles.statValue}>
                      {insights.totalSpentPaise > 0 ? `${insights.upiSharePercentage}%` : '-'}
                    </Text>
                  </View>
                </View>

                <View style={styles.stackBarWrap}>
                  <StackBar
                    parts={[
                      { key: 'spent', value: insights.totalSpentPaise, color: TOKENS.colors.lime },
                      { key: 'invested', value: insights.totalInvestedPaise, color: '#6f93e0' },
                    ]}
                    height={8}
                  />
                </View>

                <View style={styles.legendRow}>
                  <View style={styles.legendItem}>
                    <View style={[styles.legendBox, { backgroundColor: TOKENS.colors.lime }]} />
                    <Text style={styles.legendLabel}>Spent</Text>
                  </View>

                  <View style={styles.legendItem}>
                    <View style={[styles.legendBox, { backgroundColor: '#6f93e0' }]} />
                    <Text style={styles.legendLabel}>Invested</Text>
                  </View>

                  <View style={styles.legendDelta}>
                    <Text style={styles.portfolioLabel}>Portfolio </Text>
                    <Delta amountPaise={totals.gainPaise} />
                  </View>
                </View>
              </View>
            </Section>

            {/* Monthly Analysis Notes (No AI label!) */}
            <Section title="Monthly analysis">
              <View style={styles.notesCard}>
                {insights.notes.map((note, idx) => (
                  <Animated.View
                    key={idx}
                    entering={FadeInDown.delay(idx * 60).duration(260)}
                    style={[styles.noteRow, idx > 0 && styles.rowBorder]}
                  >
                    <View style={styles.bulletDot} />
                    <View style={styles.noteContent}>
                      <Text style={styles.noteTitle}>{note.title}</Text>
                      <Text style={styles.noteBody}>{note.body}</Text>
                    </View>
                  </Animated.View>
                ))}
              </View>
            </Section>

            {/* Categories: This vs Last Month */}
            {insights.categoryComparisons.length > 0 && (
              <Section title="Categories, this vs last month">
                <View style={styles.comparisonCard}>
                  {insights.categoryComparisons.map((row, idx) => {
                    const curWidth = `${Math.min(100, (row.currentMonthPaise / maxCategoryPaise) * 100)}%` as const
                    const prevWidth = `${Math.min(100, (row.prevMonthPaise / maxCategoryPaise) * 100)}%` as const
                    const color = TOKENS.colors.category[row.category] || TOKENS.colors.lime

                    return (
                      <View
                        key={row.category}
                        style={[styles.catCompRow, idx > 0 && styles.compRowSpacing]}
                      >
                        <View style={styles.catHeader}>
                          <Text style={styles.catName}>{row.category}</Text>
                          <Text style={styles.catAmount}>{formatPaise(row.currentMonthPaise)}</Text>
                        </View>

                        {/* Current month bar */}
                        <View style={styles.barTrack}>
                          <View
                            style={[
                              styles.barFill,
                              { width: curWidth, backgroundColor: color },
                            ]}
                          />
                        </View>

                        {/* Last month bar */}
                        <View style={[styles.barTrack, styles.barTrackPrev]}>
                          <View
                            style={[
                              styles.barFill,
                              { width: prevWidth, backgroundColor: 'rgba(255, 255, 255, 0.25)' },
                            ]}
                          />
                        </View>
                      </View>
                    )
                  })}
                </View>
              </Section>
            )}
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
    paddingHorizontal: TOKENS.spacing.xl,
    paddingBottom: 110,
  },
  loadingContainer: {
    marginTop: TOKENS.spacing.sm,
  },
  card: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  statsGrid: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginBottom: TOKENS.spacing.md,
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
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  stackBarWrap: {
    marginVertical: TOKENS.spacing.xs,
  },
  legendRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: TOKENS.spacing.sm,
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
    marginRight: TOKENS.spacing.md,
    gap: 6,
  },
  legendBox: {
    width: 8,
    height: 8,
    borderRadius: 2,
  },
  legendLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
  },
  legendDelta: {
    marginLeft: 'auto',
    flexDirection: 'row',
    alignItems: 'center',
  },
  portfolioLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
  },
  notesCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  noteRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    padding: TOKENS.spacing.lg,
  },
  bulletDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.lime,
    marginTop: 6,
    marginRight: TOKENS.spacing.md,
  },
  noteContent: {
    flex: 1,
  },
  noteTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  noteBody: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    lineHeight: TOKENS.lineHeights.xs,
    color: TOKENS.colors.textWhite45,
    marginTop: 4,
  },
  comparisonCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  catCompRow: {
    width: '100%',
  },
  compRowSpacing: {
    marginTop: TOKENS.spacing.lg,
  },
  catHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 6,
  },
  catName: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.text,
  },
  catAmount: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    ...TABULAR_NUMS,
  },
  barTrack: {
    height: 6,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.full,
    overflow: 'hidden',
    marginBottom: 4,
  },
  barTrackPrev: {
    height: 4,
    marginBottom: 0,
  },
  barFill: {
    height: '100%',
    borderRadius: TOKENS.radii.full,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
})
