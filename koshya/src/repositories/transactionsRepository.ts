import { Account, Category, Transaction } from '../domain/types';

export interface TransactionsRepository {
  categories(): Category[];
  accounts(): Account[];
  listByMonth(monthKey: string): Transaction[];
  earliestMonthKey(): string | null;
}
