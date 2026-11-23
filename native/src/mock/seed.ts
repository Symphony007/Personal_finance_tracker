/**
 * Deterministic mock data generator relative to current date.
 * Populates current and previous months with realistic personal finance data.
 * No network calls, no disk persistence.
 */

import { Expense } from '../modules/stats'
import { Asset, InvestmentTx } from '../modules/portfolio'
import { UserProfile } from '../data/types'

function pad(n: number): string {
  return String(n).padStart(2, '0')
}

export function createRelativeDate(monthsAgo: number, day: number): string {
  const d = new Date()
  d.setDate(1) // Avoid month overflow issues
  d.setMonth(d.getMonth() - monthsAgo)
  const year = d.getFullYear()
  const month = d.getMonth() + 1
  const daysInMonth = new Date(year, month, 0).getDate()
  const safeDay = Math.min(Math.max(1, day), daysInMonth)
  return `${year}-${pad(month)}-${pad(safeDay)}`
}

export function getInitialSeedData() {
  const now = new Date()
  const currentDay = now.getDate()

  // Profile
  const initialProfile: UserProfile = {
    name: 'Rohan Sharma',
    monthlyBudgetPaise: 4500000, // ₹45,000.00
    currency: 'INR',
    reduceEffects: false,
    memberSince: createRelativeDate(4, 1), // Joined 4 months ago
  }

  // Assets
  const initialAssets: Asset[] = [
    {
      id: 'asset-mf-1',
      name: 'Parag Parikh Flexi Cap Fund',
      type: 'mf',
      ref: '122639',
      manualPricePaise: 7850, // ₹78.50
    },
    {
      id: 'asset-mf-2',
      name: 'UTI Nifty 50 Index Fund',
      type: 'mf',
      ref: '120716',
      manualPricePaise: 18420, // ₹184.20
    },
    {
      id: 'asset-stock-1',
      name: 'Tata Consultancy Services',
      type: 'stock',
      manualPricePaise: 386500, // ₹3,865.00
    },
    {
      id: 'asset-crypto-1',
      name: 'Bitcoin (BTC)',
      type: 'crypto',
      ref: 'bitcoin',
      manualPricePaise: 742000000, // ₹74,20,000.00
    },
    {
      id: 'asset-savings-1',
      name: 'HDFC Bank Savings',
      type: 'savings',
      manualPricePaise: 100, // ₹1.00
    },
  ]

  // Mock static prices (in paise per unit)
  const mockPricesPaise: Record<string, number> = {
    'asset-mf-1': 8420, // ₹84.20 (+7.2%)
    'asset-mf-2': 19580, // ₹195.80 (+6.3%)
    'asset-stock-1': 412000, // ₹4,120.00 (+6.6%)
    'asset-crypto-1': 789000000, // ₹78,90,000.00 (+6.3%)
    'asset-savings-1': 100, // ₹1.00
  }

  // Investment Transactions
  const initialInvestmentTxs: InvestmentTx[] = [
    // Current month investments
    {
      id: 'inv-c-1',
      assetId: 'asset-mf-1',
      dir: 'spent',
      amountPaise: 1000000, // ₹10,000
      units: 120.5,
      method: 'upi',
      date: createRelativeDate(0, Math.min(3, currentDay)),
      note: 'Monthly SIP',
      createdAt: `${createRelativeDate(0, Math.min(3, currentDay))}T09:00:00Z`,
    },
    {
      id: 'inv-c-2',
      assetId: 'asset-mf-2',
      dir: 'spent',
      amountPaise: 1000000, // ₹10,000
      units: 51.5,
      method: 'upi',
      date: createRelativeDate(0, Math.min(5, currentDay)),
      note: 'Index Fund SIP',
      createdAt: `${createRelativeDate(0, Math.min(5, currentDay))}T10:00:00Z`,
    },
    // Previous month investments
    {
      id: 'inv-p-1',
      assetId: 'asset-mf-1',
      dir: 'spent',
      amountPaise: 1000000, // ₹10,000
      units: 127.4,
      method: 'upi',
      date: createRelativeDate(1, 3),
      note: 'Monthly SIP',
      createdAt: `${createRelativeDate(1, 3)}T09:00:00Z`,
    },
    {
      id: 'inv-p-2',
      assetId: 'asset-mf-2',
      dir: 'spent',
      amountPaise: 1000000, // ₹10,000
      units: 54.3,
      method: 'upi',
      date: createRelativeDate(1, 5),
      note: 'Index Fund SIP',
      createdAt: `${createRelativeDate(1, 5)}T10:00:00Z`,
    },
    {
      id: 'inv-p-3',
      assetId: 'asset-stock-1',
      dir: 'spent',
      amountPaise: 386500, // ₹3,865
      units: 1,
      method: 'upi',
      date: createRelativeDate(1, 14),
      note: 'Buy 1 share TCS',
      createdAt: `${createRelativeDate(1, 14)}T11:30:00Z`,
    },
    {
      id: 'inv-p-4',
      assetId: 'asset-crypto-1',
      dir: 'spent',
      amountPaise: 500000, // ₹5,000
      units: 0.00067,
      method: 'upi',
      date: createRelativeDate(1, 18),
      note: 'DCA Bitcoin',
      createdAt: `${createRelativeDate(1, 18)}T14:15:00Z`,
    },
    {
      id: 'inv-p-5',
      assetId: 'asset-savings-1',
      dir: 'spent',
      amountPaise: 15000000, // ₹1,50,000
      units: 150000,
      method: 'upi',
      date: createRelativeDate(2, 1),
      note: 'Emergency Fund Base',
      createdAt: `${createRelativeDate(2, 1)}T10:00:00Z`,
    },
  ]

  // Expenses: Varied amounts, methods (UPI & Cash), rent, groceries, small <100 payments
  const rawExpenseTemplates = [
    // Current month expenses (spread across days up to currentDay)
    { d: 1, cat: 'Rent & Housing', title: 'Monthly house rent', amt: 1800000, m: 'upi' as const },
    { d: 2, cat: 'Bills & Utilities', title: 'Airtel Fiber wifi', amt: 99900, m: 'upi' as const },
    { d: 2, cat: 'Food & Dining', title: 'Morning filter coffee', amt: 3000, m: 'upi' as const },
    { d: 3, cat: 'Groceries', title: 'Daily milk & bread', amt: 6500, m: 'upi' as const },
    { d: 3, cat: 'Transport', title: 'Metro card topup', amt: 8000, m: 'upi' as const },
    { d: 4, cat: 'Food & Dining', title: 'Chai tapri with colleagues', amt: 2000, m: 'cash' as const },
    { d: 5, cat: 'Groceries', title: 'Blinkit weekly groceries', amt: 84000, m: 'upi' as const },
    { d: 6, cat: 'Transport', title: 'Auto to office', amt: 6500, m: 'upi' as const },
    { d: 7, cat: 'Food & Dining', title: 'Swiggy biryani lunch', amt: 46000, m: 'upi' as const },
    { d: 8, cat: 'Food & Dining', title: 'Tender coconut', amt: 5000, m: 'cash' as const },
    { d: 9, cat: 'Personal Care', title: 'Haircut and salon', amt: 35000, m: 'upi' as const },
    { d: 10, cat: 'Subscriptions', title: 'Netflix 4K subscription', amt: 64900, m: 'upi' as const },
    { d: 11, cat: 'Food & Dining', title: 'Evening snack samosa', amt: 4000, m: 'cash' as const },
    { d: 12, cat: 'Shopping', title: 'Amazon running shoes', amt: 249900, m: 'upi' as const },
    { d: 13, cat: 'Transport', title: 'Parking fee', amt: 3000, m: 'cash' as const },
    { d: 14, cat: 'Entertainment', title: 'PVR movie ticket and popcorn', amt: 58000, m: 'upi' as const },
    { d: 15, cat: 'Bills & Utilities', title: 'Electricity bill', amt: 215000, m: 'upi' as const },
    { d: 16, cat: 'Health', title: 'Apollo pharmacy vitamins', amt: 48000, m: 'upi' as const },
    { d: 17, cat: 'Food & Dining', title: 'Office cafeteria meal', amt: 9000, m: 'upi' as const },
    { d: 18, cat: 'Transport', title: 'Toll plaza fastag', amt: 4500, m: 'upi' as const },
    { d: 19, cat: 'Subscriptions', title: 'Spotify Premium family', amt: 17900, m: 'upi' as const },
    { d: 20, cat: 'Groceries', title: 'Nature Basket veggies & fruits', amt: 125000, m: 'upi' as const },
    { d: 21, cat: 'Food & Dining', title: 'Starbucks coffee treat', amt: 38000, m: 'upi' as const },
    { d: 22, cat: 'Other', title: 'Printout documents xerox', amt: 1500, m: 'cash' as const },
    { d: 23, cat: 'Food & Dining', title: 'Zomato weekend dinner', amt: 72000, m: 'upi' as const },
    { d: 24, cat: 'Health', title: 'Cult.fit fitness membership', amt: 165000, m: 'upi' as const },
    { d: 25, cat: 'Shopping', title: 'Uniqlo basic t-shirts', amt: 199000, m: 'upi' as const },
  ]

  const initialExpenses: Expense[] = []

  // Add current month expenses (clamped to current day)
  rawExpenseTemplates.forEach((t, idx) => {
    // Only include if day is <= currentDay (or at least provide 5 entries if 1st of month)
    const day = Math.min(t.d, Math.max(currentDay, 5))
    if (t.d <= Math.max(currentDay, 5)) {
      const date = createRelativeDate(0, day)
      initialExpenses.push({
        id: `exp-c-${idx + 1}`,
        amountPaise: t.amt,
        note: t.title,
        category: t.cat,
        date,
        method: t.m,
        createdAt: `${date}T12:00:00Z`,
      })
    }
  })

  // Previous month expenses (full month coverage)
  const prevMonthTemplates = [
    { d: 1, cat: 'Rent & Housing', title: 'Monthly house rent', amt: 1800000, m: 'upi' as const },
    { d: 2, cat: 'Bills & Utilities', title: 'Airtel Fiber wifi', amt: 99900, m: 'upi' as const },
    { d: 4, cat: 'Food & Dining', title: 'Chai & bun maska', amt: 4500, m: 'cash' as const },
    { d: 5, cat: 'Groceries', title: 'Supermarket monthly grocery', amt: 360000, m: 'upi' as const },
    { d: 7, cat: 'Transport', title: 'Ola cab from airport', amt: 78000, m: 'upi' as const },
    { d: 9, cat: 'Food & Dining', title: 'Dinner with friends', amt: 125000, m: 'upi' as const },
    { d: 10, cat: 'Subscriptions', title: 'Netflix subscription', amt: 64900, m: 'upi' as const },
    { d: 12, cat: 'Food & Dining', title: 'Filter coffee', amt: 3000, m: 'cash' as const },
    { d: 14, cat: 'Bills & Utilities', title: 'Electricity bill', amt: 242000, m: 'upi' as const },
    { d: 16, cat: 'Shopping', title: 'Myntra festival shopping', amt: 320000, m: 'upi' as const },
    { d: 18, cat: 'Health', title: 'Dental cleaning checkup', amt: 120000, m: 'upi' as const },
    { d: 20, cat: 'Transport', title: 'Petrol for bike', amt: 65000, m: 'upi' as const },
    { d: 22, cat: 'Food & Dining', title: 'McDonalds burger meal', amt: 32000, m: 'upi' as const },
    { d: 25, cat: 'Groceries', title: 'Blinkit quick delivery', amt: 45000, m: 'upi' as const },
    { d: 27, cat: 'Entertainment', title: 'Bowling with team', amt: 85000, m: 'upi' as const },
  ]

  prevMonthTemplates.forEach((t, idx) => {
    const date = createRelativeDate(1, t.d)
    initialExpenses.push({
      id: `exp-p-${idx + 1}`,
      amountPaise: t.amt,
      note: t.title,
      category: t.cat,
      date,
      method: t.m,
      createdAt: `${date}T12:00:00Z`,
    })
  })

  // 2 Months ago expenses
  const twoMonthsAgoTemplates = [
    { d: 1, cat: 'Rent & Housing', title: 'Monthly house rent', amt: 1800000, m: 'upi' as const },
    { d: 3, cat: 'Bills & Utilities', title: 'Airtel Fiber wifi', amt: 99900, m: 'upi' as const },
    { d: 5, cat: 'Groceries', title: 'Monthly provisions & pantry', amt: 410000, m: 'upi' as const },
    { d: 8, cat: 'Food & Dining', title: 'South Indian thali', amt: 26000, m: 'upi' as const },
    { d: 12, cat: 'Transport', title: 'Monthly metro card reload', amt: 100000, m: 'upi' as const },
    { d: 15, cat: 'Shopping', title: 'Desk lamp & ergonomics', amt: 185000, m: 'upi' as const },
    { d: 18, cat: 'Food & Dining', title: 'Weekend dinner with family', amt: 145000, m: 'upi' as const },
    { d: 22, cat: 'Bills & Utilities', title: 'Electricity bill', amt: 210000, m: 'upi' as const },
    { d: 26, cat: 'Subscriptions', title: 'Spotify Premium', amt: 17900, m: 'upi' as const },
  ]
  twoMonthsAgoTemplates.forEach((t, idx) => {
    const date = createRelativeDate(2, t.d)
    initialExpenses.push({
      id: `exp-2m-${idx + 1}`,
      amountPaise: t.amt,
      note: t.title,
      category: t.cat,
      date,
      method: t.m,
      createdAt: `${date}T12:00:00Z`,
    })
  })

  // 3 Months ago expenses
  const threeMonthsAgoTemplates = [
    { d: 1, cat: 'Rent & Housing', title: 'Monthly house rent', amt: 1800000, m: 'upi' as const },
    { d: 4, cat: 'Bills & Utilities', title: 'Airtel Fiber wifi', amt: 99900, m: 'upi' as const },
    { d: 6, cat: 'Groceries', title: 'Organic market groceries', amt: 380000, m: 'upi' as const },
    { d: 10, cat: 'Travel', title: 'Train ticket booking', amt: 145000, m: 'upi' as const },
    { d: 15, cat: 'Health', title: 'Annual health checkup', amt: 250000, m: 'upi' as const },
    { d: 20, cat: 'Food & Dining', title: 'Anniversary celebration dinner', amt: 210000, m: 'upi' as const },
    { d: 25, cat: 'Bills & Utilities', title: 'Electricity bill', amt: 198000, m: 'upi' as const },
  ]
  threeMonthsAgoTemplates.forEach((t, idx) => {
    const date = createRelativeDate(3, t.d)
    initialExpenses.push({
      id: `exp-3m-${idx + 1}`,
      amountPaise: t.amt,
      note: t.title,
      category: t.cat,
      date,
      method: t.m,
      createdAt: `${date}T12:00:00Z`,
    })
  })

  // Learned category overrides
  const initialLearned: Record<string, string> = {
    'airtel fiber wifi': 'Bills & Utilities',
    'chai tapri with colleagues': 'Food & Dining',
    'apollo pharmacy vitamins': 'Health',
  }

  return {
    initialProfile,
    initialAssets,
    initialInvestmentTxs,
    initialExpenses,
    initialLearned,
    mockPricesPaise,
  }
}
