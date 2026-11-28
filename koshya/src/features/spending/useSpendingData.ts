import { useMemo, useSyncExternalStore } from 'react';
import { Transaction, Category } from '../../domain/types';
import { TransactionsRepository } from '../../repositories/transactionsRepository';
import { mockTransactionsRepository } from '../../repositories/mockTransactionsRepository';
import { spentTotal } from '../../domain/spending';
import { addMonths } from '../../utils/dates';

export interface SpendingDataResult {
  status: 'ready';
  transactions: Transaction[];
  categories: Category[];
  previousMonthTotal: number;
  earliestMonthKey: string | null;
}

const spendingDataCache = new Map<string, SpendingDataResult>();

export function useSpendingData(
  monthKey: string,
  repository: TransactionsRepository = mockTransactionsRepository
): SpendingDataResult {
  const version = useSyncExternalStore(
    (onStoreChange) => repository.subscribe(onStoreChange),
    () => repository.getVersion()
  );

  return useMemo(() => {
    const cacheKey = `${monthKey}:${version}`;
    const cached = spendingDataCache.get(cacheKey);
    if (cached) {
      return cached;
    }

    const transactions = repository.listByMonth(monthKey);
    const categories = repository.categories();
    const prevMonthKey = addMonths(monthKey, -1);
    const prevTransactions = repository.listByMonth(prevMonthKey);
    const previousMonthTotal = spentTotal(prevTransactions);
    const earliestMonthKey = repository.earliestMonthKey();

    const result: SpendingDataResult = {
      status: 'ready' as const,
      transactions,
      categories,
      previousMonthTotal,
      earliestMonthKey,
    };
    spendingDataCache.set(cacheKey, result);
    return result;
  }, [monthKey, version, repository]);
}
