import { Account, Category, Transaction, NewTransaction } from '../domain/types';

export interface MonthAggregateSummary {
  monthKey: string;
  expenseTotalMinor: number;
  refundTotalMinor: number;
  netSpentMinor: number;
  incomeTotalMinor: number;
  netCashFlowMinor: number;
}

export interface TransactionsRepository {
  categories(): Category[];
  accounts(): Account[];
  listByMonth(monthKey: string): Transaction[];
  listFirstPageByMonth?(monthKey: string, limit?: number): Transaction[];
  getMonthAggregates?(monthKey: string): MonthAggregateSummary;
  earliestMonthKey(): string | null;
  create(input: NewTransaction): Transaction;
  update(id: string, patch: Partial<NewTransaction>): Transaction | null;
  remove(id: string): Transaction | null; // soft delete (sets deletedAt)
  restore(id: string): Transaction | null; // undo a soft delete
  ensureCategory(name: string): Category; // find case-insensitively or create
  ensureAccount?(kind: Account['kind'], defaultName: string): Account;
  subscribe(listener: () => void): () => void;
  getVersion(): number; // increments on any committed transaction
}
