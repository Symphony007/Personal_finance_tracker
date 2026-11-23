/**
 * Spending Screen.
 * Monthly spend hero, vs last month elapsed-days comparison,
 * cumulative SVG trend chart, category stacked bar & breakdown,
 * and day-grouped transactions with inline category correction and undo toast.
 * Optimized for instant 0ms mount, zero layout churn, and rock-solid 120 FPS.
 */

import React, { useMemo, useState, useCallback, useRef } from 'react'
import { View, Text, StyleSheet, ScrollView, Modal, Pressable } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  Easing,
} from 'react-native-reanimated'
import * as Haptics from 'expo-haptics'
import Svg, { Path } from 'react-native-svg'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { TrendChart } from '../../src/components/TrendChart'
import { ProgressRing } from '../../src/components/ProgressRing'
import { ScalePressable } from '../../src/components/ScalePressable'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { CategoryIcon } from '../../src/components/CategoryIcon'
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
  getDaysInMonth,
  getPreviousMonthInfo,
  Expense,
} from '../../src/modules/stats'
import { CATEGORIES } from '../../src/modules/categorize'
import { toLocalMonthKey } from '../../src/modules/dates'

const SpendingScreen = React.memo(function SpendingScreen() {
  const { expenses, deleteExpense, restoreExpense, updateExpense } = useExpenses()
  const { profile } = useProfile()
  const { openAddExpense } = useSheets()
  const { showToast } = useToast()
  const { learn } = useLearnedCategories()

  const [editingCategoryId, setEditingCategoryId] = useState<string | null>(null)
  const [monthPickerOpen, setMonthPickerOpen] = useState(false)

  const now = useMemo(() => new Date(), [])
  const currentMonthKey = toLocalMonthKey(now)
  const currentYear = now.getFullYear()
  const currentMonth = now.getMonth() + 1

  // Compute earliest registered month key (from profile or earliest expense)
  const earliestMonthKey = useMemo(() => {
    let earliest = profile.memberSince ? profile.memberSince.slice(0, 7) : currentMonthKey
    for (const e of expenses) {
      const eMonth = e.date.slice(0, 7)
      if (eMonth < earliest) {
        earliest = eMonth
      }
    }
    return earliest
  }, [profile.memberSince, expenses, currentMonthKey])

  // Build ordered list of available months from current down to registration month
  const availableMonths = useMemo(() => {
    const list: Array<{
      key: string
      name: string
      shortName: string
      year: number
      month: number
      totalPaise: number
    }> = []

    let curY = currentYear
    let curM = currentMonth
    let count = 0
    const limit = earliestMonthKey && earliestMonthKey <= currentMonthKey ? earliestMonthKey : currentMonthKey

    while (count++ < 36) {
      const key = `${curY}-${String(curM).padStart(2, '0')}`
      const d = new Date(curY, curM - 1, 1)
      const name = d.toLocaleString('en', { month: 'long', year: 'numeric' })
      const shortName = d.toLocaleString('en', { month: 'short', year: 'numeric' })
      const totalPaise = calculateMonthlyTotal(expenses, key)

      list.push({ key, name, shortName, year: curY, month: curM, totalPaise })

      if (key <= limit) break

      curM -= 1
      if (curM < 1) {
        curM = 12
        curY -= 1
      }
    }

    return list.length > 0
      ? list
      : [
          {
            key: currentMonthKey,
            name: now.toLocaleString('en', { month: 'long', year: 'numeric' }),
            shortName: now.toLocaleString('en', { month: 'short', year: 'numeric' }),
            year: currentYear,
            month: currentMonth,
            totalPaise: 0,
          },
        ]
  }, [currentYear, currentMonth, earliestMonthKey, expenses, currentMonthKey, now])

  const [selectedMonthKey, setSelectedMonthKey] = useState<string>(currentMonthKey)

  // Ensure active index is safe
  const activeMonthIndex = availableMonths.findIndex((m) => m.key === selectedMonthKey)
  const safeIndex = activeMonthIndex >= 0 ? activeMonthIndex : 0
  const activeMonth = availableMonths[safeIndex] || {
    key: currentMonthKey,
    name: now.toLocaleString('en', { month: 'long', year: 'numeric' }),
    shortName: now.toLocaleString('en', { month: 'short', year: 'numeric' }),
    year: currentYear,
    month: currentMonth,
    totalPaise: 0,
  }

  const isCurrentMonth = activeMonth.key === currentMonthKey
  const canGoPrev = safeIndex < availableMonths.length - 1
  const canGoNext = safeIndex > 0

  // 3D Flip transition values for smooth month navigation
  const isTransitioningRef = useRef(false)
  const flipRotation = useSharedValue(0)
  const flipTranslateX = useSharedValue(0)
  const flipOpacity = useSharedValue(1)
  const flipScale = useSharedValue(1)

  const changeMonthWithFlip = useCallback(
    (newKey: string, direction: 'prev' | 'next') => {
      if (isTransitioningRef.current || newKey === selectedMonthKey) return
      isTransitioningRef.current = true

      try {
        Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {})
      } catch {}

      // Direction sign: 'prev' flips out to the right (+), 'next' flips out to the left (-)
      const sign = direction === 'prev' ? 1 : -1

      // Phase 1: Flip out current month with 3D perspective
      flipRotation.value = withTiming(sign * 18, { duration: 130, easing: Easing.in(Easing.cubic) })
      flipTranslateX.value = withTiming(sign * 32, { duration: 130, easing: Easing.in(Easing.cubic) })
      flipOpacity.value = withTiming(0, { duration: 110 })
      flipScale.value = withTiming(0.96, { duration: 130 })

      setTimeout(() => {
        // Swap month state
        setSelectedMonthKey(newKey)

        // Reset to incoming angle on the opposite side
        flipRotation.value = -sign * 18
        flipTranslateX.value = -sign * 32
        flipOpacity.value = 0
        flipScale.value = 0.96

        // Phase 2: Velvety spring flip in
        flipRotation.value = withSpring(0, { damping: 20, stiffness: 220, mass: 0.7 })
        flipTranslateX.value = withSpring(0, { damping: 20, stiffness: 220, mass: 0.7 })
        flipOpacity.value = withTiming(1, { duration: 200, easing: Easing.out(Easing.quad) })
        flipScale.value = withSpring(1, { damping: 20, stiffness: 220, mass: 0.7 })

        setTimeout(() => {
          isTransitioningRef.current = false
        }, 220)
      }, 130)
    },
    [selectedMonthKey, flipRotation, flipTranslateX, flipOpacity, flipScale]
  )

  const handlePrevMonth = () => {
    if (canGoPrev) {
      changeMonthWithFlip(availableMonths[safeIndex + 1].key, 'prev')
    }
  }

  const handleNextMonth = () => {
    if (canGoNext) {
      changeMonthWithFlip(availableMonths[safeIndex - 1].key, 'next')
    }
  }

  const flipAnimatedStyle = useAnimatedStyle(() => ({
    flex: 1,
    opacity: flipOpacity.value,
    transform: [
      { perspective: 1200 },
      { translateX: flipTranslateX.value },
      { rotateY: `${flipRotation.value}deg` },
      { scale: flipScale.value },
    ],
  }))

  const selectedMonthExpenses = useMemo(
    () => expenses.filter((e) => e.date.startsWith(activeMonth.key)),
    [expenses, activeMonth.key]
  )

  const monthTotal = useMemo(
    () => calculateMonthlyTotal(expenses, activeMonth.key),
    [expenses, activeMonth.key]
  )

  const nowForStats = useMemo(() => {
    if (isCurrentMonth) {
      return now
    }
    const daysInMonth = getDaysInMonth(activeMonth.year, activeMonth.month)
    return new Date(activeMonth.year, activeMonth.month - 1, daysInMonth)
  }, [isCurrentMonth, now, activeMonth.year, activeMonth.month])

  const prevMonthInfo = useMemo(
    () => getPreviousMonthInfo(activeMonth.year, activeMonth.month),
    [activeMonth.year, activeMonth.month]
  )
  const prevMonthName = useMemo(() => {
    const d = new Date(prevMonthInfo.year, prevMonthInfo.month - 1, 1)
    return d.toLocaleString('en', { month: 'short' })
  }, [prevMonthInfo])

  const elapsedComparison = useMemo(
    () => calculateSameElapsedDaysComparison(expenses, nowForStats),
    [expenses, nowForStats]
  )

  const cumulativeSeries = useMemo(
    () => calculateCumulativeSeries(expenses, nowForStats),
    [expenses, nowForStats]
  )

  const categoryTotals = useMemo(
    () => calculateCategoryTotals(expenses, activeMonth.key),
    [expenses, activeMonth.key]
  )

  const dayGroups = useMemo(
    () => groupExpensesByDay(selectedMonthExpenses, nowForStats),
    [selectedMonthExpenses, nowForStats]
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
      <TopBar title="Spending" sub={isCurrentMonth ? 'This month' : activeMonth.name} />

      {/* Month Navigator Header Bar */}
      <View style={styles.monthNavRow}>
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="View previous month"
          onPress={handlePrevMonth}
          disabled={!canGoPrev}
          haptic="light"
          style={[styles.monthNavArrow, !canGoPrev && styles.monthNavArrowDisabled]}
        >
          <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={canGoPrev ? TOKENS.colors.text : 'rgba(255, 255, 255, 0.2)'} strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round">
            <Path d="M15 18l-6-6 6-6" />
          </Svg>
        </ScalePressable>

        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="Choose month"
          onPress={() => setMonthPickerOpen(true)}
          haptic="selection"
          style={styles.monthPill}
        >
          <Text style={styles.monthPillText}>{activeMonth.name}</Text>
          {isCurrentMonth ? (
            <View style={styles.currentMonthBadge}>
              <Text style={styles.currentMonthBadgeText}>CURRENT</Text>
            </View>
          ) : (
            <View style={styles.pastMonthBadge}>
              <Text style={styles.pastMonthBadgeText}>PAST</Text>
            </View>
          )}
          <Svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.textWhite60} strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round">
            <Path d="M6 9l6 6 6-6" />
          </Svg>
        </ScalePressable>

        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="View next month"
          onPress={handleNextMonth}
          disabled={!canGoNext}
          haptic="light"
          style={[styles.monthNavArrow, !canGoNext && styles.monthNavArrowDisabled]}
        >
          <Svg width={18} height={18} viewBox="0 0 24 24" fill="none" stroke={canGoNext ? TOKENS.colors.text : 'rgba(255, 255, 255, 0.2)'} strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round">
            <Path d="M9 18l6-6-6-6" />
          </Svg>
        </ScalePressable>
      </View>

      {/* 3D Flippable Dashboard Content */}
      <Animated.View style={[styles.flipContainer, flipAnimatedStyle]}>
        <ScrollView
          style={styles.scroll}
          contentContainerStyle={styles.scrollContent}
          showsVerticalScrollIndicator={false}
          removeClippedSubviews={true}
        >
          {/* Hero Card */}
        <View style={styles.heroCard}>
          <View style={styles.heroTopRow}>
            <View style={styles.heroTextContainer}>
              <Text style={styles.heroLabel}>
                {isCurrentMonth ? 'Spent this month' : `Total spent in ${activeMonth.shortName}`}
              </Text>
              <AnimatedPaiseText
                valuePaise={monthTotal}
                style={styles.heroAmount}
              />
              {elapsedComparison.prevPeriodTotalPaise > 0 ? (
                <View style={styles.deltaCapsule}>
                  <Text
                    style={[
                      styles.comparisonText,
                      { color: elapsedComparison.isHigher ? TOKENS.colors.bad : TOKENS.colors.good },
                    ]}
                  >
                    {elapsedComparison.isHigher ? '↑' : '↓'}{' '}
                    {Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))}%
                  </Text>
                  <Text style={styles.deltaCapsuleLabel}>
                    {isCurrentMonth ? 'vs last month so far' : `vs ${prevMonthName} full month`}
                  </Text>
                </View>
              ) : null}
            </View>

            {budgetPaise > 0 && isCurrentMonth && (
              <ProgressRing
                percentage={budgetRatio}
                label={`${Math.round(budgetRatio * 100)}%`}
                size={56}
              />
            )}
          </View>

          {/* Cumulative Trend Chart */}
          <View style={styles.chartContainer}>
            <TrendChart
              currentSeries={cumulativeSeries.currentCumulativePaise}
              prevSeries={cumulativeSeries.prevCumulativePaise}
              maxVal={cumulativeSeries.maxCumulativePaise}
            />

            <View style={styles.chartLegend}>
              <View style={styles.legendItem}>
                <View style={[styles.legendDot, { backgroundColor: TOKENS.colors.lime }]} />
                <Text style={styles.legendText}>
                  {isCurrentMonth ? 'This month' : activeMonth.shortName}
                </Text>
              </View>
              <View style={styles.legendItem}>
                <View style={[styles.legendDot, { backgroundColor: 'rgba(255, 255, 255, 0.25)' }]} />
                <Text style={styles.legendText}>
                  {isCurrentMonth ? 'Last month' : prevMonthName}
                </Text>
              </View>
              {budgetPaise > 0 && (
                <Text style={styles.legendLimit}>Limit {formatPaise(budgetPaise)}</Text>
              )}
            </View>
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
                      <View style={[styles.catSquircle, { backgroundColor: `${color}14` }]}>
                        <CategoryIcon category={cat.category} color={color} size={15} />
                      </View>
                      <Text style={styles.catName}>{cat.category}</Text>
                      <Text style={styles.catAmount}>{formatPaise(cat.totalPaise)}</Text>
                      <View style={styles.percentBadge}>
                        <Text style={styles.catPercent}>{Math.round(cat.percentage)}%</Text>
                      </View>
                    </View>
                  )
                })}
              </View>
            </View>
          </Section>
        )}

        {/* Transactions Section */}
        <Section title={isCurrentMonth ? 'Transactions' : `Transactions · ${activeMonth.shortName}`}>
          {dayGroups.length === 0 ? (
            <View style={styles.emptyCard}>
              <Text style={styles.emptyText}>
                No expenses recorded for {activeMonth.name}.
              </Text>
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
                          <View style={[styles.catSquircleExpense, { backgroundColor: `${color}14` }]}>
                            <CategoryIcon category={expense.category} color={color} size={17} />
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

                          {/* Refined Vector Edit Action */}
                          <ScalePressable
                            accessibilityRole="button"
                            accessibilityLabel="Edit expense"
                            onPress={() => openAddExpense(expense)}
                            haptic="selection"
                            style={styles.actionBtn}
                          >
                            <Svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.textMuted} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
                              <Path d="M17 3a2.828 2.828 0 1 1 4 4L7.5 20.5 2 22l1.5-5.5L17 3z" />
                            </Svg>
                          </ScalePressable>

                          {/* Refined Vector Delete Action */}
                          <ScalePressable
                            accessibilityRole="button"
                            accessibilityLabel="Delete expense"
                            onPress={() => handleDeleteExpense(expense)}
                            haptic="medium"
                            style={styles.actionBtn}
                          >
                            <Svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.textSubtle} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
                              <Path d="M18 6L6 18M6 6l12 12" />
                            </Svg>
                          </ScalePressable>
                        </View>

                        {/* Inline Category Correction Drawer */}
                        {isRecatOpen && (
                          <View style={styles.recatDrawer}>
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
                          </View>
                        )}
                      </View>
                    )
                  })}
                </View>
              </View>
            ))
          )}
        </Section>
      </ScrollView>
    </Animated.View>

    {/* Month Selection Modal Bottom Sheet */}
    <Modal
      visible={monthPickerOpen}
      transparent
      animationType="fade"
      onRequestClose={() => setMonthPickerOpen(false)}
    >
      <Pressable style={styles.pickerScrim} onPress={() => setMonthPickerOpen(false)}>
        <View style={styles.pickerSheet}>
          <View style={styles.pickerHandle} />

          <View style={styles.pickerHeader}>
            <View>
              <Text style={styles.pickerTitle}>Spending History</Text>
              <Text style={styles.pickerSubtitle}>
                {profile.memberSince
                  ? `Account registered ${new Date(profile.memberSince).toLocaleDateString('en-IN', { month: 'short', year: 'numeric' })}`
                  : 'All recorded months'}
              </Text>
            </View>

            <ScalePressable
              accessibilityRole="button"
              accessibilityLabel="Close month picker"
              onPress={() => setMonthPickerOpen(false)}
              haptic="light"
              style={styles.pickerCloseBtn}
            >
              <Svg width={16} height={16} viewBox="0 0 24 24" fill="none" stroke={TOKENS.colors.textMuted} strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round">
                <Path d="M18 6L6 18M6 6l12 12" />
              </Svg>
            </ScalePressable>
          </View>

          <ScrollView style={styles.pickerList} showsVerticalScrollIndicator={false}>
            {availableMonths.map((m, idx) => {
              const isSelected = m.key === activeMonth.key
              const isCurrent = m.key === currentMonthKey

              return (
                <ScalePressable
                  key={m.key}
                  onPress={() => {
                    const targetIdx = availableMonths.findIndex((item) => item.key === m.key)
                    const dir = targetIdx > safeIndex ? 'prev' : 'next'
                    setMonthPickerOpen(false)
                    if (m.key !== selectedMonthKey) {
                      setTimeout(() => {
                        changeMonthWithFlip(m.key, dir)
                      }, 120)
                    }
                  }}
                  haptic="selection"
                  style={[
                    styles.pickerRow,
                    idx > 0 && styles.rowBorder,
                    isSelected && styles.pickerRowSelected,
                  ]}
                >
                    <View style={styles.pickerRowLeft}>
                      <View style={styles.pickerRowTitleWrap}>
                        <Text style={[styles.pickerRowName, isSelected && styles.pickerRowNameActive]}>
                          {m.name}
                        </Text>
                        {isCurrent && (
                          <View style={styles.currentMonthBadgeSmall}>
                            <Text style={styles.currentMonthBadgeSmallText}>CURRENT</Text>
                          </View>
                        )}
                      </View>
                      <Text style={styles.pickerRowSpend}>
                        {m.totalPaise > 0 ? `${formatPaise(m.totalPaise)} total spend` : 'No spend recorded'}
                      </Text>
                    </View>

                    {isSelected ? (
                      <View style={styles.pickerCheckCircle}>
                        <Svg width={14} height={14} viewBox="0 0 24 24" fill="none" stroke="#000000" strokeWidth={2.6} strokeLinecap="round" strokeLinejoin="round">
                          <Path d="M20 6L9 17l-5-5" />
                        </Svg>
                      </View>
                    ) : (
                      <Text style={styles.pickerRowChevron}>›</Text>
                    )}
                  </ScalePressable>
                )
              })}
            </ScrollView>
          </View>
        </Pressable>
      </Modal>
    </SafeAreaView>
  )
})

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
  flipContainer: {
    flex: 1,
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    paddingHorizontal: TOKENS.spacing.lg,
    paddingBottom: 110,
  },
  heroCard: {
    backgroundColor: '#111316',
    borderRadius: 24,
    paddingHorizontal: 20,
    paddingTop: 20,
    paddingBottom: 18,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.07)',
    marginBottom: TOKENS.spacing.xl,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 6 },
    shadowOpacity: 0.35,
    shadowRadius: 16,
    elevation: 6,
  },
  heroTopRow: {
    flexDirection: 'row',
    alignItems: 'flex-start',
    justifyContent: 'space-between',
    marginBottom: TOKENS.spacing.md,
  },
  heroTextContainer: {
    flex: 1,
  },
  heroLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 13,
    color: TOKENS.colors.textWhite45,
    letterSpacing: -0.1,
  },
  heroAmount: {
    fontSize: 38,
    lineHeight: 46,
    color: TOKENS.colors.text,
    letterSpacing: -1,
    marginTop: 4,
  },
  deltaCapsule: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 8,
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
    paddingHorizontal: 9,
    paddingVertical: 3.5,
    borderRadius: 20,
    alignSelf: 'flex-start',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.05)',
  },
  comparisonText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11.5,
    ...TABULAR_NUMS,
  },
  deltaCapsuleLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite45,
    marginLeft: 5,
  },
  chartContainer: {
    marginTop: TOKENS.spacing.xs,
  },
  chartLegend: {
    flexDirection: 'row',
    alignItems: 'center',
    flexWrap: 'wrap',
    gap: TOKENS.spacing.md,
    marginTop: 8,
    paddingHorizontal: 2,
  },
  legendItem: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 6,
  },
  legendDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  legendText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite60,
  },
  legendLimit: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite45,
    marginLeft: 'auto',
    ...TABULAR_NUMS,
  },
  categoryCard: {
    backgroundColor: '#121518',
    borderRadius: 22,
    padding: 18,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
  },
  categoryList: {
    marginTop: TOKENS.spacing.md,
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 10,
  },
  catSquircle: {
    width: 32,
    height: 32,
    borderRadius: 9,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: TOKENS.spacing.md,
  },
  catName: {
    flex: 1,
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.text,
  },
  catAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 13.5,
    color: TOKENS.colors.text,
    marginRight: TOKENS.spacing.md,
    ...TABULAR_NUMS,
  },
  percentBadge: {
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
    paddingHorizontal: 6,
    paddingVertical: 2,
    borderRadius: 6,
    minWidth: 36,
    alignItems: 'center',
  },
  catPercent: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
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
    paddingHorizontal: 4,
  },
  dayTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    textTransform: 'uppercase',
    letterSpacing: 0.5,
  },
  dayTotal: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    ...TABULAR_NUMS,
  },
  dayCard: {
    backgroundColor: '#121518',
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
    overflow: 'hidden',
  },
  expenseRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 14,
    minHeight: 58,
  },
  catSquircleExpense: {
    width: 38,
    height: 38,
    borderRadius: 11,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: 12,
  },
  expenseDetails: {
    flex: 1,
    marginRight: 8,
  },
  expenseTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.text,
  },
  subButton: {
    paddingVertical: 2,
  },
  expenseSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textWhite45,
  },
  expenseAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 14,
    color: TOKENS.colors.text,
    marginRight: 4,
    ...TABULAR_NUMS,
  },
  actionBtn: {
    width: 36,
    height: 36,
    borderRadius: 18,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: 'rgba(255, 255, 255, 0.03)',
    marginLeft: 4,
  },
  recatDrawer: {
    backgroundColor: 'rgba(0, 0, 0, 0.35)',
    paddingHorizontal: 14,
    paddingVertical: 12,
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.04)',
  },
  recatHint: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.lime,
    marginBottom: 8,
  },
  recatChipsRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 6,
  },
  recatChip: {
    paddingHorizontal: 10,
    paddingVertical: 5,
    borderRadius: 20,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
  },
  recatChipText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.text,
  },
  emptyCard: {
    backgroundColor: '#121518',
    borderRadius: 20,
    padding: 24,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
  },
  emptyText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12.5,
    color: TOKENS.colors.textWhite45,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: 'rgba(255, 255, 255, 0.04)',
  },
  monthNavRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.lg,
    paddingVertical: 8,
    marginBottom: 4,
  },
  monthNavArrow: {
    width: 38,
    height: 38,
    borderRadius: 12,
    backgroundColor: '#121518',
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.06)',
  },
  monthNavArrowDisabled: {
    opacity: 0.3,
    backgroundColor: 'transparent',
    borderColor: 'transparent',
  },
  monthPill: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    backgroundColor: '#121518',
    borderRadius: 20,
    paddingHorizontal: 14,
    paddingVertical: 8,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.07)',
    flexShrink: 1,
    minWidth: 0,
  },
  monthPillText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.text,
    flexShrink: 1,
  },
  currentMonthBadge: {
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
    paddingHorizontal: 7,
    paddingVertical: 2,
    borderRadius: 4,
    flexShrink: 0,
  },
  currentMonthBadgeText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 9.5,
    color: TOKENS.colors.lime,
    letterSpacing: 0.6,
  },
  pastMonthBadge: {
    backgroundColor: 'rgba(255, 255, 255, 0.06)',
    paddingHorizontal: 6,
    paddingVertical: 2,
    borderRadius: 4,
  },
  pastMonthBadgeText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 9.5,
    color: TOKENS.colors.textWhite60,
    letterSpacing: 0.6,
  },
  pickerScrim: {
    flex: 1,
    backgroundColor: 'rgba(0, 0, 0, 0.72)',
    justifyContent: 'flex-end',
  },
  pickerSheet: {
    backgroundColor: '#131518',
    borderTopLeftRadius: 28,
    borderTopRightRadius: 28,
    paddingTop: 12,
    paddingBottom: 40,
    paddingHorizontal: 20,
    maxHeight: '75%',
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.08)',
  },
  pickerHandle: {
    width: 36,
    height: 4,
    borderRadius: 2,
    backgroundColor: 'rgba(255, 255, 255, 0.2)',
    alignSelf: 'center',
    marginBottom: 16,
  },
  pickerHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 16,
    paddingHorizontal: 4,
  },
  pickerTitle: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 18,
    color: TOKENS.colors.text,
  },
  pickerSubtitle: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  pickerCloseBtn: {
    width: 34,
    height: 34,
    borderRadius: 17,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  pickerList: {
    maxHeight: 380,
  },
  pickerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: 14,
    paddingHorizontal: 12,
    borderRadius: 14,
  },
  pickerRowSelected: {
    backgroundColor: 'rgba(255, 255, 255, 0.04)',
  },
  pickerRowLeft: {
    flex: 1,
  },
  pickerRowTitleWrap: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  pickerRowName: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14.5,
    color: TOKENS.colors.text,
  },
  pickerRowNameActive: {
    fontFamily: TOKENS.fonts.semiBold,
    color: TOKENS.colors.lime,
  },
  currentMonthBadgeSmall: {
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
    paddingHorizontal: 5,
    paddingVertical: 1.5,
    borderRadius: 4,
  },
  currentMonthBadgeSmallText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 9,
    color: TOKENS.colors.lime,
    letterSpacing: 0.5,
  },
  pickerRowSpend: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textWhite45,
    marginTop: 3,
    ...TABULAR_NUMS,
  },
  pickerCheckCircle: {
    width: 24,
    height: 24,
    borderRadius: 12,
    backgroundColor: TOKENS.colors.lime,
    alignItems: 'center',
    justifyContent: 'center',
  },
  pickerRowChevron: {
    fontSize: 18,
    color: TOKENS.colors.textWhite30,
  },
})

export default SpendingScreen

