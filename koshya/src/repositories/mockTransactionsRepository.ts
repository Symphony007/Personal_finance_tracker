// Replaced by the SQLite repository in Stage 10 (methods become async then)

import { TransactionsRepository } from './transactionsRepository';
import { Account, Category, Transaction } from '../domain/types';
import {
  getMockAccounts,
  getMockCategories,
  getMockTransactionsByMonth,
  getEarliestMonthKey,
} from '../mocks/spending';

export class MockTransactionsRepository implements TransactionsRepository {
  categories(): Category[] {
    return getMockCategories();
  }

  accounts(): Account[] {
    return getMockAccounts();
  }

  listByMonth(monthKey: string): Transaction[] {
    return getMockTransactionsByMonth(monthKey);
  }

  earliestMonthKey(): string | null {
    return getEarliestMonthKey();
  }
}

export const mockTransactionsRepository = new MockTransactionsRepository();
