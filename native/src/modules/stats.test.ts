import { describe, it, expect } from 'vitest'
import {
  calculateMonthlyTotal,
  calculateCategoryTotals,
  calculateSameElapsedDaysComparison,
  calculateCumulativeSeries,
  groupExpensesByDay,
  projectMonthEndSpend,
  formatUnits,
  Expense,
} from './stats'

const mockExpenses: Expense[] = [
  // Current month: Nov 2026
  {
    id: 'e1',
    amountPaise: 2500000, // ₹25,000 rent (fixed lump)
    note: 'Apartment rent',
    category: 'Housing & Rent',
    date: '2026-11-01',
    method: 'upi',
    createdAt: '2026-11-01T09:00:00Z',
  },
  {
    id: 'e2',
    amountPaise: 50000, // ₹500 variable
    note: 'Groceries',
    category: 'Food & Dining',
    date: '2026-11-02',
    method: 'upi',
    createdAt: '2026-11-02T12:00:00Z',
  },
  {
    id: 'e3',
    amountPaise: 50000, // ₹500 variable
    note: 'Dinner',
    category: 'Food & Dining',
    date: '2026-11-02',
    method: 'upi',
    createdAt: '2026-11-02T20:00:00Z',
  },
  // Previous month: Oct 2026
  {
    id: 'e4',
    amountPaise: 2500000, // ₹25,000 rent
    note: 'October rent',
    category: 'Housing & Rent',
    date: '2026-10-01',
    method: 'upi',
    createdAt: '2026-10-01T09:00:00Z',
  },
  {
    id: 'e5',
    amountPaise: 80000, // ₹800 variable
    note: 'Groceries',
    category: 'Food & Dining',
    date: '2026-10-02',
    method: 'upi',
    createdAt: '2026-10-02T11:00:00Z',
  },
  {
    id: 'e6',
    amountPaise: 150000, // ₹1,500 on Oct 25
    note: 'Shopping',
    category: 'Shopping',
    date: '2026-10-25',
    method: 'upi',
    createdAt: '2026-10-25T11:00:00Z',
  },
]

describe('stats module', () => {
  it('calculates monthly total accurately', () => {
    expect(calculateMonthlyTotal(mockExpenses, '2026-11')).toBe(2600000)
    expect(calculateMonthlyTotal(mockExpenses, '2026-10')).toBe(2730000)
    expect(calculateMonthlyTotal(mockExpenses, '2026-09')).toBe(0)
  })

  it('calculates category totals sorted descending', () => {
    const totals = calculateCategoryTotals(mockExpenses, '2026-11')
    expect(totals[0].category).toBe('Housing & Rent')
    expect(totals[0].totalPaise).toBe(2500000)
    expect(totals[1].category).toBe('Food & Dining')
    expect(totals[1].totalPaise).toBe(100000)
  })

  it('performs same-elapsed-days MoM comparison', () => {
    // Current date: Nov 2, 2026
    const now = new Date(2026, 10, 2, 14, 0, 0)
    const result = calculateSameElapsedDaysComparison(mockExpenses, now)

    // Through day 2:
    // Nov: Rent ₹25,000 + Groceries ₹500 + Dinner ₹500 = ₹26,000 (2600000 paise)
    // Oct through day 2: Rent ₹25,000 + Groceries ₹800 = ₹25,800 (2580000 paise)
    expect(result.currentPeriodTotalPaise).toBe(2600000)
    expect(result.prevPeriodTotalPaise).toBe(2580000)
    expect(result.diffPaise).toBe(20000)
    expect(result.elapsedDays).toBe(2)
    expect(result.isHigher).toBe(true)
    expect(result.percentageDiff).toBeCloseTo(0.775, 2)
  })

  it('projects month-end spend without distorting fixed lumps (like rent)', () => {
    // On Nov 2, total spend is ₹26,000. Rent is ₹25,000. Variable is ₹1,000 across 2 days.
    // Daily variable pace = ₹500/day.
    // In Nov (30 days), projected variable = 30 * ₹500 = ₹15,000.
    // Projected total = Fixed (₹25,000) + Projected Variable (₹15,000) = ₹40,000.
    const now = new Date(2026, 10, 2, 12, 0, 0)
    const projection = projectMonthEndSpend(mockExpenses, '2026-11', now)

    expect(projection.fixedSpentPaise).toBe(2500000)
    expect(projection.variableSpentPaise).toBe(100000)
    expect(projection.variableDailyPacePaise).toBe(50000) // ₹500
    expect(projection.projectedVariablePaise).toBe(1500000) // ₹15,000
    expect(projection.projectedTotalPaise).toBe(4000000) // ₹40,000 (NOT ₹390,000!)
  })

  it('groups expenses by day with friendly labels and local date ordering', () => {
    const now = new Date(2026, 10, 2, 22, 0, 0) // Nov 2 is Today
    const groups = groupExpensesByDay(mockExpenses.filter((e) => e.date.startsWith('2026-11')), now)

    expect(groups.length).toBe(2)
    expect(groups[0].date).toBe('2026-11-02')
    expect(groups[0].displayDate).toBe('Today')
    expect(groups[0].expenses.length).toBe(2)
    expect(groups[0].totalDayPaise).toBe(100000)

    expect(groups[1].date).toBe('2026-11-01')
    expect(groups[1].displayDate).toBe('Yesterday')
    expect(groups[1].totalDayPaise).toBe(2500000)
  })

  it('formats asset units with pluralization and crypto decimals', () => {
    expect(formatUnits(1)).toBe('1 unit')
    expect(formatUnits(12.5)).toBe('12.5 units')
    expect(formatUnits(0.00045678, true)).toBe('0.00045678 units')
    expect(formatUnits(1, true)).toBe('1 unit')
  })
})
