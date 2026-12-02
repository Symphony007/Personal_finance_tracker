import { useMemo } from 'react';
import {
  AccountBalance,
  MonthlySummary,
  computeAllAccountBalances,
  computeMonthlySummary,
  computeUpcomingTransactions,
} from '../domain/accounting';
import { Transaction } from '../domain/types';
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
import { mapTransactionRow } from '../repositories/sqliteTransactionsRepository';

/**
 * Queries all active (non-deleted) accounts and their computed posted balances.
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
      'SELECT * FROM accounts WHERE deleted_at IS NULL ORDER BY archived ASC, sort_order ASC, created_at ASC'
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
 * Queries earliest month key with live transactions, or null.
 */
export function useEarliestTransactionMonth(
  db?: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): string | null {
  const versionKey = useTableVersion(notifier, ['transactions']);
  const conn = db ?? getDatabaseOrThrow();

  return useMemo(() => {
    const row = conn.getFirstSync<{ m: string | null }>(
      'SELECT MIN(occurred_on) AS m FROM transactions WHERE deleted_at IS NULL'
    );
    return row?.m ? row.m.slice(0, 7) : null;
  }, [conn, versionKey]);
}

/**
 * Queries pending (upcoming) transactions (raw rows).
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

/**
 * Queries pending (upcoming) transactions mapped into domain `Transaction` models.
 */
export function useUpcomingTransactionsMapped(
  db?: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): Transaction[] {
  const versionKey = useTableVersion(notifier, ['accounts', 'transactions']);
  const conn = db ?? getDatabaseOrThrow();

  return useMemo(() => {
    const accRows = conn.getAllSync<Pick<AccountRow, 'id' | 'kind'>>(
      'SELECT id, kind FROM accounts'
    );
    const accMap = new Map<string, AccountRow['kind']>();
    for (const a of accRows) {
      accMap.set(a.id, a.kind);
    }
    const txs = conn.getAllSync<TransactionRow>(
      "SELECT * FROM transactions WHERE deleted_at IS NULL AND status = 'pending'"
    );
    return computeUpcomingTransactions(txs).map((row) =>
      mapTransactionRow(row, accMap)
    );
  }, [conn, versionKey]);
}
