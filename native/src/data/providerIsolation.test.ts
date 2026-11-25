import { describe, it, expect, beforeEach } from 'vitest'
import { SqliteDataProvider, createInMemoryDatabase } from './SqliteDataProvider'
import { MockDataProvider } from './MockDataProvider'

describe('Stage 2: Provider Isolation & SQLite Migrations', () => {
  let realProvider: SqliteDataProvider
  let demoProvider: MockDataProvider

  beforeEach(() => {
    realProvider = new SqliteDataProvider(createInMemoryDatabase())
    demoProvider = new MockDataProvider()
  })

  it('runs versioned migrations on initialization', async () => {
    const profile = await realProvider.getProfile()
    expect(profile).toBeDefined()
    expect(profile.name).toBe('')
    expect(profile.monthlyBudgetPaise).toBe(0)

    const expenses = await realProvider.getExpenses()
    expect(expenses).toEqual([])
  })

  it('proves that locked demo provider and live real provider cannot mix', async () => {
    // 1. Initial State: Real provider is empty; Demo provider has seeded mock expenses
    const initialRealExpenses = await realProvider.getExpenses()
    const initialDemoExpenses = await demoProvider.getExpenses()

    expect(initialRealExpenses.length).toBe(0)
    expect(initialDemoExpenses.length).toBeGreaterThan(0)

    // 2. Add real expense to Real Provider
    const realExpense = await realProvider.addExpense({
      amountPaise: 45000, // ₹450.00
      category: 'Food & Dining',
      note: 'Fresh salad delivery',
      date: '2026-11-25',
      method: 'upi',
    })

    const updatedReal = await realProvider.getExpenses()
    const updatedDemo = await demoProvider.getExpenses()

    // Real provider has the new expense
    expect(updatedReal).toHaveLength(1)
    expect(updatedReal[0].id).toBe(realExpense.id)
    expect(updatedReal[0].note).toBe('Fresh salad delivery')

    // Demo provider MUST NOT have the real expense
    expect(updatedDemo.find((e) => e.id === realExpense.id)).toBeUndefined()
    expect(updatedDemo.find((e) => e.note === 'Fresh salad delivery')).toBeUndefined()

    // 3. Mutate Demo Provider (e.g. delete all demo data)
    await demoProvider.clearDemoData()
    const clearedDemo = await demoProvider.getExpenses()
    expect(clearedDemo).toHaveLength(0)

    // Real provider MUST remain untouched and retain real expense
    const checkReal = await realProvider.getExpenses()
    expect(checkReal).toHaveLength(1)
    expect(checkReal[0].note).toBe('Fresh salad delivery')

    // 4. Portfolio isolation: Real provider returns empty holdings; Demo returns mock holdings
    const realHoldings = await realProvider.getHoldings()
    const realTotals = await realProvider.getPortfolioTotals()
    expect(realHoldings).toEqual([])
    expect(realTotals.valuePaise).toBe(0)

    // Reset demo provider to check mock holdings
    await demoProvider.resetDemoData()
    const demoHoldings = await demoProvider.getHoldings()
    expect(demoHoldings.length).toBeGreaterThan(0)
  })

  it('enforces optimistic updates and listener subscriptions', async () => {
    let notifiedCount = 0
    const unsubscribe = realProvider.subscribe(() => {
      notifiedCount++
    })

    await realProvider.addExpense({
      amountPaise: 12000,
      category: 'Groceries',
      note: 'Milk and bread',
      date: '2026-11-25',
      method: 'upi',
    })

    expect(notifiedCount).toBe(1)

    await realProvider.updateProfile({ name: 'Deepmalya' })
    expect(notifiedCount).toBe(2)

    unsubscribe()
    await realProvider.updateProfile({ monthlyBudgetPaise: 5000000 })
    expect(notifiedCount).toBe(2) // No further notifications after unsubscribe
  })

  it('executes export and import round-trip with strict validation and auto-snapshot', async () => {
    // Populate real provider with 2 expenses
    await realProvider.addExpense({
      amountPaise: 20000,
      category: 'Transport',
      note: 'Metro card',
      date: '2026-11-25',
      method: 'upi',
    })
    await realProvider.addExpense({
      amountPaise: 80000,
      category: 'Utilities & Bills',
      note: 'Electricity',
      date: '2026-11-25',
      method: 'upi',
    })
    await realProvider.updateProfile({ name: 'Test User', monthlyBudgetPaise: 3000000 })

    // Export payload
    const exportPayload = realProvider.exportData()
    expect(exportPayload.version).toBe(1)
    expect(exportPayload.data.expenses).toHaveLength(2)
    expect(exportPayload.data.profile.name).toBe('Test User')
    expect(exportPayload.data.profile.lastExportAt).toBeDefined()

    // Corrupted / Bad import: wrong version
    const badVersionPayload = { ...exportPayload, version: 999 }
    expect(() => realProvider.importData(JSON.stringify(badVersionPayload))).toThrow(
      'Unsupported export version: 999'
    )

    // Invalid JSON string
    expect(() => realProvider.importData('not-a-json')).toThrow('Invalid JSON formatting')

    // Invalid expenses schema (negative amount)
    const invalidExpensePayload = {
      version: 1,
      exportedAt: new Date().toISOString(),
      data: {
        profile: { name: 'Bad' },
        expenses: [{ id: 'bad-1', amountPaise: -500, category: 'Food', date: '2026-11-25', method: 'upi' }],
      },
    }
    expect(() => realProvider.importData(JSON.stringify(invalidExpensePayload))).toThrow(
      'Expense amountPaise must be a positive integer'
    )

    // Clear data creates snapshot
    await realProvider.clearDemoData()
    expect(await realProvider.getExpenses()).toHaveLength(0)

    const snapshots = realProvider.getSnapshots()
    expect(snapshots.length).toBeGreaterThan(0)

    // Valid import restores data
    const result = realProvider.importData(JSON.stringify(exportPayload))
    expect(result.importedCount).toBe(2)

    const restoredExpenses = await realProvider.getExpenses()
    expect(restoredExpenses).toHaveLength(2)
    const restoredProfile = await realProvider.getProfile()
    expect(restoredProfile.name).toBe('Test User')
  })

  it('limits automatic snapshots to the last 3', async () => {
    realProvider.takeSnapshot()
    realProvider.takeSnapshot()
    realProvider.takeSnapshot()
    realProvider.takeSnapshot()
    realProvider.takeSnapshot()

    const snapshots = realProvider.getSnapshots()
    expect(snapshots.length).toBeLessThanOrEqual(3)
  })
})
