/**
 * Typed API client for Fintrack Backend
 */
import type {
  Account,
  Category,
  ImportSummary,
  MonthlySummary,
  Transaction,
  UncategorizedMerchant,
} from './types'

const BASE_URL = '/api'

async function request<T>(endpoint: string, options?: RequestInit): Promise<T> {
  const res = await fetch(`${BASE_URL}${endpoint}`, {
    headers: {
      'Content-Type': 'application/json',
      ...options?.headers,
    },
    ...options,
  })

  if (!res.ok) {
    let errorMsg = `API Error ${res.status}: ${res.statusText}`
    try {
      const err = await res.json()
      if (err.detail) errorMsg = err.detail
    } catch {
      // ignore json parse error
    }
    throw new Error(errorMsg)
  }

  if (res.status === 204) {
    return {} as T
  }

  return res.json()
}

export const api = {
  getAccounts: () => request<Account[]>('/accounts'),

  getCategories: () => request<Category[]>('/categories'),

  getMonthlySummary: (year: number, month: number, accountId?: string) => {
    let url = `/summary/monthly?year=${year}&month=${month}`
    if (accountId) url += `&account_id=${encodeURIComponent(accountId)}`
    return request<MonthlySummary>(url)
  },

  getTransactions: (params?: {
    account_id?: string
    category_id?: string
    direction?: string
    start_date?: string
    end_date?: string
    is_transfer?: boolean
    uncategorized?: boolean
    limit?: number
    offset?: number
  }) => {
    const q = new URLSearchParams()
    if (params) {
      if (params.account_id) q.append('account_id', params.account_id)
      if (params.category_id) q.append('category_id', params.category_id)
      if (params.direction) q.append('direction', params.direction)
      if (params.start_date) q.append('start_date', params.start_date)
      if (params.end_date) q.append('end_date', params.end_date)
      if (params.is_transfer !== undefined) q.append('is_transfer', String(params.is_transfer))
      if (params.uncategorized) q.append('uncategorized', 'true')
      if (params.limit) q.append('limit', String(params.limit))
      if (params.offset) q.append('offset', String(params.offset))
    }
    const queryStr = q.toString() ? `?${q.toString()}` : ''
    return request<Transaction[]>(`/transactions${queryStr}`)
  },

  createTransaction: (data: {
    account_id: string
    ts: string
    amount_minor: number
    currency?: string
    direction: 'debit' | 'credit'
    merchant_raw: string
    merchant_norm?: string
    category_id?: string | null
    source?: string
    external_ref?: string | null
    is_transfer?: boolean
    notes?: string | null
  }) => {
    return request<Transaction>('/transactions', {
      method: 'POST',
      body: JSON.stringify(data),
    })
  },

  updateTransaction: (
    id: string,
    updates: {
      category_id?: string | null
      is_transfer?: boolean
      notes?: string | null
      merchant_norm?: string
      always_categorize_merchant?: boolean
    }
  ) => {
    return request<Transaction>(`/transactions/${id}`, {
      method: 'PUT',
      body: JSON.stringify(updates),
    })
  },

  deleteTransaction: (id: string) => {
    return request<void>(`/transactions/${id}`, {
      method: 'DELETE',
    })
  },

  getUncategorizedMerchants: () => request<UncategorizedMerchant[]>('/transactions/uncategorized'),

  importCSV: async (file: File, accountId: string, bankPreset: string = 'generic'): Promise<ImportSummary> => {
    const formData = new FormData()
    formData.append('file', file)
    formData.append('account_id', accountId)
    formData.append('bank_preset', bankPreset)

    const res = await fetch(`${BASE_URL}/imports/csv`, {
      method: 'POST',
      body: formData,
    })

    if (!res.ok) {
      let errorMsg = `Import failed: ${res.statusText}`
      try {
        const err = await res.json()
        if (err.detail) errorMsg = err.detail
      } catch {
        // fallback
      }
      throw new Error(errorMsg)
    }

    return res.json()
  },
}
