/**
 * Insights Screen.
 * Spending vs investments breakdown, monthly analysis notes,
 * and category comparison bars (this vs last month).
 * Optimized for instant 0ms mount, zero layout churn, and rock-solid 120 FPS.
 * Note: Strictly NO "AI" labels anywhere.
 */

import React from 'react'
import { View, Text, StyleSheet, ScrollView } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { Delta } from '../../src/components/Delta'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { useInsights, usePortfolio } from '../../src/data/context'
import { formatPaise } from '../../src/modules/money'

const InsightsScreen = React.memo(function InsightsScreen() {
  const { insights } = useInsights()
  const { totals } = usePortfolio()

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
              <View
                key={idx}
                style={[styles.noteRow, idx > 0 && styles.rowBorder]}
              >
                <View style={styles.indexSquircle}>
                  <Text style={styles.indexText}>{String(idx + 1).padStart(2, '0')}</Text>
                </View>
                <View style={styles.noteContent}>
                  <Text style={styles.noteTitle}>{note.title}</Text>
                  <Text style={styles.noteBody}>{note.body}</Text>
                </View>
              </View>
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
    paddingHorizontal: TOKENS.spacing.lg,
    paddingBottom: 110,
  },
  card: {
    backgroundColor: '#111316',
    borderRadius: 24,
    padding: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.07)',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.35,
    shadowRadius: 16,
    elevation: 6,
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
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textWhite45,
    marginBottom: 4,
  },
  statValue: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 20,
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
    borderRadius: 4,
  },
  legendLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite60,
  },
  legendDelta: {
    marginLeft: 'auto',
    flexDirection: 'row',
    alignItems: 'center',
  },
  portfolioLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite45,
  },
  notesCard: {
    backgroundColor: '#121518',
    borderRadius: 22,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    overflow: 'hidden',
  },
  noteRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    padding: 18,
  },
  indexSquircle: {
    width: 28,
    height: 28,
    borderRadius: 8,
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 14,
    marginTop: 2,
  },
  indexText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textMuted,
    ...TABULAR_NUMS,
  },
  noteContent: {
    flex: 1,
  },
  noteTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14.5,
    color: TOKENS.colors.text,
  },
  noteBody: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12.5,
    lineHeight: 19,
    color: TOKENS.colors.textWhite60,
    marginTop: 5,
  },
  comparisonCard: {
    backgroundColor: '#121518',
    borderRadius: 22,
    padding: 18,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
  },
  catCompRow: {
    width: '100%',
  },
  compRowSpacing: {
    marginTop: 18,
  },
  catHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 6,
  },
  catName: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13,
    color: TOKENS.colors.text,
  },
  catAmount: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12.5,
    color: TOKENS.colors.textWhite60,
    ...TABULAR_NUMS,
  },
  barTrack: {
    height: 6,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: TOKENS.radii.full,
    overflow: 'hidden',
    marginBottom: 5,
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
    borderTopColor: 'rgba(255, 255, 255, 0.04)',
  },
})

export default InsightsScreen

