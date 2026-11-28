import { useMemo } from 'react';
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

export function useSpendingData(
  monthKey: string,
  repository: TransactionsRepository = mockTransactionsRepository
): SpendingDataResult {
  return useMemo(() => {
    const transactions = repository.listByMonth(monthKey);
    const categories = repository.categories();
    const prevMonthKey = addMonths(monthKey, -1);
    const prevTransactions = repository.listByMonth(prevMonthKey);
    const previousMonthTotal = spentTotal(prevTransactions);
    const earliestMonthKey = repository.earliestMonthKey();

    return {
      status: 'ready' as const,
      transactions,
      categories,
      previousMonthTotal,
      earliestMonthKey,
    };
  }, [monthKey, repository]);
}
