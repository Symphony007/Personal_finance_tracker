import { Account, Category, Transaction, NewTransaction } from '../domain/types';

export interface TransactionsRepository {
  // existing
  categories(): Category[];
  accounts(): Account[];
  listByMonth(monthKey: string): Transaction[];
  earliestMonthKey(): string | null;
  // new
  create(input: NewTransaction): Transaction;
  update(id: string, patch: Partial<NewTransaction>): Transaction | null;
  remove(id: string): Transaction | null; // soft delete (sets deletedAt), returns the removed entry
  restore(id: string): Transaction | null; // undo a delete
  ensureCategory(name: string): Category; // find case-insensitively or create
  subscribe(listener: () => void): () => void;
  getVersion(): number; // increments on any change
}
