/**
 * Data contracts and repository interfaces for the application.
 * All monetary amounts are integer paise.
 */

import { Expense } from '../modules/stats'
import { Asset, InvestmentTx, Holding, PortfolioTotals, TypeAllocation } from '../modules/portfolio'
import { InsightsData } from '../modules/insights'

export type { Expense } from '../modules/stats'
export type { Asset, InvestmentTx, Holding, PortfolioTotals, TypeAllocation, AssetType, Method } from '../modules/portfolio'
export type { InsightsData, InsightNote, CategoryComparisonRow } from '../modules/insights'

export interface UserProfile {
  name: string
  monthlyBudgetPaise: number // integer paise
  currency: string // 'INR'
  reduceEffects: boolean
  simulateLoading?: boolean
  simulateError?: boolean
  memberSince?: string // 'YYYY-MM-DD' registration date
  lastExportAt?: string // ISO timestamp of last export
  showDemoOnLivePage?: boolean // Dev toggle: live page displays demo data with banner
}

export interface DataProvider {
  // Profile
  getProfile(): Promise<UserProfile>
  updateProfile(patch: Partial<UserProfile>): Promise<UserProfile>

  // Expenses
  getExpenses(): Promise<Expense[]>
  addExpense(expense: Omit<Expense, 'id' | 'createdAt'>): Promise<Expense>
  updateExpense(id: string, patch: Partial<Omit<Expense, 'id' | 'createdAt'>>): Promise<Expense>
  deleteExpense(id: string): Promise<boolean>
  restoreExpense(expense: Expense): Promise<void>

  // Assets
  getAssets(): Promise<Asset[]>
  addAsset(asset: Omit<Asset, 'id'>): Promise<Asset>
  removeAsset(id: string): Promise<boolean>

  // Investments
  getInvestmentTxs(): Promise<InvestmentTx[]>
  addInvestmentTx(tx: Omit<InvestmentTx, 'id' | 'createdAt'>): Promise<InvestmentTx>
  deleteInvestmentTx(id: string): Promise<boolean>
  restoreInvestmentTx(tx: InvestmentTx): Promise<void>

  // Categorization
  getLearnedCategories(): Promise<Record<string, string>>
  learnCategory(note: string, category: string): Promise<void>

  // Mock static prices (in paise)
  getMockPrices(): Promise<Record<string, number>>

  // Derived / Calculated
  getHoldings(): Promise<Holding[]>
  getPortfolioTotals(): Promise<PortfolioTotals>
  getTypeAllocation(): Promise<TypeAllocation[]>
  getInsights(now?: Date): Promise<InsightsData>

  // Demo controls
  resetDemoData(): Promise<void>
  clearDemoData(): Promise<void>
  loadStressTestExpenses(count?: number): Promise<number>

  // Backup & Restore
  exportData?(): any
  importData?(jsonString: string, mode?: 'merge' | 'replace'): { importedCount: number; mode: 'merge' | 'replace' }

  // Pub/Sub
  subscribe(listener: () => void): () => void
}
