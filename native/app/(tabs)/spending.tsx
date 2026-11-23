/**
 * Spending Screen.
 * Monthly spend hero, vs last month elapsed-days comparison,
 * cumulative SVG trend chart, category stacked bar & breakdown,
 * and day-grouped transactions with inline category correction and undo toast.
 * Enhanced with Skeleton loading, AnimatedPaiseText, and ScalePressable physics.
 */

import React, { useMemo, useState, useEffect, useCallback } from 'react'
import { View, Text, StyleSheet, ScrollView } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import Animated, { FadeIn, FadeInDown } from 'react-native-reanimated'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { TrendChart } from '../../src/components/TrendChart'
import { ProgressRing } from '../../src/components/ProgressRing'
import { ScalePressable } from '../../src/components/ScalePressable'
import { SkeletonHeroCard, SkeletonChart, SkeletonRow } from '../../src/components/Skeleton'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { useExpenses, useProfile, useLearnedCategories } from '../../src/data/context'
import { useSheets } from '../../src/components/SheetContext'
import { useToast } from '../../src/components/Toast'
import { formatPaise } from '../../src/modules/money'
import {
  calculateMonthlyTotal,
  calculateCategoryTotals,
  calculateSameElapsedDaysComparison,
  calculateCumulativeSeries,
  groupExpensesByDay,
  Expense,
} from '../../src/modules/stats'
import { CATEGORIES } from '../../src/modules/categorize'

export default function SpendingScreen() {
  const { expenses, deleteExpense, restoreExpense, updateExpense } = useExpenses()
  const { profile } = useProfile()
  const { openAddExpense } = useSheets()
  const { showToast } = useToast()
  const { learn } = useLearnedCategories()

  const [isLoading, setIsLoading] = useState(true)
  const [editingCategoryId, setEditingCategoryId] = useState<string | null>(null)

  useEffect(() => {
    const timer = setTimeout(() => {
      setIsLoading(false)
    }, 280)
    return () => clearTimeout(timer)
  }, [])

  const now = useMemo(() => new Date(), [])
  const currentMonthKey = now.toISOString().slice(0, 7)
  const currentMonthName = now.toLocaleString('en', { month: 'long', year: 'numeric' })

  const currentMonthExpenses = useMemo(
    () => expenses.filter((e) => e.date.startsWith(currentMonthKey)),
    [expenses, currentMonthKey]
  )

  const monthTotal = useMemo(
    () => calculateMonthlyTotal(expenses, currentMonthKey),
    [expenses, currentMonthKey]
  )

  const elapsedComparison = useMemo(
    () => calculateSameElapsedDaysComparison(expenses, now),
    [expenses, now]
  )

  const cumulativeSeries = useMemo(
    () => calculateCumulativeSeries(expenses, now),
    [expenses, now]
  )

  const categoryTotals = useMemo(
    () => calculateCategoryTotals(expenses, currentMonthKey),
    [expenses, currentMonthKey]
  )

  const dayGroups = useMemo(
    () => groupExpensesByDay(currentMonthExpenses, now),
    [currentMonthExpenses, now]
  )

  const budgetPaise = profile.monthlyBudgetPaise
  const budgetRatio = budgetPaise > 0 ? monthTotal / budgetPaise : 0

  const handleDeleteExpense = useCallback(
    async (expense: Expense) => {
      await deleteExpense(expense.id)
      showToast({
        message: `Deleted ${formatPaise(expense.amountPaise)} expense`,
        actionLabel: 'Undo',
        onAction: async () => {
          await restoreExpense(expense)
        },
        durationMs: 5000,
      })
    },
    [deleteExpense, restoreExpense, showToast]
  )

  const handleRecategorize = useCallback(
    async (expense: Expense, newCategory: string) => {
      await updateExpense(expense.id, { category: newCategory })
      if (expense.note.trim()) {
        await learn(expense.note.trim(), newCategory)
      }
      setEditingCategoryId(null)
    },
    [updateExpense, learn]
  )

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar title="Spending" sub={currentMonthName} />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
        removeClippedSubviews={true}
      >
        {isLoading ? (
          <View style={styles.loadingContainer}>
            <SkeletonHeroCard />
            <SkeletonChart height={160} />
            <View style={{ marginTop: 24 }}>
              <SkeletonRow />
              <SkeletonRow />
              <SkeletonRow />
            </View>
          </View>
        ) : (
          <Animated.View entering={FadeIn.duration(350)}>
            {/* Hero Section */}
            <View style={styles.heroSection}>
              <View style={styles.heroTopRow}>
                <View style={styles.heroTextContainer}>
                  <Text style={styles.heroLabel}>Spent this month</Text>
                  <AnimatedPaiseText
                    valuePaise={monthTotal}
                    style={styles.heroAmount}
                  />
                  {elapsedComparison.prevPeriodTotalPaise > 0 ? (
                    <View style={styles.comparisonRow}>
                      <Text
                        style={[
                          styles.comparisonText,
                          { color: elapsedComparison.isHigher ? TOKENS.colors.bad : TOKENS.colors.good },
                        ]}
                      >
                        {elapsedComparison.isHigher ? '↑' : '↓'}{' '}
                        {Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))}%{' '}
                        <Text style={styles.comparisonSuffix}>vs last month so far</Text>
                      </Text>
                    </View>
                  ) : null}
                </View>

                {budgetPaise > 0 && (
                  <ProgressRing
                    percentage={budgetRatio}
                    label={`${Math.round(budgetRatio * 100)}%`}
                    size={58}
                  />
                )}
              </View>

              {/* Cumulative Trend Chart */}
              <TrendChart
                currentSeries={cumulativeSeries.currentCumulativePaise}
                prevSeries={cumulativeSeries.prevCumulativePaise}
                maxVal={cumulativeSeries.maxCumulativePaise}
              />

              <View style={styles.chartLegend}>
                <View style={styles.legendItem}>
                  <View style={[styles.legendDot, { backgroundColor: TOKENS.colors.lime }]} />
                  <Text style={styles.legendText}>This month</Text>
                </View>
                <View style={styles.legendItem}>
                  <View style={[styles.legendDot, { backgroundColor: 'rgba(255, 255, 255, 0.25)' }]} />
                  <Text style={styles.legendText}>Last month</Text>
                </View>
                {budgetPaise > 0 && (
                  <Text style={styles.legendLimit}>Limit {formatPaise(budgetPaise)}</Text>
                )}
              </View>
            </View>

            {/* Categories Section */}
            {categoryTotals.length > 0 && (
              <Section title="By category">
                <View style={styles.categoryCard}>
                  <StackBar
                    parts={categoryTotals.map((c) => ({
                      key: c.category,
                      value: c.totalPaise,
                      color: TOKENS.colors.category[c.category] || TOKENS.colors.lime,
                    }))}
                  />

                  <View style={styles.categoryList}>
                    {categoryTotals.map((cat, idx) => {
                      const color = TOKENS.colors.category[cat.category] || TOKENS.colors.lime
                      return (
                        <View
                          key={cat.category}
                          style={[styles.categoryRow, idx > 0 && styles.rowBorder]}
                        >
                          <View style={[styles.catSquare, { backgroundColor: color }]} />
                          <Text style={styles.catName}>{cat.category}</Text>
                          <Text style={styles.catAmount}>{formatPaise(cat.totalPaise)}</Text>
                          <Text style={styles.catPercent}>{Math.round(cat.percentage)}%</Text>
                        </View>
                      )
                    })}
                  </View>
                </View>
              </Section>
            )}

            {/* Transactions Section */}
            <Section title="Transactions">
              {dayGroups.length === 0 ? (
                <View style={styles.emptyCard}>
                  <Text style={styles.emptyText}>No expenses yet this month. Tap + to add one.</Text>
                </View>
              ) : (
                dayGroups.map((group) => (
                  <View key={group.date} style={styles.dayGroup}>
                    <View style={styles.dayHeader}>
                      <Text style={styles.dayTitle}>{group.displayDate}</Text>
                      <Text style={styles.dayTotal}>{formatPaise(group.totalDayPaise)}</Text>
                    </View>

                    <View style={styles.dayCard}>
                      {group.expenses.map((expense, idx) => {
                        const color =
                          TOKENS.colors.category[expense.category] || TOKENS.colors.lime
                        const isRecatOpen = editingCategoryId === expense.id

                        return (
                          <View key={expense.id}>
                            <View style={[styles.expenseRow, idx > 0 && styles.rowBorder]}>
                              <View style={[styles.catCircle, { backgroundColor: color }]}>
                                <Text style={styles.catCircleText}>
                                  {expense.note.trim()[0]?.toUpperCase() ?? '?'}
                                </Text>
                              </View>

                              <View style={styles.expenseDetails}>
                                <Text style={styles.expenseTitle} numberOfLines={1}>
                                  {expense.note}
                                </Text>
                                <ScalePressable
                                  onPress={() =>
                                    setEditingCategoryId(isRecatOpen ? null : expense.id)
                                  }
                                  haptic="light"
                                  style={styles.subButton}
                                >
                                  <Text style={styles.expenseSub}>
                                    {expense.category} · {expense.method.toUpperCase()}
                                  </Text>
                                </ScalePressable>
                              </View>

                              <Text style={styles.expenseAmount}>
                                -{formatPaise(expense.amountPaise)}
                              </Text>

                              {/* Edit Button */}
                              <ScalePressable
                                accessibilityRole="button"
                                accessibilityLabel="Edit expense"
                                onPress={() => openAddExpense(expense)}
                                haptic="selection"
                                style={styles.iconActionBtn}
                              >
                                <Text style={styles.editIconText}>✎</Text>
                              </ScalePressable>

                              {/* Delete Button */}
                              <ScalePressable
                                accessibilityRole="button"
                                accessibilityLabel="Delete expense"
                                onPress={() => handleDeleteExpense(expense)}
                                haptic="medium"
                                style={styles.iconActionBtn}
                              >
                                <Text style={styles.deleteIconText}>✕</Text>
                              </ScalePressable>
                            </View>

                            {/* Inline Category Correction Drawer */}
                            {isRecatOpen && (
                              <Animated.View
                                entering={FadeInDown.duration(200)}
                                style={styles.recatDrawer}
                              >
                                <Text style={styles.recatHint}>
                                  Correct category (will remember):
                                </Text>
                                <View style={styles.recatChipsRow}>
                                  {CATEGORIES.map((cat) => {
                                    const isCurrent = expense.category === cat
                                    const chipColor =
                                      TOKENS.colors.category[cat] || TOKENS.colors.lime
                                    return (
                                      <ScalePressable
                                        key={cat}
                                        onPress={() => handleRecategorize(expense, cat)}
                                        haptic="selection"
                                        style={[
                                          styles.recatChip,
                                          isCurrent && {
                                            backgroundColor: chipColor,
                                            borderColor: chipColor,
                                          },
                                        ]}
                                      >
                                        <Text
                                          style={[
                                            styles.recatChipText,
                                            isCurrent && {
                                              color: '#000000',
                                              fontFamily: TOKENS.fonts.semiBold,
                                            },
                                          ]}
                                        >
                                          {cat}
                                        </Text>
                                      </ScalePressable>
                                    )
                                  })}
                                </View>
                              </Animated.View>
                            )}
                          </View>
                        )
                      })}
                    </View>
                  </View>
                ))
              )}
            </Section>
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
  heroSection: {
    marginBottom: TOKENS.spacing.xl,
  },
  heroTopRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    marginBottom: TOKENS.spacing.sm,
  },
  heroTextContainer: {
    flex: 1,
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
    marginTop: 2,
  },
  comparisonRow: {
    marginTop: 4,
  },
  comparisonText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    ...TABULAR_NUMS,
  },
  comparisonSuffix: {
    fontFamily: TOKENS.fonts.regular,
    color: TOKENS.colors.textWhite45,
  },
  chartLegend: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: TOKENS.spacing.md,
    marginTop: 2,
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  legendDot: {
    width: 10,
    height: 3,
    borderRadius: 2,
  },
  legendText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
  },
  legendLimit: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginLeft: 'auto',
    ...TABULAR_NUMS,
  },
  categoryCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  categoryList: {
    marginTop: TOKENS.spacing.md,
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: TOKENS.spacing.sm,
  },
  catSquare: {
    width: 8,
    height: 8,
    borderRadius: 2,
    marginRight: TOKENS.spacing.sm,
  },
  catName: {
    flex: 1,
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  catAmount: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.md,
    ...TABULAR_NUMS,
  },
  catPercent: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    width: 34,
    textAlign: 'right',
    ...TABULAR_NUMS,
  },
  dayGroup: {
    marginBottom: TOKENS.spacing.lg,
  },
  dayHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 6,
    paddingHorizontal: 2,
  },
  dayTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    textTransform: 'uppercase',
  },
  dayTotal: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    ...TABULAR_NUMS,
  },
  dayCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  expenseRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: TOKENS.spacing.md,
    minHeight: 56,
  },
  catCircle: {
    width: 36,
    height: 36,
    borderRadius: TOKENS.radii.full,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: TOKENS.spacing.md,
  },
  catCircleText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.xs,
    color: '#000000',
  },
  expenseDetails: {
    flex: 1,
    marginRight: TOKENS.spacing.sm,
  },
  expenseTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  subButton: {
    paddingVertical: 2,
  },
  expenseSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
  },
  expenseAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.xs,
    ...TABULAR_NUMS,
  },
  iconActionBtn: {
    width: 44,
    height: 44,
    alignItems: 'center',
    justifyContent: 'center',
  },
  editIconText: {
    fontSize: 16,
    color: TOKENS.colors.textWhite45,
  },
  deleteIconText: {
    fontSize: 18,
    color: TOKENS.colors.textWhite30,
  },
  recatDrawer: {
    backgroundColor: 'rgba(0, 0, 0, 0.25)',
    paddingHorizontal: TOKENS.spacing.md,
    paddingVertical: TOKENS.spacing.sm,
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  recatHint: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.lime,
    marginBottom: 6,
  },
  recatChipsRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 6,
  },
  recatChip: {
    paddingHorizontal: 8,
    paddingVertical: 4,
    borderRadius: TOKENS.radii.full,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  recatChipText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.text,
  },
  emptyCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.xl,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  emptyText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
})
