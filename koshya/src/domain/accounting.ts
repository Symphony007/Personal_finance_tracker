import { AccountRow, CategoryRow, TransactionRow } from '../db/types';

export interface AccountBalance {
  accountId: string;
  name: string;
  kind: AccountRow['kind'];
  currency: string;
  openingMinor: number;
  balanceMinor: number;
  archived: boolean;
}

export function isDebtAccountKind(kind: AccountRow['kind']): boolean {
  return kind === 'credit_card' || kind === 'loan';
}

export interface CategorySpending {
  categoryId: string | null;
  categoryName: string;
  totalMinor: number;
}

export interface MonthlySummary {
  monthKey: string;
  spendingMinor: number;
  incomeMinor: number;
  netCashFlowMinor: number;
  byCategory: CategorySpending[];
}

/**
 * Checks that `dateStr` is strictly `'YYYY-MM-DD'` and a real calendar day
 * (e.g. rejects `'2026-02-30'`, `'2026-13-01'`, `'2026-1-1'`).
 */
export function isValidIsoDate(dateStr: string): boolean {
  if (typeof dateStr !== 'string') return false;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dateStr)) return false;

  const year = Number(dateStr.slice(0, 4));
  const month = Number(dateStr.slice(5, 7));
  const day = Number(dateStr.slice(8, 10));

  if (year < 1900 || year > 9999) return false;
  if (month < 1 || month > 12) return false;

  let maxDay = 31;
  if (month === 2) {
    const isLeap = (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
    maxDay = isLeap ? 29 : 28;
  } else if (month === 4 || month === 6 || month === 9 || month === 11) {
    maxDay = 30;
  }

  return day >= 1 && day <= maxDay;
}

/**
 * Returns inclusive/exclusive date bounds `[startInclusive, endExclusive)` for a `'YYYY-MM'` month.
 * Uses range bounds so SQLite uses `idx_tx_day` cleanly.
 */
export function monthDateBounds(monthKey: string): {
  startInclusive: string;
  endExclusive: string;
} {
  const [yStr, mStr] = monthKey.split('-');
  const y = Number(yStr);
  const m = Number(mStr);
  const nextY = m === 12 ? y + 1 : y;
  const nextM = m === 12 ? 1 : m + 1;
  return {
    startInclusive: `${monthKey}-01`,
    endExclusive: `${String(nextY).padStart(4, '0')}-${String(nextM).padStart(2, '0')}-01`,
  };
}

/**
 * Computes balance in minor units for a single account.
 * Rules:
 * - Soft-deleted accounts/transactions are excluded.
 * - Pending transactions are excluded from posted balances.
 * - Expenses and outgoing transfers subtract from `account_id`.
 * - Income and refunds add to `account_id`.
 * - Incoming transfers add `COALESCE(to_amount_minor, amount_minor)` to `to_account_id`.
 * - Credit-card / loan accounts start at `opening_minor` (0 or negative) and go negative on expenses;
 *   paying them via a transfer (`to_account_id = cc`) increases (reduces debt on) their balance.
 */
export function computeAccountBalance(
  account: Pick<AccountRow, 'id' | 'opening_minor' | 'deleted_at'>,
  transactions: readonly TransactionRow[]
): number {
  if (account.deleted_at !== null) {
    return 0;
  }

  let balance = account.opening_minor;
  for (const tx of transactions) {
    if (tx.deleted_at !== null) continue;
    if (tx.status === 'pending') continue;

    if (tx.account_id === account.id) {
      if (tx.kind === 'income' || tx.kind === 'refund') {
        balance += tx.amount_minor;
      } else if (tx.kind === 'expense' || tx.kind === 'transfer') {
        balance -= tx.amount_minor;
      }
    }

    if (tx.kind === 'transfer' && tx.to_account_id === account.id) {
      balance += tx.to_amount_minor ?? tx.amount_minor;
    }
  }

  return balance;
}

/**
 * Computes posted balances for all active (non-deleted) accounts.
 */
export function computeAllAccountBalances(
  accounts: readonly AccountRow[],
  transactions: readonly TransactionRow[]
): AccountBalance[] {
  return accounts
    .filter((a) => a.deleted_at === null)
    .map((a) => ({
      accountId: a.id,
      name: a.name,
      kind: a.kind,
      currency: a.currency,
      openingMinor: a.opening_minor,
      balanceMinor: computeAccountBalance(a, transactions),
      archived: a.archived === 1,
    }));
}

/**
 * Sums non-deleted refunds per original expense id.
 */
export function computeRefundedByExpenseId(
  transactions: readonly Pick<TransactionRow, 'deleted_at' | 'kind' | 'refund_of_id' | 'amount_minor'>[]
): Record<string, number> {
  const totals: Record<string, number> = {};
  for (const tx of transactions) {
    if (tx.deleted_at !== null || tx.kind !== 'refund' || !tx.refund_of_id) continue;
    totals[tx.refund_of_id] = (totals[tx.refund_of_id] ?? 0) + tx.amount_minor;
  }
  return totals;
}

/**
 * Returns active pending transactions (shown as upcoming, excluded from balances and reports).
 */
export function computeUpcomingTransactions(
  transactions: readonly TransactionRow[]
): TransactionRow[] {
  return transactions
    .filter((tx) => tx.deleted_at === null && tx.status === 'pending')
    .sort((a, b) => a.occurred_on.localeCompare(b.occurred_on));
}

/**
 * Computes month spending by category for `monthKey` (`'YYYY-MM'`).
 * Rules:
 * - Transfers are excluded.
 * - Pending transactions are excluded.
 * - Soft-deleted transactions are excluded.
 * - Refunds reduce spending of the referenced expense's category in the refund's month.
 */
export function computeMonthSpendingByCategory(
  transactions: readonly TransactionRow[],
  categories: readonly CategoryRow[],
  monthKey: string
): CategorySpending[] {
  const catMap = new Map<string, CategoryRow>();
  for (const c of categories) {
    if (c.deleted_at === null) {
      catMap.set(c.id, c);
    }
  }

  // Index non-deleted transactions by id so refunds in this month can look up expenses from any month
  const txById = new Map<string, TransactionRow>();
  for (const tx of transactions) {
    if (tx.deleted_at === null) {
      txById.set(tx.id, tx);
    }
  }

  const monthPrefix = `${monthKey}-`;
  const totals = new Map<string | null, number>();

  for (const tx of transactions) {
    if (tx.deleted_at !== null) continue;
    if (tx.status === 'pending') continue;
    if (!tx.occurred_on.startsWith(monthPrefix)) continue;

    if (tx.kind === 'expense') {
      const catKey = tx.category_id ?? null;
      totals.set(catKey, (totals.get(catKey) ?? 0) + tx.amount_minor);
    } else if (tx.kind === 'refund') {
      let targetCategoryId: string | null = tx.category_id ?? null;
      if (tx.refund_of_id) {
        const original = txById.get(tx.refund_of_id);
        if (original && original.kind === 'expense') {
          targetCategoryId = original.category_id ?? null;
        }
      }
      totals.set(targetCategoryId, (totals.get(targetCategoryId) ?? 0) - tx.amount_minor);
    }
  }

  const result: CategorySpending[] = [];
  for (const [categoryId, totalMinor] of totals.entries()) {
    if (totalMinor === 0) continue;
    const cat = categoryId ? catMap.get(categoryId) : undefined;
    result.push({
      categoryId,
      categoryName: cat ? cat.name : 'Others',
      totalMinor,
    });
  }

  result.sort((a, b) => b.totalMinor - a.totalMinor);
  return result;
}

/**
 * Computes total month spending (posted expenses minus posted refunds in `monthKey`).
 * Transfers and pending/deleted items are excluded.
 */
export function computeMonthSpending(
  transactions: readonly TransactionRow[],
  monthKey: string
): number {
  const monthPrefix = `${monthKey}-`;
  let total = 0;

  for (const tx of transactions) {
    if (tx.deleted_at !== null) continue;
    if (tx.status === 'pending') continue;
    if (!tx.occurred_on.startsWith(monthPrefix)) continue;

    if (tx.kind === 'expense') {
      total += tx.amount_minor;
    } else if (tx.kind === 'refund') {
      total -= tx.amount_minor;
    }
  }

  return total;
}

/**
 * Computes total posted income in `monthKey`.
 * Transfers, refunds, pending, and soft-deleted items are excluded.
 */
export function computeMonthIncome(
  transactions: readonly TransactionRow[],
  monthKey: string
): number {
  const monthPrefix = `${monthKey}-`;
  let total = 0;

  for (const tx of transactions) {
    if (tx.deleted_at !== null) continue;
    if (tx.status === 'pending') continue;
    if (!tx.occurred_on.startsWith(monthPrefix)) continue;

    if (tx.kind === 'income') {
      total += tx.amount_minor;
    }
  }

  return total;
}

/**
 * Computes net cash flow in `monthKey` = monthIncome - monthSpending.
 */
export function computeNetCashFlow(
  transactions: readonly TransactionRow[],
  monthKey: string
): number {
  return (
    computeMonthIncome(transactions, monthKey) -
    computeMonthSpending(transactions, monthKey)
  );
}

/**
 * Computes complete monthly summary (spending, income, net cash flow, category breakdown).
 */
export function computeMonthlySummary(
  transactions: readonly TransactionRow[],
  categories: readonly CategoryRow[],
  monthKey: string
): MonthlySummary {
  const spendingMinor = computeMonthSpending(transactions, monthKey);
  const incomeMinor = computeMonthIncome(transactions, monthKey);
  return {
    monthKey,
    spendingMinor,
    incomeMinor,
    netCashFlowMinor: incomeMinor - spendingMinor,
    byCategory: computeMonthSpendingByCategory(transactions, categories, monthKey),
  };
}
