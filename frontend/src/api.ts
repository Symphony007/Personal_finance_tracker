/**
 * API client and types for Personal Finance Tracker.
 */

export type TransactionType = "expense" | "income";
export type PaymentMethod = "Cash" | "UPI";

export interface Category {
  id: string;
  name: string;
  type: TransactionType;
  color_key: string;
  created_at: string;
  transaction_count: number;
}

export interface CategoryCreateInput {
  name: string;
  type: TransactionType;
  color_key?: string;
}

export interface Transaction {
  id: string;
  amount: number; // in integer paise
  type: TransactionType;
  category_id: string;
  category_name: string;
  category_color_key: string;
  date: string; // YYYY-MM-DD
  note: string;
  payment_method: PaymentMethod;
  created_at: string;
  updated_at: string;
}

export interface TransactionInput {
  amount: number; // in integer paise
  type: TransactionType;
  category_id: string;
  date: string;
  note: string;
  payment_method: PaymentMethod;
}

export interface CategoryBreakdownItem {
  category_id: string;
  category_name: string;
  color_key: string;
  total: number; // in paise
  percentage: number;
}

export interface MonthSummary {
  month: string;
  total_expense: number; // in paise
  total_income: number; // in paise
  net: number; // in paise
  category_breakdown: CategoryBreakdownItem[];
}

/**
 * Format paise into Indian Rupee string with Indian numbering system.
 * e.g. 1050000 paise -> ₹10,500.00
 */
export function formatPaise(paise: number): string {
  const isNegative = paise < 0;
  const absPaise = Math.abs(paise);
  const rupees = Math.floor(absPaise / 100);
  const remPaise = absPaise % 100;
  const formattedRupees = rupees.toLocaleString("en-IN");
  const formattedPaise = remPaise.toString().padStart(2, "0");
  return `${isNegative ? "-" : ""}₹${formattedRupees}.${formattedPaise}`;
}

/**
 * Convert user entered rupee string (e.g. "450.50" or "1000") to integer paise.
 * Safely parses integer and decimal parts to avoid float precision errors.
 */
export function parseRupeesToPaise(value: string): number {
  const cleaned = value.trim();
  if (!cleaned) return 0;
  const parts = cleaned.split(".");
  const rupees = parseInt(parts[0], 10) || 0;
  let paise = 0;
  if (parts.length > 1) {
    const paiseStr = parts[1].padEnd(2, "0").slice(0, 2);
    paise = parseInt(paiseStr, 10) || 0;
  }
  return rupees * 100 + paise;
}

/**
 * Convert integer paise to decimal string for edit input fields (e.g. 1050 -> "10.50")
 */
export function paiseToInputString(paise: number): string {
  const rupees = Math.floor(paise / 100);
  const remPaise = paise % 100;
  if (remPaise === 0) {
    return rupees.toString();
  }
  return `${rupees}.${remPaise.toString().padStart(2, "0")}`;
}

async function handleResponse<T>(res: Response): Promise<T> {
  if (!res.ok) {
    let errorMsg = `Server error (${res.status})`;
    try {
      const errorData = await res.json();
      if (errorData && errorData.detail) {
        if (typeof errorData.detail === "string") {
          errorMsg = errorData.detail;
        } else if (Array.isArray(errorData.detail)) {
          errorMsg = errorData.detail.map((e: { msg?: string }) => e.msg || JSON.stringify(e)).join(", ");
        }
      }
    } catch {
      // fallback
    }
    throw new Error(errorMsg);
  }
  if (res.status === 204) {
    return {} as T;
  }
  return res.json();
}

export async function fetchCategories(): Promise<Category[]> {
  const res = await fetch("/api/categories");
  return handleResponse<Category[]>(res);
}

export async function createCategory(data: CategoryCreateInput): Promise<Category> {
  const res = await fetch("/api/categories", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data),
  });
  return handleResponse<Category>(res);
}

export async function deleteCategory(id: string): Promise<void> {
  const res = await fetch(`/api/categories/${id}`, {
    method: "DELETE",
  });
  await handleResponse<void>(res);
}

export async function fetchTransactions(month: string): Promise<Transaction[]> {
  const res = await fetch(`/api/transactions?month=${encodeURIComponent(month)}`);
  return handleResponse<Transaction[]>(res);
}

export async function createTransaction(data: TransactionInput): Promise<Transaction> {
  const res = await fetch("/api/transactions", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data),
  });
  return handleResponse<Transaction>(res);
}

export async function updateTransaction(id: string, data: TransactionInput): Promise<Transaction> {
  const res = await fetch(`/api/transactions/${id}`, {
    method: "PUT",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data),
  });
  return handleResponse<Transaction>(res);
}

export async function deleteTransaction(id: string): Promise<void> {
  const res = await fetch(`/api/transactions/${id}`, {
    method: "DELETE",
  });
  await handleResponse<void>(res);
}

export async function fetchSummary(month: string): Promise<MonthSummary> {
  const res = await fetch(`/api/summary?month=${encodeURIComponent(month)}`);
  return handleResponse<MonthSummary>(res);
}
