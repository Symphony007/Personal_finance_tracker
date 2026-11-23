/**
 * Statistics module: Monthly aggregations, category breakdowns, cumulative series,
 * projection modeling, and same-elapsed-days comparisons.
 * Plain TypeScript module with no React or DOM dependencies.
 */

import {
  toLocalDateString,
  toLocalMonthKey,
  formatFriendlyDate,
} from './dates'

export interface Expense {
  id: string
  amountPaise: number
  note: string
  category: string
  date: string // YYYY-MM-DD
  method: 'upi' | 'cash'
  createdAt: string // ISO 8601
}

export function getDaysInMonth(year: number, month1Indexed: number): number {
  return new Date(year, month1Indexed, 0).getDate()
}

export function getMonthKey(dateStr: string): string {
  return dateStr.slice(0, 7)
}

export function getPreviousMonthInfo(
  year: number,
  month1Indexed: number
): { year: number; month: number; key: string } {
  let prevYear = year
  let prevMonth = month1Indexed - 1
  if (prevMonth < 1) {
    prevMonth = 12
    prevYear -= 1
  }
  const key = `${prevYear}-${String(prevMonth).padStart(2, '0')}`
  return { year: prevYear, month: prevMonth, key }
}

/**
 * Calculates total spending in paise for a given month.
 */
export function calculateMonthlyTotal(expenses: Expense[], monthKey: string): number {
  return expenses
    .filter((e) => e.date.startsWith(monthKey))
    .reduce((sum, e) => sum + e.amountPaise, 0)
}

export interface CategoryBreakdown {
  category: string
  totalPaise: number
  percentage: number // 0 to 100
}

/**
 * Calculates category breakdown sorted from highest to lowest spend.
 */
export function calculateCategoryTotals(
  expenses: Expense[],
  monthKey: string
): CategoryBreakdown[] {
  const monthExpenses = expenses.filter((e) => e.date.startsWith(monthKey))
  const total = monthExpenses.reduce((sum, e) => sum + e.amountPaise, 0)

  const map: Record<string, number> = {}
  for (const e of monthExpenses) {
    map[e.category] = (map[e.category] || 0) + e.amountPaise
  }

  return Object.entries(map)
    .sort((a, b) => b[1] - a[1])
    .map(([category, totalPaise]) => ({
      category,
      totalPaise,
      percentage: total > 0 ? (totalPaise / total) * 100 : 0,
    }))
}

export interface SameElapsedDaysComparison {
  currentPeriodTotalPaise: number
  prevPeriodTotalPaise: number
  diffPaise: number
  percentageDiff: number | null // null if prev period has 0 spend
  elapsedDays: number
  isHigher: boolean
}

/**
 * Single source of truth for Month-over-Month comparisons.
 * Compares spending in current month up to day D with spending in previous month up to the same day D.
 */
export function calculateSameElapsedDaysComparison(
  expenses: Expense[],
  now: Date = new Date()
): SameElapsedDaysComparison {
  const currentYear = now.getFullYear()
  const currentMonth = now.getMonth() + 1
  const currentElapsedDays = now.getDate()

  const currentMonthKey = `${currentYear}-${String(currentMonth).padStart(2, '0')}`
  const prevMonthInfo = getPreviousMonthInfo(currentYear, currentMonth)
  const prevMonthDays = getDaysInMonth(prevMonthInfo.year, prevMonthInfo.month)
  const prevElapsedDays = Math.min(currentElapsedDays, prevMonthDays)

  // Current period total up to elapsed days
  const currentPeriodExpenses = expenses.filter((e) => {
    if (!e.date.startsWith(currentMonthKey)) return false
    const day = parseInt(e.date.slice(8, 10), 10)
    return day <= currentElapsedDays
  })
  const currentPeriodTotalPaise = currentPeriodExpenses.reduce((sum, e) => sum + e.amountPaise, 0)

  // Previous period total up to same elapsed days
  const prevPeriodExpenses = expenses.filter((e) => {
    if (!e.date.startsWith(prevMonthInfo.key)) return false
    const day = parseInt(e.date.slice(8, 10), 10)
    return day <= prevElapsedDays
  })
  const prevPeriodTotalPaise = prevPeriodExpenses.reduce((sum, e) => sum + e.amountPaise, 0)

  const diffPaise = currentPeriodTotalPaise - prevPeriodTotalPaise
  const percentageDiff =
    prevPeriodTotalPaise > 0
      ? ((currentPeriodTotalPaise - prevPeriodTotalPaise) / prevPeriodTotalPaise) * 100
      : null

  return {
    currentPeriodTotalPaise,
    prevPeriodTotalPaise,
    diffPaise,
    percentageDiff,
    elapsedDays: currentElapsedDays,
    isHigher: diffPaise > 0,
  }
}

export const DEFAULT_FIXED_CATEGORIES = ['Housing & Rent']

export interface SpendProjection {
  projectedTotalPaise: number
  fixedSpentPaise: number
  variableSpentPaise: number
  variableDailyPacePaise: number
  projectedVariablePaise: number
  elapsedDays: number
  totalDaysInMonth: number
}

/**
 * Projects month-end spending without spreading one-off or recurring lumps (like rent) across days.
 * Variable spending is projected by daily pace, while fixed lump items are added separately.
 */
export function projectMonthEndSpend(
  expenses: Expense[],
  monthKey: string,
  now: Date = new Date(),
  fixedCategories: string[] = DEFAULT_FIXED_CATEGORIES
): SpendProjection {
  const [year, month] = monthKey.split('-').map(Number)
  const totalDaysInMonth = getDaysInMonth(year, month)

  const currentMonthKey = toLocalMonthKey(now)
  let elapsedDays = totalDaysInMonth
  if (monthKey === currentMonthKey) {
    elapsedDays = Math.min(Math.max(1, now.getDate()), totalDaysInMonth)
  } else if (monthKey > currentMonthKey) {
    elapsedDays = 0
  }

  const monthExpenses = expenses.filter((e) => e.date.startsWith(monthKey))
  const elapsedExpenses = monthExpenses.filter((e) => {
    const day = parseInt(e.date.slice(8, 10), 10)
    return day <= elapsedDays
  })

  let fixedSpentPaise = 0
  let variableSpentPaise = 0

  for (const e of elapsedExpenses) {
    if (fixedCategories.includes(e.category)) {
      fixedSpentPaise += e.amountPaise
    } else {
      variableSpentPaise += e.amountPaise
    }
  }

  if (elapsedDays === 0) {
    return {
      projectedTotalPaise: fixedSpentPaise + variableSpentPaise,
      fixedSpentPaise,
      variableSpentPaise,
      variableDailyPacePaise: 0,
      projectedVariablePaise: variableSpentPaise,
      elapsedDays,
      totalDaysInMonth,
    }
  }

  const variableDailyPacePaise = Math.round(variableSpentPaise / elapsedDays)
  const projectedVariablePaise = Math.round(variableDailyPacePaise * totalDaysInMonth)
  const projectedTotalPaise = fixedSpentPaise + projectedVariablePaise

  return {
    projectedTotalPaise,
    fixedSpentPaise,
    variableSpentPaise,
    variableDailyPacePaise,
    projectedVariablePaise,
    elapsedDays,
    totalDaysInMonth,
  }
}

export interface CumulativeSeries {
  currentDay: number
  totalDaysInMonth: number
  currentCumulativePaise: (number | null)[] // Length = totalDaysInMonth, null after currentDay
  prevCumulativePaise: number[] // Length = prevMonthDays
  maxCumulativePaise: number
}

/**
 * Calculates day-by-day cumulative spending for current and previous month.
 */
export function calculateCumulativeSeries(
  expenses: Expense[],
  now: Date = new Date()
): CumulativeSeries {
  const currentYear = now.getFullYear()
  const currentMonth = now.getMonth() + 1
  const currentDay = now.getDate()
  const totalDaysInMonth = getDaysInMonth(currentYear, currentMonth)

  const currentMonthKey = `${currentYear}-${String(currentMonth).padStart(2, '0')}`
  const prevMonthInfo = getPreviousMonthInfo(currentYear, currentMonth)
  const prevMonthDays = getDaysInMonth(prevMonthInfo.year, prevMonthInfo.month)

  const currentMonthExpenses = expenses.filter((e) => e.date.startsWith(currentMonthKey))
  const prevMonthExpenses = expenses.filter((e) => e.date.startsWith(prevMonthInfo.key))

  let currentRunning = 0
  const currentCumulativePaise: (number | null)[] = []
  for (let d = 1; d <= totalDaysInMonth; d++) {
    if (d <= currentDay) {
      const dayTotal = currentMonthExpenses
        .filter((e) => parseInt(e.date.slice(8, 10), 10) === d)
        .reduce((sum, e) => sum + e.amountPaise, 0)
      currentRunning += dayTotal
      currentCumulativePaise.push(currentRunning)
    } else {
      currentCumulativePaise.push(null)
    }
  }

  let prevRunning = 0
  const prevCumulativePaise: number[] = []
  for (let d = 1; d <= prevMonthDays; d++) {
    const dayTotal = prevMonthExpenses
      .filter((e) => parseInt(e.date.slice(8, 10), 10) === d)
      .reduce((sum, e) => sum + e.amountPaise, 0)
    prevRunning += dayTotal
    prevCumulativePaise.push(prevRunning)
  }

  const validCurrentValues = currentCumulativePaise.filter((v): v is number => v !== null)
  const maxCumulativePaise = Math.max(
    ...validCurrentValues,
    ...prevCumulativePaise,
    100 // Minimum 1 rupee so graph doesn't divide by 0
  )

  return {
    currentDay,
    totalDaysInMonth,
    currentCumulativePaise,
    prevCumulativePaise,
    maxCumulativePaise,
  }
}

export interface DayGroup {
  date: string
  displayDate: string
  totalDayPaise: number
  expenses: Expense[]
}

/**
 * Groups expenses by day, newest first, using pure local dates.
 */
export function groupExpensesByDay(expenses: Expense[], now: Date = new Date()): DayGroup[] {
  // Sort expenses newest first
  const sorted = [...expenses].sort((a, b) => {
    const dateComp = b.date.localeCompare(a.date)
    if (dateComp !== 0) return dateComp
    return b.createdAt.localeCompare(a.createdAt)
  })

  const groups: Record<string, Expense[]> = {}
  for (const e of sorted) {
    if (!groups[e.date]) {
      groups[e.date] = []
    }
    groups[e.date].push(e)
  }

  return Object.keys(groups).map((date) => {
    const displayDate = formatFriendlyDate(date, now)
    const dayExpenses = groups[date]
    const totalDayPaise = dayExpenses.reduce((sum, e) => sum + e.amountPaise, 0)

    return {
      date,
      displayDate,
      totalDayPaise,
      expenses: dayExpenses,
    }
  })
}

/**
 * Pluralizes units accurately and formats up to 8 decimals for crypto.
 */
export function formatUnits(units: number, isCrypto: boolean = false): string {
  const formatted = units.toLocaleString('en-IN', {
    maximumFractionDigits: isCrypto ? 8 : 4,
    minimumFractionDigits: 0,
  })
  if (units === 1) {
    return '1 unit'
  }
  return `${formatted} units`
}
