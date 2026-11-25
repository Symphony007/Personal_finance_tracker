import { describe, it, expect } from 'vitest'
import {
  calculateHoldings,
  calculatePortfolioTotals,
  calculateTypeAllocation,
  netInvestedThisMonth,
  Asset,
  InvestmentTx,
} from './portfolio'

describe('portfolio module', () => {
  const assets: Asset[] = [
    { id: 'a1', name: 'Nifty 50 Index', type: 'mf', manualPricePaise: 25000 }, // ₹250.00
    { id: 'a2', name: 'Emergency Fund', type: 'savings' },
    { id: 'a3', name: 'TCS', type: 'stock', manualPricePaise: 380000 }, // ₹3,800.00
  ]

  const transactions: InvestmentTx[] = [
    {
      id: 't1',
      assetId: 'a1',
      dir: 'spent',
      amountPaise: 500000, // ₹5,000
      units: 20,
      method: 'upi',
      date: '2026-11-01',
      note: 'SIP Nov',
      createdAt: '2026-11-01T10:00:00Z',
    },
    {
      id: 't2',
      assetId: 'a2',
      dir: 'spent',
      amountPaise: 1000000, // ₹10,000
      units: 10000,
      method: 'upi',
      date: '2026-10-15',
      note: 'Savings deposit',
      createdAt: '2026-10-15T10:00:00Z',
    },
    {
      id: 't3',
      assetId: 'a3',
      dir: 'spent',
      amountPaise: 350000, // ₹3,500
      units: 1,
      method: 'upi',
      date: '2026-11-10',
      note: 'Buy 1 share',
      createdAt: '2026-11-10T10:00:00Z',
    },
  ]

  it('calculates holdings with accurate invested, units, value, and gain in integer paise', () => {
    // Current prices: a1 has grown to ₹270 (27000 paise), a3 is ₹3,800 (380000 paise)
    const mockPrices = {
      a1: 27000,
      a3: 380000,
    }

    const holdings = calculateHoldings(assets, transactions, mockPrices)
    expect(holdings).toHaveLength(3)

    // MF (a1): 20 units * 27000 / 100 = 540000 paise (₹5,400)
    // Invested: 500000 paise. Gain = +40000 paise (+8%)
    const mfHolding = holdings.find((h) => h.id === 'a1')!
    expect(mfHolding.investedPaise).toBe(500000)
    expect(mfHolding.units).toBe(20)
    expect(mfHolding.valuePaise).toBe(540000)
    expect(mfHolding.gainPaise).toBe(40000)
    expect(mfHolding.gainPercentage).toBeCloseTo(8.0, 1)

    // Savings (a2): Value equals invested = 1000000 paise
    const savingsHolding = holdings.find((h) => h.id === 'a2')!
    expect(savingsHolding.investedPaise).toBe(1000000)
    expect(savingsHolding.valuePaise).toBe(1000000)
    expect(savingsHolding.gainPaise).toBe(0)

    // Stock (a3): 1 unit * 380000 / 100 = 380000 paise (₹3,800)
    // Invested: 350000 paise. Gain = +30000 paise (+8.57%)
    const stockHolding = holdings.find((h) => h.id === 'a3')!
    expect(stockHolding.investedPaise).toBe(350000)
    expect(stockHolding.valuePaise).toBe(380000)
    expect(stockHolding.gainPaise).toBe(30000)
  })

  it('calculates aggregate portfolio totals correctly', () => {
    const mockPrices = { a1: 27000, a3: 380000 }
    const holdings = calculateHoldings(assets, transactions, mockPrices)
    const totals = calculatePortfolioTotals(holdings)

    // Invested: 500000 + 1000000 + 350000 = 1850000 paise (₹18,500)
    expect(totals.investedPaise).toBe(1850000)
    // Value: 540000 + 1000000 + 380000 = 1920000 paise (₹19,200)
    expect(totals.valuePaise).toBe(1920000)
    // Gain: 70000 paise (+₹700)
    expect(totals.gainPaise).toBe(70000)
    expect(totals.gainPercentage).toBeCloseTo((70000 / 1850000) * 100, 2)
  })

  it('calculates type allocation percentages and lists exactly the asset types present in data', () => {
    const mockPrices = { a1: 27000, a3: 380000 }
    const holdings = calculateHoldings(assets, transactions, mockPrices)
    const allocation = calculateTypeAllocation(holdings)

    // Only 'mf', 'savings', 'stock' are present in the test holdings; crypto and gold have 0 value
    expect(allocation).toHaveLength(3)
    expect(allocation.map((a) => a.type).sort()).toEqual(['mf', 'savings', 'stock'].sort())
    expect(allocation.find((a) => a.type === 'crypto')).toBeUndefined()

    const mfAlloc = allocation.find((a) => a.type === 'mf')!
    expect(mfAlloc.valuePaise).toBe(540000)
    expect(mfAlloc.percentage).toBeCloseTo((540000 / 1920000) * 100, 1)
  })

  it('calculates net invested for a specific month', () => {
    expect(netInvestedThisMonth(transactions, '2026-11')).toBe(850000) // 500000 + 350000
    expect(netInvestedThisMonth(transactions, '2026-10')).toBe(1000000)
    expect(netInvestedThisMonth(transactions, '2026-09')).toBe(0)
  })
})
