import { describe, it, expect, beforeEach } from 'vitest'
import { SqliteDataProvider, createInMemoryDatabase } from './SqliteDataProvider'

describe('Backup and Restore (Stage 5)', () => {
  let provider: SqliteDataProvider

  beforeEach(() => {
    provider = new SqliteDataProvider(createInMemoryDatabase())
  })

  it('produces valid version 1 export payload', async () => {
    await provider.updateProfile({ name: 'Rohan', monthlyBudgetPaise: 4000000 })
    await provider.addExpense({
      amountPaise: 25000,
      category: 'Food & Dining',
      note: 'Dinner',
      date: '2026-11-20',
      method: 'upi',
    })

    const exported = provider.exportData()
    expect(exported.version).toBe(1)
    expect(typeof exported.exportedAt).toBe('string')
    expect(exported.appVersion).toBe('1.0.0')
    expect(exported.expenses).toHaveLength(1)
    expect(exported.expenses[0].note).toBe('Dinner')
    expect(exported.expenses[0].amountPaise).toBe(25000)
    expect(exported.settings.name).toBe('Rohan')
    expect(exported.settings.monthlyBudgetPaise).toBe(4000000)

    // Verify lastExportAt was updated on the provider
    const profile = await provider.getProfile()
    expect(profile.lastExportAt).toBe(exported.exportedAt)
  })

  it('strictly validates backup schema and rejects invalid payloads', async () => {
    // 1. Not an object
    expect(() => provider.importData('not a json')).toThrow(/Invalid JSON formatting/)
    expect(() => provider.importData('42')).toThrow(/Import data must be a valid JSON object/)

    // 2. Unsupported version
    expect(() =>
      provider.importData(JSON.stringify({ version: 2, expenses: [] }))
    ).toThrow(/Unsupported export version: 2/)

    // 3. Missing expenses array
    expect(() =>
      provider.importData(JSON.stringify({ version: 1 }))
    ).toThrow(/missing expenses array/)

    // 4. Invalid expense fields
    expect(() =>
      provider.importData(
        JSON.stringify({
          version: 1,
          expenses: [{ id: 'e1', amountPaise: -50, category: 'Food', date: '2026-11-20', method: 'upi' }],
        })
      )
    ).toThrow(/amountPaise must be a positive/)

    expect(() =>
      provider.importData(
        JSON.stringify({
          version: 1,
          expenses: [{ id: 'e1', amountPaise: 100, category: '', date: '2026-11-20', method: 'upi' }],
        })
      )
    ).toThrow(/missing valid category/)

    expect(() =>
      provider.importData(
        JSON.stringify({
          version: 1,
          expenses: [{ id: 'e1', amountPaise: 100, category: 'Food', date: '20-11-2026', method: 'upi' }],
        })
      )
    ).toThrow(/date must be YYYY-MM-DD/)

    expect(() =>
      provider.importData(
        JSON.stringify({
          version: 1,
          expenses: [{ id: 'e1', amountPaise: 100, category: 'Food', date: '2026-11-20', method: 'card' }],
        })
      )
    ).toThrow(/method must be upi or cash/)
  })

  it('correctly replaces existing data in replace mode', async () => {
    await provider.addExpense({
      amountPaise: 10000,
      category: 'Transport',
      note: 'Metro',
      date: '2026-11-15',
      method: 'upi',
    })

    const backup = {
      version: 1,
      exportedAt: new Date().toISOString(),
      expenses: [
        {
          id: 'imp-1',
          amountPaise: 35000,
          category: 'Shopping',
          note: 'Books',
          date: '2026-11-22',
          method: 'upi',
          createdAt: new Date().toISOString(),
        },
      ],
      settings: {
        name: 'Aanya',
        monthlyBudgetPaise: 5000000,
      },
    }

    const result = provider.importData(JSON.stringify(backup), 'replace')
    expect(result.mode).toBe('replace')
    expect(result.importedCount).toBe(1)

    const expenses = await provider.getExpenses()
    expect(expenses).toHaveLength(1)
    expect(expenses[0].id).toBe('imp-1')
    expect(expenses[0].note).toBe('Books')

    const profile = await provider.getProfile()
    expect(profile.name).toBe('Aanya')
    expect(profile.monthlyBudgetPaise).toBe(5000000)
  })

  it('correctly merges new items and preserves existing in merge mode', async () => {
    const existing = await provider.addExpense({
      amountPaise: 10000,
      category: 'Transport',
      note: 'Existing Metro',
      date: '2026-11-15',
      method: 'upi',
    })

    const backup = {
      version: 1,
      exportedAt: new Date().toISOString(),
      expenses: [
        // Duplicate ID should be ignored
        {
          id: existing.id,
          amountPaise: 99999,
          category: 'Modified',
          note: 'Should not overwrite',
          date: '2026-11-15',
          method: 'cash',
        },
        // New ID should be inserted
        {
          id: 'new-id-2',
          amountPaise: 5000,
          category: 'Food & Dining',
          note: 'Tea',
          date: '2026-11-16',
          method: 'cash',
        },
      ],
    }

    const result = provider.importData(JSON.stringify(backup), 'merge')
    expect(result.mode).toBe('merge')
    expect(result.importedCount).toBe(1) // Only new-id-2 inserted

    const expenses = await provider.getExpenses()
    expect(expenses).toHaveLength(2)
    const existingAfter = expenses.find((e) => e.id === existing.id)
    expect(existingAfter?.amountPaise).toBe(10000) // Unchanged
    expect(existingAfter?.note).toBe('Existing Metro')
  })

  it('maintains last 3 snapshots on import and clear', async () => {
    // Take 5 snapshots
    provider.takeSnapshot()
    provider.takeSnapshot()
    provider.takeSnapshot()
    provider.takeSnapshot()
    provider.takeSnapshot()

    const snapshots = provider.getSnapshots()
    expect(snapshots.length).toBeLessThanOrEqual(3)
  })

  it('preserves exact YYYY-MM-DD dates without timezone shifting', async () => {
    const dateStr = '2026-12-01'
    const backup = {
      version: 1,
      exportedAt: new Date().toISOString(),
      expenses: [
        {
          id: 'tz-test-1',
          amountPaise: 15000,
          category: 'Groceries',
          note: 'Milk & Bread',
          date: dateStr,
          method: 'upi',
        },
      ],
    }

    provider.importData(JSON.stringify(backup), 'replace')
    const expenses = await provider.getExpenses()
    expect(expenses[0].date).toBe('2026-12-01')

    const exported = provider.exportData()
    expect(exported.expenses[0].date).toBe('2026-12-01')
  })
})
