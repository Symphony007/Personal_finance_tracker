/**
 * Insights module: Trend analysis, category comparisons, projections, and summary notes.
 * All monetary amounts are integer paise.
 * Plain TypeScript module with no React or platform APIs.
 * Note: Strictly zero "AI" mentions anywhere.
 */

import {
  Expense,
  getDaysInMonth,
  getPreviousMonthInfo,
  calculateSameElapsedDaysComparison,
  projectMonthEndSpend,
  SameElapsedDaysComparison,
} from './stats'
import { toLocalMonthKey } from './dates'
import { Holding, InvestmentTx, netInvestedThisMonth } from './portfolio'
import { formatPaise } from './money'

export interface InsightNote {
  title: string
  body: string
}

export interface CategoryComparisonRow {
  category: string
  currentMonthPaise: number
  prevMonthPaise: number
}

export interface InsightsData {
  totalSpentPaise: number
  totalInvestedPaise: number
  upiSharePercentage: number
  projectedMonthEndPaise: number
  investRatio: number // invested / spent
  elapsedComparison: SameElapsedDaysComparison
  notes: InsightNote[]
  categoryComparisons: CategoryComparisonRow[]
  bestPerformer: Holding | null
}

/**
 * Calculates insights data based on expenses, investments, and holdings.
 * Derives MoM spend comparisons strictly from same-elapsed-days logic.
 */
export function calculateInsights(
  expenses: Expense[],
  investments: InvestmentTx[],
  holdings: Holding[],
  now: Date = new Date()
): InsightsData {
  const currentYear = now.getFullYear()
  const currentMonth = now.getMonth() + 1
  const currentDay = now.getDate()

  const currentMonthKey = `${currentYear}-${String(currentMonth).padStart(2, '0')}`
  const prevMonthInfo = getPreviousMonthInfo(currentYear, currentMonth)

  const currentMonthExpenses = expenses.filter((e) => e.date.startsWith(currentMonthKey))
  const prevMonthExpenses = expenses.filter((e) => e.date.startsWith(prevMonthInfo.key))

  const totalSpentPaise = currentMonthExpenses.reduce((sum, e) => sum + e.amountPaise, 0)
  const totalInvestedPaise = Math.max(0, netInvestedThisMonth(investments, currentMonthKey))

  const upiSpentPaise = currentMonthExpenses
    .filter((e) => e.method === 'upi')
    .reduce((sum, e) => sum + e.amountPaise, 0)
  const upiSharePercentage =
    totalSpentPaise > 0 ? Math.round((upiSpentPaise / totalSpentPaise) * 100) : 0

  // Project month-end spend using isolated fixed/variable method
  const projection = projectMonthEndSpend(expenses, currentMonthKey, now)
  const projectedMonthEndPaise = projection.projectedTotalPaise

  const investRatio = totalSpentPaise > 0 ? totalInvestedPaise / totalSpentPaise : 0

  // Single source of truth for MoM comparison
  const elapsedComparison = calculateSameElapsedDaysComparison(expenses, now)

  // Category totals
  const currentCategoryMap: Record<string, number> = {}
  for (const e of currentMonthExpenses) {
    currentCategoryMap[e.category] = (currentCategoryMap[e.category] || 0) + e.amountPaise
  }

  const prevCategoryMap: Record<string, number> = {}
  for (const e of prevMonthExpenses) {
    prevCategoryMap[e.category] = (prevCategoryMap[e.category] || 0) + e.amountPaise
  }

  const sortedCategories = Object.entries(currentCategoryMap).sort((a, b) => b[1] - a[1])
  const topCategory = sortedCategories[0]

  // Category comparisons
  const allCategoryNames = Array.from(
    new Set([...Object.keys(currentCategoryMap), ...Object.keys(prevCategoryMap)])
  )

  const categoryComparisons: CategoryComparisonRow[] = allCategoryNames
    .map((name) => ({
      category: name,
      currentMonthPaise: currentCategoryMap[name] || 0,
      prevMonthPaise: prevCategoryMap[name] || 0,
    }))
    .sort((a, b) => b.currentMonthPaise - a.currentMonthPaise)
    .slice(0, 6)

  // Best performing holding
  const eligibleHoldings = holdings.filter(
    (h) => h.type !== 'savings' && h.investedPaise > 0 && h.gainPercentage !== 0
  )
  const bestPerformer =
    eligibleHoldings.length > 0
      ? [...eligibleHoldings].sort((a, b) => b.gainPercentage - a.gainPercentage)[0]
      : null

  // Generate Notes
  const notes: InsightNote[] = []

  if (topCategory && totalSpentPaise > 0) {
    const pct = Math.round((topCategory[1] / totalSpentPaise) * 100)
    notes.push({
      title: `${topCategory[0]} leads your spending`,
      body: `${formatPaise(topCategory[1])}, ${pct}% of this month's total.`,
    })
  }

  // Unified MoM note (same elapsed days comparison)
  if (elapsedComparison.prevPeriodTotalPaise > 0 && totalSpentPaise > 0) {
    const pct = Math.abs(Math.round(elapsedComparison.percentageDiff ?? 0))
    const relation = elapsedComparison.isHigher ? 'above' : 'below'
    notes.push({
      title: `Spending is ${pct}% ${relation} last month`,
      body: `${formatPaise(elapsedComparison.currentPeriodTotalPaise)} through day ${elapsedComparison.elapsedDays} vs ${formatPaise(elapsedComparison.prevPeriodTotalPaise)} at this point last month.`,
    })
  }

  // Category with largest jump
  const jumps = allCategoryNames
    .map((k) => ({
      category: k,
      diff: (currentCategoryMap[k] || 0) - (prevCategoryMap[k] || 0),
    }))
    .filter((j) => j.diff > 0)
    .sort((a, b) => b.diff - a.diff)

  if (jumps.length > 0 && elapsedComparison.prevPeriodTotalPaise > 0) {
    notes.push({
      title: `${jumps[0].category} grew the most`,
      body: `Up ${formatPaise(jumps[0].diff)} compared with last month.`,
    })
  }

  if (totalSpentPaise > 0 && currentDay > 0) {
    const dailyAvg = Math.round(totalSpentPaise / currentDay)
    notes.push({
      title: `Projected month-end spend ${formatPaise(projectedMonthEndPaise)}`,
      body: `You are averaging ${formatPaise(dailyAvg)} a day across ${currentDay} elapsed days.`,
    })
  }

  if (totalInvestedPaise > 0) {
    notes.push({
      title: `${formatPaise(totalInvestedPaise)} added to savings and investments`,
      body: 'Steady monthly contributions compound far better than occasional large ones.',
    })
  } else {
    notes.push({
      title: 'Nothing invested this month yet',
      body: 'Even a small recurring amount builds the habit. Add a transaction in Portfolio.',
    })
  }

  if (totalSpentPaise > 0 && totalInvestedPaise > 0) {
    const ratioTimes100 = Math.round(investRatio * 100)
    notes.push({
      title: `You invest ${formatPaise(ratioTimes100 * 100)} for every ${formatPaise(10000)} you spend`,
      body:
        investRatio < 0.25
          ? 'Spending outweighs investing heavily. Trim your largest discretionary category first.'
          : 'A healthy balance between spending and building wealth.',
    })
  }

  if (bestPerformer) {
    notes.push({
      title: `${bestPerformer.name} is your best performer`,
      body: `${bestPerformer.gainPercentage.toFixed(1)}% return on ${formatPaise(bestPerformer.investedPaise)} invested.`,
    })
  }

  return {
    totalSpentPaise,
    totalInvestedPaise,
    upiSharePercentage,
    projectedMonthEndPaise,
    investRatio,
    elapsedComparison,
    notes,
    categoryComparisons,
    bestPerformer,
  }
}
