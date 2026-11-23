import { describe, it, expect } from 'vitest'
import { calculateInsights } from './insights'
import { Expense } from './stats'
import { Holding, InvestmentTx } from './portfolio'

describe('insights module', () => {
  const expenses: Expense[] = [
    {
      id: 'e1',
      amountPaise: 400000, // ₹4,000
      note: 'Groceries',
      category: 'Groceries',
      date: '2026-11-05',
      method: 'upi',
      createdAt: '2026-11-05T10:00:00Z',
    },
    {
      id: 'e2',
      amountPaise: 200000, // ₹2,000
      note: 'Dinner',
      category: 'Food & Dining',
      date: '2026-11-10',
      method: 'cash',
      createdAt: '2026-11-10T12:00:00Z',
    },
    // Previous month
    {
      id: 'p1',
      amountPaise: 300000, // ₹3,000
      note: 'Groceries Oct',
      category: 'Groceries',
      date: '2026-10-05',
      method: 'upi',
      createdAt: '2026-10-05T10:00:00Z',
    },
  ]

  const investments: InvestmentTx[] = [
    {
      id: 't1',
      assetId: 'a1',
      dir: 'spent',
      amountPaise: 300000, // ₹3,000
      units: 10,
      method: 'upi',
      date: '2026-11-02',
      note: 'MF SIP',
      createdAt: '2026-11-02T10:00:00Z',
    },
  ]

  const holdings: Holding[] = [
    {
      id: 'a1',
      name: 'Nifty 50 Index',
      type: 'mf',
      investedPaise: 300000,
      units: 10,
      pricePaise: 34500, // +15%
      valuePaise: 345000,
      gainPaise: 45000,
      gainPercentage: 15.0,
      transactions: investments,
    },
  ]

  it('calculates insights metrics without AI claims', () => {
    const mockNow = new Date(2026, 10, 15) // Nov 15
    const insights = calculateInsights(expenses, investments, holdings, mockNow)

    expect(insights.totalSpentPaise).toBe(600000) // ₹6,000
    expect(insights.totalInvestedPaise).toBe(300000) // ₹3,000
    expect(insights.upiSharePercentage).toBe(67) // 4000/6000 = 66.6% -> 67%
    expect(insights.investRatio).toBe(0.5) // 3000 / 6000
    expect(insights.bestPerformer?.name).toBe('Nifty 50 Index')

    // Verify notes don't have "AI"
    for (const note of insights.notes) {
      expect(note.title.toLowerCase()).not.toContain('ai')
      expect(note.body.toLowerCase()).not.toContain('ai')
    }

    expect(insights.notes.length).toBeGreaterThan(0)
  })

  it('calculates category comparisons for this vs last month', () => {
    const mockNow = new Date(2026, 10, 15)
    const insights = calculateInsights(expenses, investments, holdings, mockNow)

    const groceries = insights.categoryComparisons.find((c) => c.category === 'Groceries')
    expect(groceries).toBeDefined()
    expect(groceries?.currentMonthPaise).toBe(400000)
    expect(groceries?.prevMonthPaise).toBe(300000)
  })
})
