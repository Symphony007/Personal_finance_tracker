import { describe, it, expect } from 'vitest'
import {
  calculateMonthlyTotal,
  calculateCategoryTotals,
  calculateSameElapsedDaysComparison,
  calculateCumulativeSeries,
  groupExpensesByDay,
  projectMonthEndSpend,
} from './stats'
import { calculateInsights } from './insights'
import { SMALL_SPEND_MAX_PAISE } from '../config/features'

describe('Stage 3: Zero Data and Empty State Mathematical Safety', () => {
  const emptyExpenses: any[] = []
  const testNow = new Date(2026, 10, 15) // 15 Nov 2026

  it('guarantees no NaN or Infinity for monthly total on zero expenses', () => {
    const total = calculateMonthlyTotal(emptyExpenses, '2026-11')
    expect(total).toBe(0)
    expect(Number.isNaN(total)).toBe(false)
    expect(Number.isFinite(total)).toBe(true)
  })

  it('guarantees empty category totals on zero expenses', () => {
    const catTotals = calculateCategoryTotals(emptyExpenses, '2026-11')
    expect(catTotals).toEqual([])
  })

  it('guarantees same elapsed comparison returns null percentageDiff without NaN or Infinity', () => {
    const comparison = calculateSameElapsedDaysComparison(emptyExpenses, testNow)
    expect(comparison.currentPeriodTotalPaise).toBe(0)
    expect(comparison.prevPeriodTotalPaise).toBe(0)
    expect(comparison.percentageDiff).toBeNull()
    expect(comparison.isHigher).toBe(false)
  })

  it('guarantees cumulative series returns valid max value and numeric array without NaN', () => {
    const series = calculateCumulativeSeries(emptyExpenses, testNow)
    expect(series.maxCumulativePaise).toBeGreaterThanOrEqual(100)
    expect(Number.isNaN(series.maxCumulativePaise)).toBe(false)
    expect(series.currentCumulativePaise.length).toBeGreaterThan(0)
    for (const val of series.currentCumulativePaise) {
      if (val !== null) {
        expect(Number.isNaN(val)).toBe(false)
        expect(Number.isFinite(val)).toBe(true)
      }
    }
  })

  it('guarantees day grouping returns empty list on zero expenses', () => {
    const grouped = groupExpensesByDay(emptyExpenses, testNow)
    expect(grouped).toEqual([])
  })

  it('guarantees month-end projection returns zero pace and zero projection on empty data', () => {
    const projection = projectMonthEndSpend(emptyExpenses, '2026-11', testNow)
    expect(projection.projectedTotalPaise).toBe(0)
    expect(projection.variableDailyPacePaise).toBe(0)
    expect(Number.isNaN(projection.projectedTotalPaise)).toBe(false)
    expect(Number.isFinite(projection.projectedTotalPaise)).toBe(true)
  })

  it('guarantees insights engine yields 0 ratios without NaN or division by zero', () => {
    const insights = calculateInsights(emptyExpenses, [], [], testNow)
    expect(insights.totalSpentPaise).toBe(0)
    expect(insights.totalInvestedPaise).toBe(0)
    expect(insights.upiSharePercentage).toBe(0)
    expect(insights.investRatio).toBe(0)
    expect(Number.isNaN(insights.upiSharePercentage)).toBe(false)
    expect(Number.isNaN(insights.investRatio)).toBe(false)
    expect(Number.isFinite(insights.investRatio)).toBe(true)
  })

  it('calculates small spends with SMALL_SPEND_MAX_PAISE accurately for 0 and non-zero expenses', () => {
    expect(SMALL_SPEND_MAX_PAISE).toBe(10000) // ₹100

    // Zero expenses
    const matchingZero = emptyExpenses.filter((e) => e.amountPaise <= SMALL_SPEND_MAX_PAISE)
    expect(matchingZero).toHaveLength(0)

    // With expenses
    const sample = [
      { id: '1', amountPaise: 4000 }, // ₹40 <= 100
      { id: '2', amountPaise: 9900 }, // ₹99 <= 100
      { id: '3', amountPaise: 10000 }, // ₹100 <= 100
      { id: '4', amountPaise: 10100 }, // ₹101 > 100
    ]
    const matchingSample = sample.filter((e) => e.amountPaise <= SMALL_SPEND_MAX_PAISE)
    expect(matchingSample).toHaveLength(3)
    const sum = matchingSample.reduce((s, e) => s + e.amountPaise, 0)
    expect(sum).toBe(23900) // ₹239
  })
})
