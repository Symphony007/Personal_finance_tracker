/**
 * SqliteDataProvider:
 * Production data provider backed by SQLite (expo-sqlite).
 * Enforces schema versioning, ordered migrations, optimistic updates,
 * and automatic snapshots for import/clear.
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
import { calculateInsights } from '../modules/insights'

export interface ISqliteDatabase {
  execSync(sql: string): void
  runSync(sql: string, ...params: any[]): { changes: number; lastInsertRowId: number }
  getAllSync<T>(sql: string, ...params: any[]): T[]
  getFirstSync<T>(sql: string, ...params: any[]): T | null
  withTransactionSync<T>(action: () => T): T
}

export interface DatabaseSnapshot {
  id: string
  createdAt: string
  expensesJson: string
  settingsJson: string
}

export interface ExportPayload {
  version: number
  exportedAt: string
  appVersion: string
  expenses: Array<{
    id: string
    amountPaise: number
    category: string
    note: string
    date: string
    method: 'upi' | 'cash'
    createdAt: string
  }>
  settings: {
    name: string
    monthlyBudgetPaise: number
    lastExportAt?: string
  }
  data: {
    profile: {
      name: string
      monthlyBudgetPaise: number
      lastExportAt?: string
    }
    expenses: Array<{
      id: string
      amountPaise: number
      category: string
      note: string
      date: string
      method: 'upi' | 'cash'
      createdAt: string
    }>
  }
}

/**
 * In-memory SQLite emulator for Node/Vitest test environments.
 */
export function createInMemoryDatabase(): ISqliteDatabase {
  const tables: Record<string, any[]> = {
    migrations: [],
    settings: [],
    expenses: [],
    snapshots: [],
  }

  return {
    execSync(sql: string) {
      if (sql.includes('CREATE TABLE IF NOT EXISTS migrations')) {
        if (!tables.migrations) tables.migrations = []
      }
      if (sql.includes('CREATE TABLE IF NOT EXISTS settings')) {
        if (!tables.settings) tables.settings = []
      }
      if (sql.includes('INSERT OR IGNORE INTO settings')) {
        if (tables.settings.length === 0) {
          tables.settings.push({
            id: 1,
            name: '',
            monthlyBudgetPaise: 0,
            lastExportAt: null,
            createdAt: new Date().toISOString(),
            schemaVersion: 1,
          })
        }
      }
      if (sql.includes('CREATE TABLE IF NOT EXISTS expenses')) {
        if (!tables.expenses) tables.expenses = []
      }
      if (sql.includes('CREATE TABLE IF NOT EXISTS snapshots')) {
        if (!tables.snapshots) tables.snapshots = []
      }
    },

    runSync(sql: string, ...params: any[]) {
      const trimmed = sql.trim()
      const lower = trimmed.toLowerCase()

      if (lower.startsWith('insert into migrations')) {
        tables.migrations.push({ version: params[0], appliedAt: params[1] })
        return { changes: 1, lastInsertRowId: params[0] }
      }

      if (lower.startsWith('insert into expenses') || lower.startsWith('insert or replace into expenses')) {
        const id = params[0]
        const idx = tables.expenses.findIndex((e) => e.id === id)
        const row = {
          id: params[0],
          amountPaise: params[1],
          category: params[2],
          note: params[3],
          date: params[4],
          method: params[5],
          createdAt: params[6],
          updatedAt: params[7],
        }
        if (idx >= 0) {
          tables.expenses[idx] = row
        } else {
          tables.expenses.push(row)
        }
        return { changes: 1, lastInsertRowId: 1 }
      }

      if (lower.startsWith('update settings set')) {
        if (tables.settings.length > 0) {
          if (lower.includes('name = ?, monthlybudgetpaise = ?, lastexportat = ?')) {
            tables.settings[0].name = params[0]
            tables.settings[0].monthlyBudgetPaise = params[1]
            tables.settings[0].lastExportAt = params[2]
          } else if (lower.includes('lastexportat = ?')) {
            tables.settings[0].lastExportAt = params[0]
          }
        }
        return { changes: 1, lastInsertRowId: 1 }
      }

      if (lower.startsWith('update expenses set')) {
        const id = params[params.length - 1]
        const row = tables.expenses.find((e) => e.id === id)
        if (row) {
          if (params.length === 6) {
            row.amountPaise = params[0]
            row.category = params[1]
            row.note = params[2]
            row.date = params[3]
            row.method = params[4]
          }
          return { changes: 1, lastInsertRowId: 1 }
        }
        return { changes: 0, lastInsertRowId: 0 }
      }

      if (lower.startsWith('delete from expenses where id = ?')) {
        const id = params[0]
        const before = tables.expenses.length
        tables.expenses = tables.expenses.filter((e) => e.id !== id)
        return { changes: before - tables.expenses.length, lastInsertRowId: 0 }
      }

      if (lower.startsWith('delete from expenses')) {
        const count = tables.expenses.length
        tables.expenses = []
        return { changes: count, lastInsertRowId: 0 }
      }

      if (lower.startsWith('insert into snapshots')) {
        tables.snapshots.push({
          id: params[0],
          createdAt: params[1],
          expensesJson: params[2],
          settingsJson: params[3],
        })
        return { changes: 1, lastInsertRowId: 1 }
      }

      if (lower.startsWith('delete from snapshots where id not in')) {
        const keepIds = params
        tables.snapshots = tables.snapshots.filter((s) => keepIds.includes(s.id))
        return { changes: 1, lastInsertRowId: 0 }
      }

      return { changes: 0, lastInsertRowId: 0 }
    },

    getAllSync<T>(sql: string, ...params: any[]): T[] {
      const lower = sql.trim().toLowerCase()
      if (lower.includes('from migrations')) {
        return [...tables.migrations] as T[]
      }
      if (lower.includes('from expenses')) {
        return [...tables.expenses] as T[]
      }
      if (lower.includes('from settings')) {
        return [...tables.settings] as T[]
      }
      if (lower.includes('from snapshots')) {
        return [...tables.snapshots] as T[]
      }
      return []
    },

    getFirstSync<T>(sql: string, ...params: any[]): T | null {
      const all = this.getAllSync<T>(sql, ...params)
      return all.length > 0 ? all[0] : null
    },

    withTransactionSync<T>(action: () => T): T {
      return action()
    },
  }
}

function generateUUID(): string {
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c) => {
    const r = (Math.random() * 16) | 0
    const v = c === 'x' ? r : (r & 0x3) | 0x8
    return v.toString(16)
  })
}

export class SqliteDataProvider implements DataProvider {
  private db: ISqliteDatabase
  private listeners: Set<() => void> = new Set()
  private profileCache: UserProfile
  private expensesCache: Expense[] = []
  private learnedCache: Record<string, string> = {}

  constructor(customDb?: ISqliteDatabase) {
    if (customDb) {
      this.db = customDb
    } else {
      let nativeDb: ISqliteDatabase | null = null
      try {
        const SQLite = require('expo-sqlite')
        if (SQLite && typeof SQLite.openDatabaseSync === 'function') {
          nativeDb = SQLite.openDatabaseSync('koshya.db')
        }
      } catch {
        // Native SQLite binding unavailable (e.g. Node/Vitest)
      }
      this.db = nativeDb || createInMemoryDatabase()
    }

    this.profileCache = {
      name: '',
      monthlyBudgetPaise: 0,
      currency: 'INR',
      reduceEffects: false,
    }

    this.initDatabase()
  }

  private initDatabase() {
    this.runMigrations()
    this.loadFromDatabase()
  }

  private runMigrations() {
    // Migration table
    this.db.execSync(`
      CREATE TABLE IF NOT EXISTS migrations (
        version INTEGER PRIMARY KEY,
        appliedAt TEXT NOT NULL
      );
    `)

    const applied = this.db.getAllSync<{ version: number }>(
      'SELECT version FROM migrations ORDER BY version ASC;'
    )
    const appliedVersions = new Set(applied.map((m) => m.version))

    // Version 1 Migration
    if (!appliedVersions.has(1)) {
      this.db.withTransactionSync(() => {
        this.db.execSync(`
          CREATE TABLE IF NOT EXISTS settings (
            id INTEGER PRIMARY KEY CHECK (id = 1),
            name TEXT NOT NULL DEFAULT '',
            monthlyBudgetPaise INTEGER NOT NULL DEFAULT 0,
            lastExportAt TEXT,
            createdAt TEXT NOT NULL,
            schemaVersion INTEGER NOT NULL DEFAULT 1
          );

          INSERT OR IGNORE INTO settings (id, name, monthlyBudgetPaise, lastExportAt, createdAt, schemaVersion)
          VALUES (1, '', 0, NULL, datetime('now'), 1);

          CREATE TABLE IF NOT EXISTS expenses (
            id TEXT PRIMARY KEY,
            amountPaise INTEGER NOT NULL CHECK (amountPaise > 0),
            category TEXT NOT NULL,
            note TEXT NOT NULL,
            date TEXT NOT NULL,
            method TEXT NOT NULL CHECK (method IN ('upi', 'cash')),
            createdAt TEXT NOT NULL,
            updatedAt TEXT NOT NULL
          );

          CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(date);

          CREATE TABLE IF NOT EXISTS snapshots (
            id TEXT PRIMARY KEY,
            createdAt TEXT NOT NULL,
            expensesJson TEXT NOT NULL,
            settingsJson TEXT NOT NULL
          );
        `)
        this.db.runSync(
          'INSERT INTO migrations (version, appliedAt) VALUES (?, ?);',
          1,
          new Date().toISOString()
        )
      })
    }
  }

  private loadFromDatabase() {
    try {
      const settingsRow = this.db.getFirstSync<{
        name: string
        monthlyBudgetPaise: number
        lastExportAt: string | null
      }>('SELECT name, monthlyBudgetPaise, lastExportAt FROM settings WHERE id = 1;')

      if (settingsRow) {
        this.profileCache = {
          ...this.profileCache,
          name: settingsRow.name || '',
          monthlyBudgetPaise: Number(settingsRow.monthlyBudgetPaise) || 0,
          lastExportAt: settingsRow.lastExportAt || undefined,
        }
      }

      const rows = this.db.getAllSync<{
        id: string
        amountPaise: number
        category: string
        note: string
        date: string
        method: 'upi' | 'cash'
        createdAt: string
      }>('SELECT id, amountPaise, category, note, date, method, createdAt FROM expenses ORDER BY date DESC, createdAt DESC;')

      this.expensesCache = rows.map((r) => ({
        id: r.id,
        amountPaise: Number(r.amountPaise),
        category: r.category,
        note: r.note,
        date: r.date,
        method: r.method,
        createdAt: r.createdAt,
      }))
    } catch {
      // In case of error during initial load, fallback to empty
    }
  }

  private notify() {
    this.listeners.forEach((listener) => {
      try {
        listener()
      } catch {}
    })
  }

  public subscribe(listener: () => void): () => void {
    this.listeners.add(listener)
    return () => this.listeners.delete(listener)
  }

  // Profile API
  public async getProfile(): Promise<UserProfile> {
    if (this.profileCache.simulateLoading) {
      await new Promise((r) => setTimeout(r, 2000))
    }
    return { ...this.profileCache }
  }

  public async updateProfile(patch: Partial<UserProfile>): Promise<UserProfile> {
    this.profileCache = { ...this.profileCache, ...patch }
    try {
      this.db.runSync(
        'UPDATE settings SET name = ?, monthlyBudgetPaise = ?, lastExportAt = ? WHERE id = 1;',
        this.profileCache.name,
        this.profileCache.monthlyBudgetPaise,
        this.profileCache.lastExportAt || null
      )
    } catch {}
    this.notify()
    return { ...this.profileCache }
  }

  // Expenses API
  public async getExpenses(): Promise<Expense[]> {
    if (this.profileCache.simulateLoading) {
      await new Promise((r) => setTimeout(r, 2000))
    }
    return [...this.expensesCache]
  }

  public async addExpense(expenseData: Omit<Expense, 'id' | 'createdAt'>): Promise<Expense> {
    if (expenseData.amountPaise <= 0) {
      throw new Error('Expense amountPaise must be greater than 0')
    }

    const id = generateUUID()
    const nowIso = new Date().toISOString()
    const newExpense: Expense = {
      ...expenseData,
      id,
      createdAt: nowIso,
    }

    this.db.runSync(
      'INSERT INTO expenses (id, amountPaise, category, note, date, method, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
      newExpense.id,
      newExpense.amountPaise,
      newExpense.category,
      newExpense.note,
      newExpense.date,
      newExpense.method,
      newExpense.createdAt,
      nowIso
    )

    this.expensesCache.unshift(newExpense)
    this.notify()
    return newExpense
  }

  public async updateExpense(
    id: string,
    patch: Partial<Omit<Expense, 'id' | 'createdAt'>>
  ): Promise<Expense> {
    const idx = this.expensesCache.findIndex((e) => e.id === id)
    if (idx < 0) {
      throw new Error(`Expense ${id} not found`)
    }

    const updated: Expense = { ...this.expensesCache[idx], ...patch }
    if (updated.amountPaise <= 0) {
      throw new Error('Expense amountPaise must be greater than 0')
    }

    const nowIso = new Date().toISOString()
    this.db.runSync(
      'UPDATE expenses SET amountPaise = ?, category = ?, note = ?, date = ?, method = ?, updatedAt = ? WHERE id = ?;',
      updated.amountPaise,
      updated.category,
      updated.note,
      updated.date,
      updated.method,
      nowIso,
      id
    )

    this.expensesCache[idx] = updated
    this.notify()
    return updated
  }

  public async deleteExpense(id: string): Promise<boolean> {
    const beforeLen = this.expensesCache.length
    this.expensesCache = this.expensesCache.filter((e) => e.id !== id)
    if (this.expensesCache.length !== beforeLen) {
      this.db.runSync('DELETE FROM expenses WHERE id = ?;', id)
      this.notify()
      return true
    }
    return false
  }

  public async restoreExpense(expense: Expense): Promise<void> {
    this.db.runSync(
      'INSERT OR REPLACE INTO expenses (id, amountPaise, category, note, date, method, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
      expense.id,
      expense.amountPaise,
      expense.category,
      expense.note,
      expense.date,
      expense.method,
      expense.createdAt,
      new Date().toISOString()
    )

    const existsIdx = this.expensesCache.findIndex((e) => e.id === expense.id)
    if (existsIdx >= 0) {
      this.expensesCache[existsIdx] = expense
    } else {
      this.expensesCache.push(expense)
      this.expensesCache.sort((a, b) => b.date.localeCompare(a.date))
    }
    this.notify()
  }

  // Assets & Investments (Empty in real mode; locked tabs use demo provider)
  public async getAssets(): Promise<Asset[]> {
    return []
  }

  public async addAsset(asset: Omit<Asset, 'id'>): Promise<Asset> {
    const newAsset: Asset = { ...asset, id: generateUUID() }
    return newAsset
  }

  public async removeAsset(_id: string): Promise<boolean> {
    return false
  }

  public async getInvestmentTxs(): Promise<InvestmentTx[]> {
    return []
  }

  public async addInvestmentTx(tx: Omit<InvestmentTx, 'id' | 'createdAt'>): Promise<InvestmentTx> {
    return { ...tx, id: generateUUID(), createdAt: new Date().toISOString() }
  }

  public async deleteInvestmentTx(_id: string): Promise<boolean> {
    return false
  }

  public async restoreInvestmentTx(_tx: InvestmentTx): Promise<void> {}

  // Categorization
  public async getLearnedCategories(): Promise<Record<string, string>> {
    return { ...this.learnedCache }
  }

  public async learnCategory(note: string, category: string): Promise<void> {
    this.learnedCache[note.trim().toLowerCase()] = category
    this.notify()
  }

  public async getMockPrices(): Promise<Record<string, number>> {
    return {}
  }

  // Derived / Calculated
  public async getHoldings(): Promise<Holding[]> {
    return []
  }

  public async getPortfolioTotals(): Promise<PortfolioTotals> {
    return {
      valuePaise: 0,
      investedPaise: 0,
      gainPaise: 0,
      gainPercentage: 0,
    }
  }

  public async getTypeAllocation(): Promise<TypeAllocation[]> {
    return []
  }

  public async getInsights(now?: Date): Promise<InsightsData> {
    return calculateInsights(this.expensesCache, [], [], now || new Date())
  }

  // Snapshots & Backup (Maintains last 3 snapshots)
  public takeSnapshot(): DatabaseSnapshot {
    const snapshot: DatabaseSnapshot = {
      id: generateUUID(),
      createdAt: new Date().toISOString(),
      expensesJson: JSON.stringify(this.expensesCache),
      settingsJson: JSON.stringify(this.profileCache),
    }

    try {
      this.db.runSync(
        'INSERT INTO snapshots (id, createdAt, expensesJson, settingsJson) VALUES (?, ?, ?, ?);',
        snapshot.id,
        snapshot.createdAt,
        snapshot.expensesJson,
        snapshot.settingsJson
      )

      // Keep only the last 3 snapshots
      const allSnapshots = this.db.getAllSync<{ id: string; createdAt: string }>(
        'SELECT id, createdAt FROM snapshots ORDER BY createdAt DESC;'
      )
      if (allSnapshots.length > 3) {
        const keepIds = allSnapshots.slice(0, 3).map((s) => s.id)
        this.db.runSync(
          `DELETE FROM snapshots WHERE id NOT IN (${keepIds.map(() => '?').join(',')});`,
          ...keepIds
        )
      }
    } catch {}

    return snapshot
  }

  public getSnapshots(): DatabaseSnapshot[] {
    try {
      return this.db.getAllSync<DatabaseSnapshot>(
        'SELECT id, createdAt, expensesJson, settingsJson FROM snapshots ORDER BY createdAt DESC;'
      )
    } catch {
      return []
    }
  }

  // Export JSON Payload
  public exportData(): ExportPayload {
    const nowIso = new Date().toISOString()
    this.updateProfile({ lastExportAt: nowIso })

    const expensesList = this.expensesCache.map((e) => ({
      id: e.id,
      amountPaise: e.amountPaise,
      category: e.category,
      note: e.note,
      date: e.date,
      method: e.method,
      createdAt: e.createdAt,
    }))

    const settingsObj = {
      name: this.profileCache.name,
      monthlyBudgetPaise: this.profileCache.monthlyBudgetPaise,
      lastExportAt: nowIso,
    }

    return {
      version: 1,
      exportedAt: nowIso,
      appVersion: '1.0.0',
      expenses: expensesList,
      settings: settingsObj,
      data: {
        profile: settingsObj,
        expenses: expensesList,
      },
    } as any
  }

  // Strict Import with automatic pre-snapshot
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

    // Strict validation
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

    const validatedExpenses: Expense[] = []
    for (let i = 0; i < rawExpenses.length; i++) {
      const item = rawExpenses[i]
      if (!item || typeof item !== 'object') {
        throw new Error(`Expense record at index ${i} is not an object`)
      }
      if (!item.id || typeof item.id !== 'string') {
        throw new Error('Expense missing valid id')
      }
      if (typeof item.amountPaise !== 'number' || item.amountPaise <= 0 || !Number.isFinite(item.amountPaise)) {
        throw new Error('Expense amountPaise must be a positive integer')
      }
      if (!item.category || typeof item.category !== 'string') {
        throw new Error('Expense missing valid category')
      }
      if (!item.date || !/^\d{4}-\d{2}-\d{2}$/.test(item.date)) {
        throw new Error('Expense date must be YYYY-MM-DD')
      }
      if (item.method !== 'upi' && item.method !== 'cash') {
        throw new Error('Expense method must be upi or cash')
      }

      validatedExpenses.push({
        id: item.id,
        amountPaise: Math.round(item.amountPaise),
        category: item.category,
        note: typeof item.note === 'string' ? item.note : '',
        date: item.date,
        method: item.method,
        createdAt: typeof item.createdAt === 'string' ? item.createdAt : new Date().toISOString(),
      })
    }

    // Take automatic snapshot before mutating
    this.takeSnapshot()

    let importedCount = 0

    if (mode === 'replace') {
      this.db.withTransactionSync(() => {
        this.db.runSync('DELETE FROM expenses;')
        for (const e of validatedExpenses) {
          this.db.runSync(
            'INSERT INTO expenses (id, amountPaise, category, note, date, method, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
            e.id,
            e.amountPaise,
            e.category,
            e.note,
            e.date,
            e.method,
            e.createdAt,
            new Date().toISOString()
          )
        }

        const settingsData = parsed.settings || (parsed.data && parsed.data.profile)
        if (settingsData) {
          const name = typeof settingsData.name === 'string' ? settingsData.name : ''
          const monthlyBudgetPaise = Number(settingsData.monthlyBudgetPaise) || 0
          this.profileCache.name = name
          this.profileCache.monthlyBudgetPaise = monthlyBudgetPaise
          this.db.runSync(
            'UPDATE settings SET name = ?, monthlyBudgetPaise = ? WHERE id = 1;',
            name,
            monthlyBudgetPaise
          )
        }
      })

      this.expensesCache = [...validatedExpenses].sort((a, b) => b.date.localeCompare(a.date))
      importedCount = validatedExpenses.length
    } else {
      // Merge mode
      const existingIds = new Set(this.expensesCache.map((e) => e.id))
      const toInsert: Expense[] = []

      for (const e of validatedExpenses) {
        if (!existingIds.has(e.id)) {
          toInsert.push(e)
          existingIds.add(e.id)
        }
      }

      if (toInsert.length > 0) {
        this.db.withTransactionSync(() => {
          for (const e of toInsert) {
            this.db.runSync(
              'INSERT INTO expenses (id, amountPaise, category, note, date, method, createdAt, updatedAt) VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
              e.id,
              e.amountPaise,
              e.category,
              e.note,
              e.date,
              e.method,
              e.createdAt,
              new Date().toISOString()
            )
          }
        })
        this.expensesCache = [...this.expensesCache, ...toInsert].sort((a, b) => b.date.localeCompare(a.date))
      }
      importedCount = toInsert.length
    }

    this.notify()
    return { importedCount, mode }
  }

  // Clear data with automatic snapshot
  public async clearDemoData(): Promise<void> {
    this.takeSnapshot()
    this.db.runSync('DELETE FROM expenses;')
    this.db.runSync('UPDATE settings SET name = "", monthlyBudgetPaise = 0 WHERE id = 1;')
    this.expensesCache = []
    this.profileCache.name = ''
    this.profileCache.monthlyBudgetPaise = 0
    this.notify()
  }

  public async resetDemoData(): Promise<void> {
    await this.clearDemoData()
  }

  public async loadStressTestExpenses(count: number = 2000): Promise<number> {
    const { defaultMockDataProvider } = require('./MockDataProvider')
    return defaultMockDataProvider.loadStressTestExpenses(count)
  }
}

export const defaultSqliteDataProvider = new SqliteDataProvider()
