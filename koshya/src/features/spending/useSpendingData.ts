import { useMemo, useSyncExternalStore } from 'react';
import { Account, Category, Transaction } from '../../domain/types';
import { TransactionsRepository } from '../../repositories/transactionsRepository';
import { getTransactionsRepository } from '../../db/databaseService';
import { spentTotal } from '../../domain/spending';
import { addMonths } from '../../utils/dates';

export interface SpendingDataResult {
  status: 'ready';
  transactions: Transaction[];
  categories: Category[];
  accounts: Account[];
  allAccounts: Account[];
  refundedByExpenseId: Record<string, number>;
  previousMonthTotal: number;
  earliestMonthKey: string | null;
}

const spendingDataCacheByRepo = new WeakMap<
  TransactionsRepository,
  Map<string, SpendingDataResult>
>();

export function useSpendingData(
  monthKey: string,
  repository?: TransactionsRepository
): SpendingDataResult {
  const repo = repository ?? getTransactionsRepository();

  const version = useSyncExternalStore(
    (onStoreChange) => repo.subscribe(onStoreChange),
    () => repo.getVersion(),
    () => repo.getVersion()
  );

  return useMemo(() => {
    let repoCache = spendingDataCacheByRepo.get(repo);
    if (!repoCache) {
      repoCache = new Map<string, SpendingDataResult>();
      spendingDataCacheByRepo.set(repo, repoCache);
    }

    const cacheKey = `${monthKey}:${version}`;
    const cached = repoCache.get(cacheKey);
    if (cached) {
      return cached;
    }

    const transactions = repo.listByMonth(monthKey);
    const categories = repo.categories();
    const accounts = repo.accounts();
    const allAccounts = repo.accounts({ includeArchived: true });
    const refundedByExpenseId = repo.refundedTotalsByExpense?.() ?? {};
    const prevMonthKey = addMonths(monthKey, -1);
    const previousMonthTotal = repo.getMonthAggregates
      ? Math.max(0, repo.getMonthAggregates(prevMonthKey).netSpentMinor)
      : spentTotal(repo.listByMonth(prevMonthKey));
    const earliestMonthKey = repo.earliestMonthKey();

    const result: SpendingDataResult = {
      status: 'ready' as const,
      transactions,
      categories,
      accounts,
      allAccounts,
      refundedByExpenseId,
      previousMonthTotal,
      earliestMonthKey,
    };
    repoCache.set(cacheKey, result);
    return result;
  }, [monthKey, version, repo]);
}
