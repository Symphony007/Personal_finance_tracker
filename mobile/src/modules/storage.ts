/**
 * Storage module: Pluggable storage engine interface with LocalStorage implementation.
 * Pure logic and interface definitions with no React or UI dependencies.
 */

import { Expense } from './stats'
import { categorize } from './categorize'

export interface UserProfile {
  name: string
  monthlyBudgetPaise: number // 0 means no limit
}

export interface ExportData {
  version: 1
  exportedAt: string
  data: {
    profile: UserProfile
    expenses: Expense[]
    learnedCategories: Record<string, string>
  }
}

export interface ImportResult {
  success: boolean
  error?: string
  importedCount?: number
}

export interface StorageEngine {
  loadExpenses(): Promise<Expense[]>
  saveExpenses(expenses: Expense[]): Promise<void>
  loadLearnedCategories(): Promise<Record<string, string>>
  saveLearnedCategories(learned: Record<string, string>): Promise<void>
  loadProfile(): Promise<UserProfile>
  saveProfile(profile: UserProfile): Promise<void>
  exportAll(): Promise<ExportData>
  importAll(raw: unknown): Promise<ImportResult>
  clearAll(): Promise<void>
}

/**
 * Validates untrusted imported JSON data.
 * Rejects malformed or wrong-version files without altering data.
 */
export function validateImportData(raw: unknown): { valid: boolean; error?: string; data?: ExportData } {
  if (!raw || typeof raw !== 'object') {
    return { valid: false, error: 'Imported file is empty or not a valid JSON object' }
  }

  const obj = raw as Record<string, unknown>

  if (obj.version !== 1) {
    return {
      valid: false,
      error: `Unsupported version "${obj.version}". Expected version 1.`,
    }
  }

  if (!obj.data || typeof obj.data !== 'object') {
    return { valid: false, error: 'Missing or malformed data container in backup file' }
  }

  const payload = obj.data as Record<string, unknown>

  if (!Array.isArray(payload.expenses)) {
    return { valid: false, error: 'Invalid backup: "expenses" must be an array' }
  }

  // Validate each expense item
  for (let i = 0; i < payload.expenses.length; i++) {
    const e = payload.expenses[i]
    if (!e || typeof e !== 'object') {
      return { valid: false, error: `Invalid expense at index ${i}: not an object` }
    }
    const item = e as Record<string, unknown>

    if (typeof item.id !== 'string' || !item.id.trim()) {
      return { valid: false, error: `Invalid expense at index ${i}: missing string "id"` }
    }

    if (
      typeof item.amountPaise !== 'number' ||
      !Number.isInteger(item.amountPaise) ||
      item.amountPaise <= 0
    ) {
      return {
        valid: false,
        error: `Invalid expense at index ${i}: "amountPaise" must be a positive integer`,
      }
    }

    if (typeof item.date !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(item.date)) {
      return {
        valid: false,
        error: `Invalid expense at index ${i}: "date" must be formatted as YYYY-MM-DD`,
      }
    }

    if (typeof item.category !== 'string' || !item.category.trim()) {
      return { valid: false, error: `Invalid expense at index ${i}: missing "category"` }
    }

    if (item.method !== 'upi' && item.method !== 'cash') {
      return {
        valid: false,
        error: `Invalid expense at index ${i}: "method" must be "upi" or "cash"`,
      }
    }
  }

  const profile: UserProfile = {
    name:
      payload.profile && typeof (payload.profile as Record<string, unknown>).name === 'string'
        ? ((payload.profile as Record<string, unknown>).name as string).trim()
        : '',
    monthlyBudgetPaise:
      payload.profile &&
      typeof (payload.profile as Record<string, unknown>).monthlyBudgetPaise === 'number'
        ? Math.max(0, Math.round((payload.profile as Record<string, unknown>).monthlyBudgetPaise as number))
        : 0,
  }

  const learnedCategories: Record<string, string> =
    payload.learnedCategories && typeof payload.learnedCategories === 'object'
      ? (payload.learnedCategories as Record<string, string>)
      : {}

  return {
    valid: true,
    data: {
      version: 1,
      exportedAt: typeof obj.exportedAt === 'string' ? obj.exportedAt : new Date().toISOString(),
      data: {
        profile,
        expenses: payload.expenses as Expense[],
        learnedCategories,
      },
    },
  }
}

const STORAGE_KEY_EXPENSES = 'fintrack.pwa.v1.expenses'
const STORAGE_KEY_PROFILE = 'fintrack.pwa.v1.profile'
const STORAGE_KEY_LEARNED = 'fintrack.pwa.v1.learned'

function createSeedExpenses(): Expense[] {
  const now = new Date()
  const y = now.getFullYear()
  const m = now.getMonth() + 1
  const mStr = `${y}-${String(m).padStart(2, '0')}`

  let prevY = y
  let prevM = m - 1
  if (prevM < 1) {
    prevM = 12
    prevY -= 1
  }
  const prevMStr = `${prevY}-${String(prevM).padStart(2, '0')}`

  const seeds: [string, number, string, number, 'upi' | 'cash'][] = [
    // Current month seeds
    ['Rent', 1400000, mStr, 1, 'upi'],
    ['Swiggy dinner', 54000, mStr, 3, 'upi'],
    ['Uber to office', 32000, mStr, 4, 'upi'],
    ['Weekly vegetables', 46000, mStr, 5, 'cash'],
    ['Netflix', 64900, mStr, 6, 'upi'],
    ['Electricity bill', 185000, mStr, 7, 'upi'],
    ['Haircut', 30000, mStr, 8, 'cash'],
    ['Movie with friends', 70000, mStr, 9, 'upi'],
    // Previous month seeds for comparison
    ['Rent', 1400000, prevMStr, 1, 'upi'],
    ['Groceries', 320000, prevMStr, 8, 'upi'],
    ['Flight to Goa', 540000, prevMStr, 14, 'upi'],
    ['Dinner out', 180000, prevMStr, 20, 'upi'],
  ]

  return seeds.map(([title, amountPaise, monthKey, day, method], idx) => ({
    id: `seed-${idx}`,
    note: title,
    amountPaise,
    date: `${monthKey}-${String(day).padStart(2, '0')}`,
    method,
    category: categorize(title),
    createdAt: new Date(Date.now() - (12 - idx) * 3600000).toISOString(),
  }))
}

export class LocalStorageEngine implements StorageEngine {
  private isBrowser(): boolean {
    return typeof window !== 'undefined' && typeof window.localStorage !== 'undefined'
  }

  async loadExpenses(): Promise<Expense[]> {
    if (!this.isBrowser()) return []
    try {
      const raw = localStorage.getItem(STORAGE_KEY_EXPENSES)
      if (!raw) {
        const seeded = createSeedExpenses()
        await this.saveExpenses(seeded)
        return seeded
      }
      const parsed = JSON.parse(raw)
      return Array.isArray(parsed) ? parsed : []
    } catch {
      return []
    }
  }

  async saveExpenses(expenses: Expense[]): Promise<void> {
    if (!this.isBrowser()) return
    localStorage.setItem(STORAGE_KEY_EXPENSES, JSON.stringify(expenses))
  }

  async loadLearnedCategories(): Promise<Record<string, string>> {
    if (!this.isBrowser()) return {}
    try {
      const raw = localStorage.getItem(STORAGE_KEY_LEARNED)
      return raw ? JSON.parse(raw) : {}
    } catch {
      return {}
    }
  }

  async saveLearnedCategories(learned: Record<string, string>): Promise<void> {
    if (!this.isBrowser()) return
    localStorage.setItem(STORAGE_KEY_LEARNED, JSON.stringify(learned))
  }

  async loadProfile(): Promise<UserProfile> {
    const defaultProfile: UserProfile = { name: '', monthlyBudgetPaise: 0 }
    if (!this.isBrowser()) return defaultProfile
    try {
      const raw = localStorage.getItem(STORAGE_KEY_PROFILE)
      return raw ? { ...defaultProfile, ...JSON.parse(raw) } : defaultProfile
    } catch {
      return defaultProfile
    }
  }

  async saveProfile(profile: UserProfile): Promise<void> {
    if (!this.isBrowser()) return
    localStorage.setItem(STORAGE_KEY_PROFILE, JSON.stringify(profile))
  }

  async exportAll(): Promise<ExportData> {
    const [expenses, profile, learnedCategories] = await Promise.all([
      this.loadExpenses(),
      this.loadProfile(),
      this.loadLearnedCategories(),
    ])

    return {
      version: 1,
      exportedAt: new Date().toISOString(),
      data: {
        profile,
        expenses,
        learnedCategories,
      },
    }
  }

  async importAll(raw: unknown): Promise<ImportResult> {
    const validation = validateImportData(raw)
    if (!validation.valid || !validation.data) {
      return { success: false, error: validation.error || 'Invalid backup file' }
    }

    const { profile, expenses, learnedCategories } = validation.data.data
    await Promise.all([
      this.saveExpenses(expenses),
      this.saveProfile(profile),
      this.saveLearnedCategories(learnedCategories),
    ])

    return { success: true, importedCount: expenses.length }
  }

  async clearAll(): Promise<void> {
    if (!this.isBrowser()) return
    localStorage.removeItem(STORAGE_KEY_EXPENSES)
    localStorage.removeItem(STORAGE_KEY_PROFILE)
    localStorage.removeItem(STORAGE_KEY_LEARNED)
  }
}

// Export default singleton instance
export const defaultStorageEngine: StorageEngine = new LocalStorageEngine()
