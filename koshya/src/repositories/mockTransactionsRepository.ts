// Replaced by the SQLite repository in Stage 10 (methods become async then).
// Persistence arrives with the SQLite stage; data currently lives in-memory only.

import { TransactionsRepository } from './transactionsRepository';
import { Account, Category, Transaction, NewTransaction } from '../domain/types';
import {
  getMockAccounts,
  getMockCategories,
  getMockTransactionsByMonth,
  getEarliestMonthKey,
} from '../mocks/spending';
import { uuid } from '../utils/uuid';
import { addMonths, monthKeyOf, todayLocal, compareMonthKeys } from '../utils/dates';

export class MockTransactionsRepository implements TransactionsRepository {
  private _version = 0;
  private _listeners = new Set<() => void>();
  private _categories: Category[] = [...getMockCategories()];
  private _accounts: Account[] = [...getMockAccounts()];
  private _transactions: Transaction[] = [];
  private _initialized = false;

  constructor() {
    this._ensureInitialized();
  }

  private _ensureInitialized() {
    if (this._initialized) return;
    this._initialized = true;
    const currentMonthKey = monthKeyOf(todayLocal());
    // Seed transactions from 0 down to -6 months
    for (let i = 0; i >= -6; i--) {
      const mKey = addMonths(currentMonthKey, i);
      const txs = getMockTransactionsByMonth(mKey);
      for (const tx of txs) {
        this._transactions.push({
          ...tx,
          deletedAt: tx.deletedAt ?? null,
        });
      }
    }
  }

  private _notify() {
    this._version++;
    for (const listener of this._listeners) {
      try {
        listener();
      } catch (err) {
        console.warn('[MockTransactionsRepository] listener error:', err);
      }
    }
  }

  getVersion(): number {
    return this._version;
  }

  subscribe(listener: () => void): () => void {
    this._listeners.add(listener);
    return () => {
      this._listeners.delete(listener);
    };
  }

  categories(): Category[] {
    return [...this._categories];
  }

  accounts(): Account[] {
    return [...this._accounts];
  }

  listByMonth(monthKey: string): Transaction[] {
    this._ensureInitialized();
    return this._transactions
      .filter((tx) => tx.occurredOn.startsWith(monthKey) && tx.deletedAt === null)
      .sort((a, b) => {
        const dateCmp = b.occurredOn.localeCompare(a.occurredOn);
        if (dateCmp !== 0) return dateCmp;
        return (b.updatedAt ?? '').localeCompare(a.updatedAt ?? '');
      });
  }

  earliestMonthKey(): string | null {
    this._ensureInitialized();
    const active = this._transactions.filter((tx) => tx.deletedAt === null);
    if (active.length === 0) {
      return getEarliestMonthKey();
    }
    let earliest = active[0].occurredOn.slice(0, 7);
    for (const tx of active) {
      const m = tx.occurredOn.slice(0, 7);
      if (compareMonthKeys(m, earliest) < 0) {
        earliest = m;
      }
    }
    const mockEarliest = getEarliestMonthKey();
    return compareMonthKeys(earliest, mockEarliest) < 0 ? earliest : mockEarliest;
  }

  create(input: NewTransaction): Transaction {
    this._ensureInitialized();
    const now = new Date().toISOString();
    const tx: Transaction = {
      ...input,
      id: uuid(),
      deletedAt: null,
      updatedAt: now,
    };
    this._transactions.push(tx);
    this._notify();
    return tx;
  }

  update(id: string, patch: Partial<NewTransaction>): Transaction | null {
    this._ensureInitialized();
    const index = this._transactions.findIndex((t) => t.id === id);
    if (index === -1) return null;
    const current = this._transactions[index];
    const now = new Date().toISOString();
    const updated: Transaction = {
      ...current,
      ...patch,
      updatedAt: now,
    };
    this._transactions[index] = updated;
    this._notify();
    return updated;
  }

  remove(id: string): Transaction | null {
    this._ensureInitialized();
    const index = this._transactions.findIndex((t) => t.id === id);
    if (index === -1) return null;
    const current = this._transactions[index];
    if (current.deletedAt !== null) return null;
    const now = new Date().toISOString();
    const deleted: Transaction = {
      ...current,
      deletedAt: now,
      updatedAt: now,
    };
    this._transactions[index] = deleted;
    this._notify();
    return deleted;
  }

  restore(id: string): Transaction | null {
    this._ensureInitialized();
    const index = this._transactions.findIndex((t) => t.id === id);
    if (index === -1) return null;
    const current = this._transactions[index];
    if (current.deletedAt === null) return current;
    const now = new Date().toISOString();
    const restored: Transaction = {
      ...current,
      deletedAt: null,
      updatedAt: now,
    };
    this._transactions[index] = restored;
    this._notify();
    return restored;
  }

  ensureCategory(name: string): Category {
    const trimmed = name.trim().replace(/\s+/g, ' ');
    const titleCased = trimmed
      .split(' ')
      .map((w) => w.charAt(0).toUpperCase() + w.slice(1).toLowerCase())
      .join(' ');

    const existing = this._categories.find(
      (c) => c.name.toLowerCase() === titleCased.toLowerCase()
    );
    if (existing) {
      return existing;
    }

    // Refuse to create more than 14 categories in total (return Others fallback instead)
    if (this._categories.length >= 14) {
      const others = this._categories.find(
        (c) => c.name.toLowerCase() === 'others'
      );
      if (others) return others;
      return { id: 'cat-others', name: 'Others', colorIndex: 0 };
    }

    const newCat: Category = {
      id: `cat-${uuid()}`,
      name: titleCased,
      colorIndex: this._categories.length % 8,
    };
    this._categories.push(newCat);
    this._notify();
    return newCat;
  }
}

export const mockTransactionsRepository = new MockTransactionsRepository();
