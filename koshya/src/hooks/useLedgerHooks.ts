import { useMemo } from 'react';
import {
  AccountBalance,
  MonthlySummary,
  computeAllAccountBalances,
  computeMonthlySummary,
  computeUpcomingTransactions,
} from '../domain/accounting';
import {
  AccountRow,
  CategoryRow,
  SqlDatabase,
  TransactionRow,
} from '../db/types';
import {
  ChangeNotifier,
  defaultChangeNotifier,
  useTableVersion,
} from '../db/changeNotifier';
import { getDatabaseOrThrow } from '../db/databaseService';

/**
 * Queries all active accounts and their computed posted balances.
 * Subscribes via useSyncExternalStore to ['accounts', 'transactions'].
 */
export function useAccountBalances(
  db?: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): AccountBalance[] {
  const versionKey = useTableVersion(notifier, ['accounts', 'transactions']);
  const conn = db ?? getDatabaseOrThrow();

  return useMemo(() => {
    const accounts = conn.getAllSync<AccountRow>(
      'SELECT * FROM accounts WHERE deleted_at IS NULL ORDER BY sort_order ASC, created_at ASC'
    );
    const txs = conn.getAllSync<TransactionRow>(
      'SELECT * FROM transactions WHERE deleted_at IS NULL'
    );
    return computeAllAccountBalances(accounts, txs);
  }, [conn, versionKey]);
}

/**
 * Queries monthly summary (spending by category, income, net cash flow).
 * Subscribes via useSyncExternalStore to ['transactions', 'categories'].
 */
export function useMonthlySummary(
  monthKey: string,
  db?: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): MonthlySummary {
  const versionKey = useTableVersion(notifier, ['transactions', 'categories']);
  const conn = db ?? getDatabaseOrThrow();

  return useMemo(() => {
    const txs = conn.getAllSync<TransactionRow>(
      'SELECT * FROM transactions WHERE deleted_at IS NULL'
    );
    const cats = conn.getAllSync<CategoryRow>(
      'SELECT * FROM categories WHERE deleted_at IS NULL'
    );
    return computeMonthlySummary(txs, cats, monthKey);
  }, [conn, monthKey, versionKey]);
}

/**
 * Queries pending (upcoming) transactions.
 */
export function useUpcomingTransactions(
  db?: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow[] {
  const versionKey = useTableVersion(notifier, ['transactions']);
  const conn = db ?? getDatabaseOrThrow();

  return useMemo(() => {
    const txs = conn.getAllSync<TransactionRow>(
      "SELECT * FROM transactions WHERE deleted_at IS NULL AND status = 'pending'"
    );
    return computeUpcomingTransactions(txs);
  }, [conn, versionKey]);
}
