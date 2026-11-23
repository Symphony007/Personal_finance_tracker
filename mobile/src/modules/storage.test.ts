import { describe, it, expect } from 'vitest'
import { validateImportData, ExportData } from './storage'

describe('storage module validation', () => {
  const validExport: ExportData = {
    version: 1,
    exportedAt: '2026-11-23T10:00:00.000Z',
    data: {
      profile: {
        name: 'Alex',
        monthlyBudgetPaise: 5000000,
      },
      expenses: [
        {
          id: 'exp-1',
          amountPaise: 125050,
          note: 'Groceries at D-Mart',
          category: 'Groceries',
          date: '2026-11-20',
          method: 'upi',
          createdAt: '2026-11-20T08:00:00.000Z',
        },
      ],
      learnedCategories: {
        'd-mart': 'Groceries',
      },
    },
  }

  it('accepts valid version 1 export data', () => {
    const res = validateImportData(validExport)
    expect(res.valid).toBe(true)
    expect(res.data?.data.expenses).toHaveLength(1)
    expect(res.data?.data.expenses[0].amountPaise).toBe(125050)
    expect(res.data?.data.profile.name).toBe('Alex')
  })

  it('rejects wrong or unsupported version files without altering data', () => {
    const wrongVersion = {
      ...validExport,
      version: 2,
    }
    const res = validateImportData(wrongVersion)
    expect(res.valid).toBe(false)
    expect(res.error).toMatch(/unsupported version/i)
  })

  it('rejects malformed files with missing or invalid fields', () => {
    // Null or non-object
    expect(validateImportData(null).valid).toBe(false)
    expect(validateImportData('not json').valid).toBe(false)

    // Missing expenses array
    expect(validateImportData({ version: 1, data: {} }).valid).toBe(false)

    // Expense with invalid amount (float or negative)
    const invalidAmount = {
      version: 1,
      data: {
        expenses: [
          {
            id: 'bad-1',
            amountPaise: -50,
            note: 'test',
            category: 'Other',
            date: '2026-11-20',
            method: 'upi',
          },
        ],
      },
    }
    const resAmount = validateImportData(invalidAmount)
    expect(resAmount.valid).toBe(false)
    expect(resAmount.error).toMatch(/positive integer/i)

    // Expense with invalid date format
    const invalidDate = {
      version: 1,
      data: {
        expenses: [
          {
            id: 'bad-2',
            amountPaise: 1000,
            note: 'test',
            category: 'Other',
            date: '20-11-2026', // wrong format
            method: 'upi',
          },
        ],
      },
    }
    const resDate = validateImportData(invalidDate)
    expect(resDate.valid).toBe(false)
    expect(resDate.error).toMatch(/YYYY-MM-DD/i)

    // Expense with invalid payment method
    const invalidMethod = {
      version: 1,
      data: {
        expenses: [
          {
            id: 'bad-3',
            amountPaise: 1000,
            note: 'test',
            category: 'Other',
            date: '2026-11-20',
            method: 'card', // invalid method
          },
        ],
      },
    }
    const resMethod = validateImportData(invalidMethod)
    expect(resMethod.valid).toBe(false)
    expect(resMethod.error).toMatch(/"method" must be "upi" or "cash"/i)
  })
})
