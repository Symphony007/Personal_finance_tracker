export interface Account {
  id: string
  name: string
  type: 'bank' | 'cash' | 'card' | 'wallet' | 'broker' | 'crypto'
  currency: string
  created_at: string
}

export interface Category {
  id: string
  name: string
  parent_id: string | null
  is_income: boolean
}

export interface Transaction {
  id: string
  account_id: string
  account_name?: string
  ts: string
  amount_minor: number
  currency: string
  direction: 'debit' | 'credit'
  merchant_raw: string
  merchant_norm: string
  category_id: string | null
  category_name?: string | null
  source: string
  external_ref?: string | null
  is_transfer: boolean
  notes?: string | null
  created_at: string
}

export interface CategorySpendBreakdown {
  category_id: string | null
  category_name: string
  total_minor: number
  count: number
  percentage: number
}

export interface PaymentTypeBreakdown {
  account_type: string
  total_expense_minor: number
  count: number
}

export interface DailySpendItem {
  day: number
  date: string
  total_minor: number
}

export interface MerchantSpendItem {
  merchant_norm: string
  total_minor: number
  count: number
}

export interface MonthlySummary {
  year: number
  month: number
  currency: string
  total_income_minor: number
  total_expense_minor: number
  net_savings_minor: number
  savings_rate_pct: number
  transfers_total_minor: number
  prev_month_expense_minor: number
  prev_month_income_minor: number
  prev_month_name: string
  spending_by_category: CategorySpendBreakdown[]
  spending_by_payment_type: PaymentTypeBreakdown[]
  daily_spending: DailySpendItem[]
  top_merchants: MerchantSpendItem[]
  total_transactions_count: number
}

export interface UncategorizedMerchant {
  merchant_norm: string
  sample_raw: string
  count: number
  total_amount_minor: number
  latest_ts: string
}

export interface ImportSummary {
  account_id: string
  filename: string
  total_rows: number
  imported_count: number
  duplicate_count: number
  categorized_count: number
  uncategorized_count: number
  file_saved_path: string
}
