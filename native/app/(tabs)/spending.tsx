/**
 * Spending Screen.
 * Monthly spend hero, vs last month elapsed-days comparison,
 * cumulative SVG trend chart, category stacked bar & breakdown,
 * and day-grouped transactions with inline category correction and undo toast.
 * Optimized for instant 0ms mount, zero layout churn, and rock-solid 120 FPS.
 */

import React, { useMemo, useState, useCallback, useRef } from 'react'
import { View, Text, StyleSheet, FlatList, ScrollView, Modal, Pressable } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  Easing,
  runOnJS,
} from 'react-native-reanimated'
import * as Haptics from 'expo-haptics'
import Svg, { Path } from 'react-native-svg'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { MOTION } from '../../src/theme/motion'
import { useReduceMotion } from '../../src/hooks/useReduceMotion'
import { TopBar } from '../../src/components/TopBar'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { TrendChart } from '../../src/components/TrendChart'
import { ProgressRing } from '../../src/components/ProgressRing'
import { ScalePressable } from '../../src/components/ScalePressable'
import { AnimatedPaiseText } from '../../src/components/AnimatedPaiseText'
import { MonogramTile } from '../../src/components/MonogramTile'
import { DisplayAmount } from '../../src/components/DisplayAmount'
import { SwipeableExpenseRow } from '../../src/components/SwipeableExpenseRow'
import { TabSkeletonView } from '../../src/components/Skeleton'
import { EyeIcon, EyeOffIcon } from '../../src/icons'
import { useBalanceMask } from '../../src/context/BalanceMaskContext'
import { useExpenses, useProfile, useLearnedCategories, DataProviderWrapper, defaultMockDataProvider } from '../../src/data/context'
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
import { SMALL_SPEND_MAX_PAISE } from '../../src/config/features'

interface SpendingScreenContentProps {
  isDemoOverride?: boolean
}

const SpendingScreenContent = React.memo(function SpendingScreenContent({
  isDemoOverride = false,
}: SpendingScreenContentProps) {
  const { expenses, deleteExpense, restoreExpense, updateExpense } = useExpenses()
  const { profile } = useProfile()
  const { isMasked, toggleMask } = useBalanceMask()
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

  const isReduceMotion = useReduceMotion()
  const monthOpacity = useSharedValue(1)
  const monthTranslateY = useSharedValue(0)
  const transitionLockRef = useRef<number>(0)

  const triggerMidpointFeedback = useCallback(() => {
    try {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {})
    } catch {}
  }, [])

  const changeMonth = useCallback(
    (newKey: string) => {
      if (newKey === selectedMonthKey) return
      const nowTs = Date.now()
      if (nowTs < transitionLockRef.current) return
      transitionLockRef.current = nowTs + MOTION.durations.monthCrossFade + 50

      try {
        Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {})
      } catch {}

      if (isReduceMotion) {
        setSelectedMonthKey(newKey)
        monthOpacity.value = 0.4
        monthOpacity.value = withTiming(1, { duration: MOTION.durations.reducedFade })
        return
      }

      // 180ms cross-fade plus 8px vertical offset (from MOTION tokens)
      const isOlder = newKey < selectedMonthKey
      const offset = isOlder ? MOTION.offsets.monthOffset : -MOTION.offsets.monthOffset
      const halfDuration = Math.round(MOTION.durations.monthCrossFade / 2)

      // Phase 1: Animate out with vertical offset
      monthOpacity.value = withTiming(
        0,
        { duration: halfDuration, easing: MOTION.easings.easeOut },
        (finished) => {
          'worklet'
          if (finished) {
            runOnJS(setSelectedMonthKey)(newKey)
            runOnJS(triggerMidpointFeedback)()
            monthTranslateY.value = offset

            // Phase 2: Animate in with vertical offset returning to 0
            monthOpacity.value = withTiming(1, {
              duration: halfDuration,
              easing: MOTION.easings.easeOut,
            })
            monthTranslateY.value = withTiming(0, {
              duration: halfDuration,
              easing: MOTION.easings.easeOut,
            })
          }
        }
      )
      monthTranslateY.value = withTiming(-offset, {
        duration: halfDuration,
        easing: MOTION.easings.easeOut,
      })
    },
    [selectedMonthKey, isReduceMotion, monthOpacity, monthTranslateY, triggerMidpointFeedback]
  )

  const handlePrevMonth = () => {
    if (canGoPrev) {
      changeMonth(availableMonths[safeIndex + 1].key)
    }
  }

  const handleNextMonth = () => {
    if (canGoNext) {
      changeMonth(availableMonths[safeIndex - 1].key)
    }
  }

  const monthAnimatedStyle = useAnimatedStyle(() => ({
    flex: 1,
    opacity: monthOpacity.value,
    transform: [{ translateY: monthTranslateY.value }],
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

  const prevMonthExpenses = useMemo(
    () => expenses.filter((e) => e.date.startsWith(prevMonthInfo.key)),
    [expenses, prevMonthInfo.key]
  )

  const smallSpends = useMemo(() => {
    const items = selectedMonthExpenses.filter((e) => e.amountPaise <= SMALL_SPEND_MAX_PAISE)
    return {
      count: items.length,
      totalPaise: items.reduce((sum, e) => sum + e.amountPaise, 0),
    }
  }, [selectedMonthExpenses])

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

  // Virtualized List: Flat list items with deterministic heights
  type FlatSpendingItem =
    | { type: 'header'; id: string; displayDate: string; totalDayPaise: number }
    | { type: 'expense'; id: string; expense: Expense; isBorder: boolean }

  const flatItems = useMemo<FlatSpendingItem[]>(() => {
    const items: FlatSpendingItem[] = []
    for (const group of dayGroups) {
      items.push({
        type: 'header',
        id: `header-${group.date}`,
        displayDate: group.displayDate,
        totalDayPaise: group.totalDayPaise,
      })
      group.expenses.forEach((expense, idx) => {
        items.push({
          type: 'expense',
          id: expense.id,
          expense,
          isBorder: idx > 0,
        })
      })
    }
    return items
  }, [dayGroups])

  const renderSpendingItem = useCallback(
    ({ item }: { item: FlatSpendingItem }) => {
      if (item.type === 'header') {
        return (
          <View style={styles.dayHeader}>
            <Text style={styles.dayTitle}>{item.displayDate}</Text>
            <Text style={styles.dayTotal}>
              {isMasked ? '₹ ••••••' : formatPaise(item.totalDayPaise)}
            </Text>
          </View>
        )
      }
      return (
        <View style={styles.flatExpenseWrap}>
          <SwipeableExpenseRow
            expense={item.expense}
            onPress={() => openAddExpense(item.expense)}
            onDelete={() => handleDeleteExpense(item.expense)}
            isBorder={item.isBorder}
            masked={isMasked}
          />
        </View>
      )
    },
    [openAddExpense, handleDeleteExpense, isMasked]
  )

  const renderListHeader = useCallback(() => (
    <View>
      {/* Hero Card */}
      <View style={styles.heroCard}>
        <View style={styles.heroTopRow}>
          <View style={styles.heroTextContainer}>
            <View style={styles.heroLabelRow}>
              <Text style={styles.heroLabel}>
                {monthTotal === 0
                  ? 'Nothing spent yet this month'
                  : isCurrentMonth
                  ? 'Spent this month'
                  : `Total spent in ${activeMonth.shortName}`}
              </Text>
              <ScalePressable
                accessibilityRole="button"
                accessibilityLabel={isMasked ? 'Reveal balance' : 'Hide balance'}
                onPress={toggleMask}
                haptic="selection"
                hitSlop={{ top: 8, bottom: 8, left: 8, right: 8 }}
                style={styles.eyeBtn}
              >
                {isMasked ? (
                  <EyeOffIcon size={18} color={TOKENS.colors.textSecondary} />
                ) : (
                  <EyeIcon size={18} color={TOKENS.colors.textSecondary} />
                )}
              </ScalePressable>
            </View>

            {monthTotal === 0 ? (
              <Text style={styles.heroAmountZero}>
                {isMasked ? '₹ ••••••' : '₹0'}
              </Text>
            ) : (
              <DisplayAmount valuePaise={monthTotal} size="hero" masked={isMasked} />
            )}

            {prevMonthExpenses.length > 0 && elapsedComparison.prevPeriodTotalPaise > 0 ? (
              <View style={styles.deltaCapsule}>
                <Text
                  style={[
                    styles.comparisonText,
                    { color: elapsedComparison.isHigher ? TOKENS.colors.bad : TOKENS.colors.good },
                  ]}
                  numberOfLines={1}
                >
                  {elapsedComparison.isHigher ? '↑' : '↓'}{' '}
                  {Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))}%
                </Text>
                <Text style={styles.deltaCapsuleLabel} numberOfLines={1} ellipsizeMode="tail">
                  {isCurrentMonth ? 'vs last month so far' : `vs ${prevMonthName} full month`}
                </Text>
              </View>
            ) : null}
          </View>

          {(profile.monthlyBudgetPaise ?? 0) > 0 && isCurrentMonth && (
            <ProgressRing
              percentage={budgetRatio}
              label={`${Math.round(budgetRatio * 100)}%`}
              size={56}
            />
          )}
        </View>

        {/* Cumulative Trend Chart with Touch-Scrubbing & Dashed Limit */}
        <View style={styles.chartContainer}>
          <TrendChart
            currentSeries={cumulativeSeries.currentCumulativePaise}
            prevSeries={cumulativeSeries.prevCumulativePaise}
            maxVal={cumulativeSeries.maxCumulativePaise}
            budgetPaise={(profile.monthlyBudgetPaise ?? 0) > 0 && isCurrentMonth ? budgetPaise : undefined}
          />
        </View>
      </View>

      {/* Small Spends Quiet Metric Card */}
      <View style={styles.smallSpendsCard}>
        <View style={styles.smallSpendsLeft}>
          <Text style={styles.smallSpendsTitle} numberOfLines={1}>
            Small spends (≤ ₹{Math.round(SMALL_SPEND_MAX_PAISE / 100)})
          </Text>
          <Text style={styles.smallSpendsSub} numberOfLines={1} ellipsizeMode="tail">
            {smallSpends.count === 0
              ? `Under ₹${Math.round(SMALL_SPEND_MAX_PAISE / 100)}: none yet`
              : `${smallSpends.count} transactions totaling ${
                  isMasked ? '₹ ••••••' : formatPaise(smallSpends.totalPaise)
                }`}
          </Text>
        </View>
        <View style={styles.smallSpendsBadge}>
          <Text style={styles.smallSpendsCount}>{smallSpends.count}</Text>
        </View>
      </View>

      {/* Categories Section */}
      {categoryTotals.length > 0 && (
        <View style={styles.sectionWrap}>
          <Section title="By category">
            <View style={styles.categoryCard}>
              <StackBar
                parts={categoryTotals.map((c, i) => ({
                  key: c.category,
                  value: c.totalPaise,
                  color: ['#f2f2f0', '#c5c6c8', '#9da0a3', '#787b7f', '#595c61', '#424549'][i % 6],
                }))}
              />

              <View style={styles.categoryList}>
                {categoryTotals.map((cat, idx) => (
                  <View
                    key={cat.category}
                    style={[styles.categoryRow, idx > 0 && styles.rowBorder]}
                  >
                    <View style={styles.catLeft}>
                      <View style={styles.catNameRow}>
                        <View
                          style={[
                            styles.catDot,
                            {
                              backgroundColor:
                                TOKENS.colors.category[cat.category] || TOKENS.colors.textSecondary,
                            },
                          ]}
                        />
                        <Text style={styles.catName} numberOfLines={1} ellipsizeMode="tail">{cat.category}</Text>
                      </View>
                      <View style={styles.catBarTrack}>
                        <View
                          style={[
                            styles.catBarFill,
                            { width: `${Math.min(100, cat.percentage)}%`, backgroundColor: TOKENS.colors.textSecondary },
                          ]}
                        />
                      </View>
                    </View>
                    <View style={styles.catRight}>
                      <DisplayAmount valuePaise={cat.totalPaise} size="base" masked={isMasked} />
                      <Text style={styles.catPercent}>{Math.round(cat.percentage)}%</Text>
                    </View>
                  </View>
                ))}
              </View>
            </View>
          </Section>
        </View>
      )}

      {/* Transactions Section Header */}
      <View style={styles.transactionsHeaderSection}>
        <Text style={styles.sectionTitle}>
          {isCurrentMonth ? 'Transactions' : `Transactions · ${activeMonth.shortName}`}
        </Text>
      </View>
    </View>
  ), [
    isCurrentMonth,
    activeMonth.shortName,
    monthTotal,
    elapsedComparison,
    prevMonthName,
    budgetPaise,
    budgetRatio,
    cumulativeSeries,
    smallSpends,
    categoryTotals,
    isMasked,
    toggleMask,
  ])

  const renderListEmpty = useCallback(
    () => (
      <View style={styles.emptyCard}>
        <Text style={styles.emptyStateTitle}>Add your first expense</Text>
        <Text style={styles.emptyText}>
          {expenses.length === 0
            ? 'Track where your money goes with quick note categorization.'
            : `No expenses recorded for ${activeMonth.name}.`}
        </Text>
        <ScalePressable
          accessibilityRole="button"
          accessibilityLabel="Add first expense"
          onPress={() => openAddExpense()}
          haptic="selection"
          style={styles.emptyAddBtn}
        >
          <Text style={styles.emptyAddBtnText}>Add an expense</Text>
        </ScalePressable>
      </View>
    ),
    [expenses.length, activeMonth.name, openAddExpense]
  )

  if (profile.simulateLoading) {
    return (
      <SafeAreaView edges={['top']} style={styles.safeArea}>
        <TopBar title="Spending" sub={isCurrentMonth ? 'This month' : activeMonth.name} />
        {isDemoOverride && (
          <View style={styles.demoOverrideBanner}>
            <View style={styles.demoOverrideDot} />
            <Text style={styles.demoOverrideText}>Demo data — not saved</Text>
          </View>
        )}
        <TabSkeletonView />
      </SafeAreaView>
    )
  }

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar title="Spending" sub={isCurrentMonth ? 'This month' : activeMonth.name} />

      {isDemoOverride && (
        <View style={styles.demoOverrideBanner}>
          <View style={styles.demoOverrideDot} />
          <Text style={styles.demoOverrideText}>Demo data — not saved</Text>
        </View>
      )}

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
          <Text style={styles.monthPillText} numberOfLines={1} ellipsizeMode="tail">{activeMonth.name}</Text>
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

      {/* Virtualized Month Content with In-Place Fade + Shift */}
      <Animated.View style={[styles.flipContainer, monthAnimatedStyle]}>
        <FlatList
          data={flatItems}
          keyExtractor={(item) => item.id}
          renderItem={renderSpendingItem}
          ListHeaderComponent={renderListHeader}
          ListEmptyComponent={renderListEmpty}
          ListFooterComponent={<View style={{ height: 110 }} />}
          initialNumToRender={12}
          maxToRenderPerBatch={10}
          windowSize={5}
          removeClippedSubviews={true}
          showsVerticalScrollIndicator={false}
          style={styles.scroll}
        />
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
                    setMonthPickerOpen(false)
                    if (m.key !== selectedMonthKey) {
                      setTimeout(() => {
                        changeMonth(m.key)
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
    backfaceVisibility: 'hidden',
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
  heroLabelRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  eyeBtn: {
    padding: 2,
    alignItems: 'center',
    justifyContent: 'center',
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
  heroAmountZero: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 38,
    lineHeight: 46,
    color: TOKENS.colors.textSecondary,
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
    maxWidth: '100%',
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
    flexShrink: 1,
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
  sectionWrap: {
    marginHorizontal: TOKENS.spacing.lg,
    marginBottom: TOKENS.spacing.sm,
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
  catLeft: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
    minWidth: 0,
  },
  catNameRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: 6,
  },
  catColorDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
  },
  catDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
  },
  catName: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13.5,
    color: TOKENS.colors.textPrimary,
    flexShrink: 1,
  },
  catBarTrack: {
    height: 3,
    backgroundColor: 'rgba(255, 255, 255, 0.05)',
    borderRadius: 1.5,
    overflow: 'hidden',
  },
  catBarFill: {
    height: '100%',
    borderRadius: 1.5,
  },
  catRight: {
    alignItems: 'flex-end',
    justifyContent: 'center',
    flexShrink: 0,
  },
  catPercent: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textSecondary,
    marginTop: 2,
  },
  dayGroup: {
    marginBottom: TOKENS.spacing.lg,
  },
  dayHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    minHeight: 36,
    paddingVertical: 4,
    marginBottom: 6,
    marginHorizontal: TOKENS.spacing.lg,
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
    marginLeft: 12,
    marginRight: TOKENS.spacing.md,
  },
  expenseTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.textPrimary,
  },
  expenseCategoryRow: {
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
  expenseCategoryText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 12,
    color: TOKENS.colors.textSecondary,
  },
  expenseRight: {
    alignItems: 'flex-end',
    justifyContent: 'center',
  },
  expenseMethodText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
    marginTop: 2,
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
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    padding: 24,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    marginHorizontal: TOKENS.spacing.lg,
    marginTop: 12,
  },
  emptyStateTitle: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 16,
    color: TOKENS.colors.textPrimary,
    marginBottom: 6,
    textAlign: 'center',
  },
  emptyAddBtn: {
    marginTop: 14,
    backgroundColor: TOKENS.colors.accent,
    paddingHorizontal: 18,
    paddingVertical: 10,
    borderRadius: TOKENS.radii.full,
    alignItems: 'center',
    justifyContent: 'center',
  },
  emptyAddBtnText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 13,
    color: '#0d0e0f',
  },
  flatExpenseWrap: {
    marginHorizontal: TOKENS.spacing.lg,
    backgroundColor: TOKENS.colors.s1,
    overflow: 'hidden',
  },
  transactionsHeaderSection: {
    paddingHorizontal: TOKENS.spacing.lg,
    paddingTop: TOKENS.spacing.xl,
    paddingBottom: TOKENS.spacing.xs,
  },
  sectionTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.textSecondary,
    letterSpacing: -0.1,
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
  smallSpendsCard: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginHorizontal: TOKENS.spacing.lg,
    marginTop: 12,
    paddingHorizontal: 16,
    paddingVertical: 14,
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  smallSpendsLeft: {
    flex: 1,
    minWidth: 0,
  },
  smallSpendsTitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 13,
    color: TOKENS.colors.text,
  },
  smallSpendsSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11.5,
    color: TOKENS.colors.textSecondary,
    marginTop: 2,
    ...TABULAR_NUMS,
  },
  smallSpendsBadge: {
    backgroundColor: TOKENS.colors.s2,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    flexShrink: 0,
    marginLeft: 8,
  },
  smallSpendsCount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 12,
    color: TOKENS.colors.textSecondary,
    ...TABULAR_NUMS,
  },
  demoOverrideBanner: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
    paddingVertical: 6,
    paddingHorizontal: 12,
    marginHorizontal: TOKENS.spacing.lg,
    marginBottom: 8,
    borderRadius: TOKENS.radii.full,
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.25)',
  },
  demoOverrideDot: {
    width: 6,
    height: 6,
    borderRadius: 3,
    backgroundColor: TOKENS.colors.accent,
    marginRight: 6,
  },
  demoOverrideText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11.5,
    color: TOKENS.colors.accent,
  },
})

const SpendingScreen = React.memo(function SpendingScreen() {
  const { profile } = useProfile()
  if (profile.showDemoOnLivePage) {
    return (
      <DataProviderWrapper provider={defaultMockDataProvider}>
        <SpendingScreenContent isDemoOverride={true} />
      </DataProviderWrapper>
    )
  }
  return <SpendingScreenContent isDemoOverride={false} />
})

export default SpendingScreen

