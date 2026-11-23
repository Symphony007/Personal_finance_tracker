import { describe, it, expect } from 'vitest'
import {
  calculateMonthlyTotal,
  calculateCategoryTotals,
  calculateSameElapsedDaysComparison,
  calculateCumulativeSeries,
  groupExpensesByDay,
  Expense,
} from './stats'

describe('stats module', () => {
  const sampleExpenses: Expense[] = [
    {
      id: 'e1',
      amountPaise: 100000, // ₹1,000
      note: 'Groceries',
      category: 'Groceries',
      date: '2026-11-05',
      method: 'upi',
      createdAt: '2026-11-05T10:00:00Z',
    },
    {
      id: 'e2',
      amountPaise: 50000, // ₹500
      note: 'Dinner',
      category: 'Food & Dining',
      date: '2026-11-10',
      method: 'upi',
      createdAt: '2026-11-10T12:00:00Z',
    },
    {
      id: 'e3',
      amountPaise: 200000, // ₹2,000
      note: 'Rent partial',
      category: 'Rent & Housing',
      date: '2026-11-20',
      method: 'upi',
      createdAt: '2026-11-20T10:00:00Z',
    },
    {
      id: 'p1',
      amountPaise: 80000, // ₹800
      note: 'Groceries Oct',
      category: 'Groceries',
      date: '2026-10-04',
      method: 'upi',
      createdAt: '2026-10-04T10:00:00Z',
    },
    {
      id: 'p2',
      amountPaise: 40000, // ₹400
      note: 'Dinner Oct',
      category: 'Food & Dining',
      date: '2026-10-12',
      method: 'cash',
      createdAt: '2026-10-12T12:00:00Z',
    },
    {
      id: 'p3',
      amountPaise: 500000, // ₹5,000
      note: 'Shopping Oct late',
      category: 'Shopping',
      date: '2026-10-25',
      method: 'upi',
      createdAt: '2026-10-25T10:00:00Z',
    },
  ]

  it('calculates total monthly spending in integer paise', () => {
    const totalNov = calculateMonthlyTotal(sampleExpenses, '2026-11')
    expect(totalNov).toBe(350000)

    const totalOct = calculateMonthlyTotal(sampleExpenses, '2026-10')
    expect(totalOct).toBe(620000)

    const totalEmpty = calculateMonthlyTotal(sampleExpenses, '2026-09')
    expect(totalEmpty).toBe(0)
  })

  it('calculates category totals and percentages sorted descending', () => {
    const breakdown = calculateCategoryTotals(sampleExpenses, '2026-11')
    expect(breakdown).toHaveLength(3)
    expect(breakdown[0].category).toBe('Rent & Housing')
    expect(breakdown[0].totalPaise).toBe(200000)
    expect(breakdown[0].percentage).toBeCloseTo(57.14, 1)
  })

  it('calculates the same-elapsed-days comparison accurately', () => {
    const mockNow = new Date(2026, 10, 15, 12, 0, 0) // Nov 15
    const result = calculateSameElapsedDaysComparison(sampleExpenses, mockNow)

    expect(result.currentPeriodTotalPaise).toBe(150000)
    expect(result.prevPeriodTotalPaise).toBe(120000)
    expect(result.diffPaise).toBe(30000)
    expect(result.isHigher).toBe(true)
    expect(result.percentageDiff).toBeCloseTo(25.0, 1)
    expect(result.elapsedDays).toBe(15)
  })

  it('calculates cumulative series for trend chart', () => {
    const mockNow = new Date(2026, 10, 10, 12, 0, 0)
    const series = calculateCumulativeSeries(sampleExpenses, mockNow)

    expect(series.currentDay).toBe(10)
    expect(series.totalDaysInMonth).toBe(30)
    expect(series.currentCumulativePaise[0]).toBe(0)
    expect(series.currentCumulativePaise[4]).toBe(100000)
    expect(series.currentCumulativePaise[9]).toBe(150000)
    expect(series.currentCumulativePaise[10]).toBeNull()
  })

  it('groups transactions by day descending', () => {
    const mockNow = new Date('2026-11-20T12:00:00Z')
    const novExpenses = sampleExpenses.filter((e) => e.date.startsWith('2026-11'))
    const groups = groupExpensesByDay(novExpenses, mockNow)

    expect(groups).toHaveLength(3)
    expect(groups[0].date).toBe('2026-11-20')
    expect(groups[0].displayDate).toBe('Today')
    expect(groups[0].totalDayPaise).toBe(200000)
  })
})
