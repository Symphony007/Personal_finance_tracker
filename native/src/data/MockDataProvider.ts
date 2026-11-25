/**
 * In-memory MockDataProvider.
 * Fully implements the DataProvider interface.
 * NO network requests, NO disk persistence (no AsyncStorage, no SQLite, no files).
 * State resets on app restart.
 */

import {
  DataProvider,
  UserProfile,
  Expense,
  Asset,
  InvestmentTx,
  Holding,
  PortfolioTotals,
  TypeAllocation,
  InsightsData,
} from './types'
import { getInitialSeedData } from '../mock/seed'
import { calculateHoldings, calculatePortfolioTotals, calculateTypeAllocation } from '../modules/portfolio'
import { calculateInsights } from '../modules/insights'
import { learnCategory } from '../modules/categorize'

export class MockDataProvider implements DataProvider {
  private profile: UserProfile
  private expenses: Expense[]
  private assets: Asset[]
  private investmentTxs: InvestmentTx[]
  private learnedCategories: Record<string, string>
  private mockPricesPaise: Record<string, number>
  private listeners: Set<() => void> = new Set()

  constructor() {
    const seed = getInitialSeedData()
    this.profile = { ...seed.initialProfile }
    this.expenses = [...seed.initialExpenses]
    this.assets = [...seed.initialAssets]
    this.investmentTxs = [...seed.initialInvestmentTxs]
    this.learnedCategories = { ...seed.initialLearned }
    this.mockPricesPaise = { ...seed.mockPricesPaise }
  }

  private notify() {
    for (const listener of this.listeners) {
      try {
        listener()
      } catch (err) {
        console.error('Error in DataProvider listener:', err)
      }
    }
  }

  public subscribe(listener: () => void): () => void {
    this.listeners.add(listener)
    return () => {
      this.listeners.delete(listener)
    }
  }

  // Profile
  public async getProfile(): Promise<UserProfile> {
    if (this.profile.simulateLoading) {
      await new Promise((r) => setTimeout(r, 2000))
    }
    return { ...this.profile }
  }

  public async updateProfile(patch: Partial<UserProfile>): Promise<UserProfile> {
    this.profile = { ...this.profile, ...patch }
    this.notify()
    return { ...this.profile }
  }

  // Expenses
  public async getExpenses(): Promise<Expense[]> {
    if (this.profile.simulateLoading) {
      await new Promise((r) => setTimeout(r, 2000))
    }
    return [...this.expenses]
  }

  public async addExpense(expense: Omit<Expense, 'id' | 'createdAt'>): Promise<Expense> {
    const newExpense: Expense = {
      ...expense,
      id: `exp-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
      createdAt: new Date().toISOString(),
    }
    this.expenses = [newExpense, ...this.expenses]
    this.notify()
    return newExpense
  }

  public async updateExpense(
    id: string,
    patch: Partial<Omit<Expense, 'id' | 'createdAt'>>
  ): Promise<Expense> {
    const index = this.expenses.findIndex((e) => e.id === id)
    if (index === -1) {
      throw new Error(`Expense not found: ${id}`)
    }
    const updated = { ...this.expenses[index], ...patch }
    this.expenses[index] = updated
    this.notify()
    return updated
  }

  public async deleteExpense(id: string): Promise<boolean> {
    const initialLen = this.expenses.length
    this.expenses = this.expenses.filter((e) => e.id !== id)
    const deleted = this.expenses.length < initialLen
    if (deleted) {
      this.notify()
    }
    return deleted
  }

  public async restoreExpense(expense: Expense): Promise<void> {
    if (!this.expenses.some((e) => e.id === expense.id)) {
      this.expenses = [expense, ...this.expenses]
      this.notify()
    }
  }

  // Assets
  public async getAssets(): Promise<Asset[]> {
    return [...this.assets]
  }

  public async addAsset(asset: Omit<Asset, 'id'>): Promise<Asset> {
    const newAsset: Asset = {
      ...asset,
      id: `asset-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
    }
    this.assets = [...this.assets, newAsset]
    // Default mock price
    if (!this.mockPricesPaise[newAsset.id]) {
      this.mockPricesPaise[newAsset.id] = newAsset.manualPricePaise ?? 10000
    }
    this.notify()
    return newAsset
  }

  public async removeAsset(id: string): Promise<boolean> {
    const initialLen = this.assets.length
    this.assets = this.assets.filter((a) => a.id !== id)
    // Also remove associated transactions
    this.investmentTxs = this.investmentTxs.filter((t) => t.assetId !== id)
    const removed = this.assets.length < initialLen
    if (removed) {
      this.notify()
    }
    return removed
  }

  // Investments
  public async getInvestmentTxs(): Promise<InvestmentTx[]> {
    return [...this.investmentTxs]
  }

  public async addInvestmentTx(
    tx: Omit<InvestmentTx, 'id' | 'createdAt'>
  ): Promise<InvestmentTx> {
    const newTx: InvestmentTx = {
      ...tx,
      id: `inv-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
      createdAt: new Date().toISOString(),
    }
    this.investmentTxs = [newTx, ...this.investmentTxs]
    this.notify()
    return newTx
  }

  public async deleteInvestmentTx(id: string): Promise<boolean> {
    const initialLen = this.investmentTxs.length
    this.investmentTxs = this.investmentTxs.filter((t) => t.id !== id)
    const deleted = this.investmentTxs.length < initialLen
    if (deleted) {
      this.notify()
    }
    return deleted
  }

  public async restoreInvestmentTx(tx: InvestmentTx): Promise<void> {
    if (!this.investmentTxs.some((t) => t.id === tx.id)) {
      this.investmentTxs = [tx, ...this.investmentTxs]
      this.notify()
    }
  }

  // Categorization
  public async getLearnedCategories(): Promise<Record<string, string>> {
    return { ...this.learnedCategories }
  }

  public async learnCategory(note: string, category: string): Promise<void> {
    this.learnedCategories = learnCategory(note, category, this.learnedCategories)
    this.notify()
  }

  // Mock static prices (in paise)
  public async getMockPrices(): Promise<Record<string, number>> {
    return { ...this.mockPricesPaise }
  }

  // Derived / Calculated
  public async getHoldings(): Promise<Holding[]> {
    return calculateHoldings(this.assets, this.investmentTxs, this.mockPricesPaise)
  }

  public async getPortfolioTotals(): Promise<PortfolioTotals> {
    const holdings = await this.getHoldings()
    return calculatePortfolioTotals(holdings)
  }

  public async getTypeAllocation(): Promise<TypeAllocation[]> {
    const holdings = await this.getHoldings()
    return calculateTypeAllocation(holdings)
  }

  public async getInsights(now: Date = new Date()): Promise<InsightsData> {
    const holdings = await this.getHoldings()
    return calculateInsights(this.expenses, this.investmentTxs, holdings, now)
  }

  // Demo Controls
  public async resetDemoData(): Promise<void> {
    const seed = getInitialSeedData()
    this.profile = { ...seed.initialProfile }
    this.expenses = [...seed.initialExpenses]
    this.assets = [...seed.initialAssets]
    this.investmentTxs = [...seed.initialInvestmentTxs]
    this.learnedCategories = { ...seed.initialLearned }
    this.mockPricesPaise = { ...seed.mockPricesPaise }
    this.notify()
  }

  public async clearDemoData(): Promise<void> {
    this.expenses = []
    this.assets = []
    this.investmentTxs = []
    this.learnedCategories = {}
    this.notify()
  }

  public async loadStressTestExpenses(count: number = 2000): Promise<number> {
    const categories = [
      'Food & Dining',
      'Groceries',
      'Transport',
      'Shopping',
      'Entertainment',
      'Bills & Utilities',
      'Health',
      'Travel',
    ]
    const merchants = [
      'Swiggy',
      'Zomato',
      'Blinkit',
      'Uber',
      'Amazon',
      'Metro Card',
      'Starbucks',
      'Apollo Pharmacy',
      'Blue Tokai',
      'Zepto',
    ]
    const stressExpenses: Expense[] = []
    const now = new Date()

    for (let i = 0; i < count; i++) {
      const monthOffset = i % 3
      const day = (i % 28) + 1
      const category = categories[i % categories.length]
      const merchant = merchants[i % merchants.length]
      const amountPaise = ((i * 37) % 3500 + 40) * 100 // ₹40 to ₹3540

      const d = new Date(now.getFullYear(), now.getMonth() - monthOffset, day, 12, 0, 0)
      const dateStr = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`

      stressExpenses.push({
        id: `stress-${i + 1}-${Date.now()}`,
        amountPaise,
        note: `${merchant} #${(i % 50) + 1}`,
        category,
        date: dateStr,
        method: i % 4 === 0 ? 'cash' : 'upi',
        createdAt: `${dateStr}T12:00:00.000Z`,
      })
    }

    this.expenses = [...stressExpenses, ...this.expenses]
    this.notify()
    return this.expenses.length
  }

  // Export & Import for mock provider
  public exportData(): any {
    const nowIso = new Date().toISOString()
    this.updateProfile({ lastExportAt: nowIso })
    return {
      version: 1,
      exportedAt: nowIso,
      appVersion: '1.0.0',
      expenses: [...this.expenses],
      settings: {
        name: this.profile.name,
        monthlyBudgetPaise: this.profile.monthlyBudgetPaise,
        lastExportAt: nowIso,
      },
    }
  }

  public importData(
    jsonString: string,
    mode: 'merge' | 'replace' = 'replace'
  ): { importedCount: number; mode: 'merge' | 'replace' } {
    let parsed: any
    try {
      parsed = typeof jsonString === 'string' ? JSON.parse(jsonString) : jsonString
    } catch {
      throw new Error('Invalid JSON formatting: unable to parse backup file')
    }

    if (!parsed || typeof parsed !== 'object') {
      throw new Error('Import data must be a valid JSON object')
    }
    if (parsed.version !== 1) {
      throw new Error(`Unsupported export version: ${parsed.version}. Only version 1 is supported.`)
    }

    const rawExpenses = parsed.expenses || (parsed.data && parsed.data.expenses)
    if (!Array.isArray(rawExpenses)) {
      throw new Error('Import payload missing expenses array')
    }

    const validated: Expense[] = []
    for (let i = 0; i < rawExpenses.length; i++) {
      const item = rawExpenses[i]
      if (!item || typeof item !== 'object') throw new Error(`Expense record at index ${i} is not an object`)
      if (!item.id || typeof item.id !== 'string') throw new Error('Expense missing valid id')
      if (typeof item.amountPaise !== 'number' || item.amountPaise <= 0 || !Number.isFinite(item.amountPaise)) {
        throw new Error('Expense amountPaise must be a positive integer')
      }
      if (!item.category || typeof item.category !== 'string') throw new Error('Expense missing valid category')
      if (!item.date || !/^\d{4}-\d{2}-\d{2}$/.test(item.date)) throw new Error('Expense date must be YYYY-MM-DD')
      if (item.method !== 'upi' && item.method !== 'cash') throw new Error('Expense method must be upi or cash')

      validated.push({
        id: item.id,
        amountPaise: Math.round(item.amountPaise),
        category: item.category,
        note: typeof item.note === 'string' ? item.note : '',
        date: item.date,
        method: item.method,
        createdAt: typeof item.createdAt === 'string' ? item.createdAt : new Date().toISOString(),
      })
    }

    let importedCount = 0
    if (mode === 'replace') {
      this.expenses = [...validated].sort((a, b) => b.date.localeCompare(a.date))
      importedCount = validated.length
    } else {
      const existing = new Set(this.expenses.map((e) => e.id))
      const toAdd = validated.filter((e) => !existing.has(e.id))
      this.expenses = [...this.expenses, ...toAdd].sort((a, b) => b.date.localeCompare(a.date))
      importedCount = toAdd.length
    }

    this.notify()
    return { importedCount, mode }
  }
}

// Singleton in-memory provider
export const defaultMockDataProvider = new MockDataProvider()
