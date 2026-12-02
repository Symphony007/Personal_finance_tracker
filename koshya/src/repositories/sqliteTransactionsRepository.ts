import {
  AccountRow,
  CategoryRow,
  SqlDatabase,
  TransactionRow,
} from '../db/types';
import { ChangeNotifier, defaultChangeNotifier } from '../db/changeNotifier';
import {
  Account,
  AccountKind,
  Category,
  Currency,
  Method,
  NewTransaction,
  Transaction,
} from '../domain/types';
import { ensureAccountByKindInTx } from '../db/seed';
import { runInTransaction } from '../db/unitOfWork';
import { monthDateBounds } from '../domain/accounting';
import {
  addExpense,
  addIncome,
  addRefund,
  addTransfer,
  archiveAccount as archiveAccountUseCase,
  createAccount as createAccountUseCase,
  deleteTransaction,
  editTransaction,
  ensureCategory as ensureCategoryUseCase,
  markTransactionPosted,
  renameAccount as renameAccountUseCase,
  restoreTransaction,
  unarchiveAccount as unarchiveAccountUseCase,
} from '../domain/useCases';
import {
  MonthAggregateSummary,
  TransactionsRepository,
} from './transactionsRepository';

function mapAccountRow(row: AccountRow): Account {
  return {
    id: row.id,
    name: row.name,
    kind: row.kind,
    currency: (row.currency === 'USD' ? 'USD' : 'INR') as Currency,
    openingMinor: row.opening_minor,
    archived: row.archived === 1,
    sortOrder: row.sort_order,
    rev: row.rev,
  };
}

function mapCategoryRow(row: CategoryRow): Category {
  return {
    id: row.id,
    name: row.name,
    colorIndex: Math.abs(row.sort_order) % 8,
    kind: row.kind,
    isSystem: row.is_system === 1,
    sortOrder: row.sort_order,
    rev: row.rev,
  };
}

export function mapTransactionRow(
  row: TransactionRow,
  accountKindById: Map<string, AccountRow['kind']>
): Transaction {
  const accKind = accountKindById.get(row.account_id);
  const method: Method = accKind === 'cash' ? 'cash' : 'upi';

  return {
    id: row.id,
    type: row.kind,
    status: row.status,
    amountMinor: row.amount_minor,
    currency: (row.currency === 'USD' ? 'USD' : 'INR') as Currency,
    occurredOn: row.occurred_on,
    accountId: row.account_id,
    toAccountId: row.to_account_id ?? undefined,
    toAmountMinor: row.to_amount_minor,
    fxRate: row.fx_rate,
    categoryId: row.category_id,
    refundOfId: row.refund_of_id,
    recurringId: row.recurring_id,
    note: row.note,
    method,
    categorySource: row.category_source,
    pendingCategorisation: row.pending_categorisation === 1,
    isDemo: row.is_demo === 1,
    rev: row.rev,
    createdAt: row.created_at,
    updatedAt: new Date(row.updated_at).toISOString(),
    deletedAt: row.deleted_at !== null ? new Date(row.deleted_at).toISOString() : null,
  };
}

export class SqliteTransactionsRepository implements TransactionsRepository {
  private readonly db: SqlDatabase;
  readonly notifier: ChangeNotifier;

  constructor(db: SqlDatabase, notifier: ChangeNotifier = defaultChangeNotifier) {
    this.db = db;
    this.notifier = notifier;
  }

  private getAccountKindMap(): Map<string, AccountRow['kind']> {
    const rows = this.db.getAllSync<Pick<AccountRow, 'id' | 'kind'>>(
      'SELECT id, kind FROM accounts'
    );
    const map = new Map<string, AccountRow['kind']>();
    for (const r of rows) {
      map.set(r.id, r.kind);
    }
    return map;
  }

  categories(): Category[] {
    const rows = this.db.getAllSync<CategoryRow>(
      `SELECT * FROM categories
       WHERE deleted_at IS NULL
       ORDER BY sort_order ASC, created_at ASC`
    );
    return rows.map(mapCategoryRow);
  }

  accounts(options?: { includeArchived?: boolean }): Account[] {
    const includeArchived = options?.includeArchived ?? false;
    const rows = this.db.getAllSync<AccountRow>(
      includeArchived
        ? `SELECT * FROM accounts
           WHERE deleted_at IS NULL
           ORDER BY archived ASC, sort_order ASC, created_at ASC`
        : `SELECT * FROM accounts
           WHERE deleted_at IS NULL AND archived = 0
           ORDER BY sort_order ASC, created_at ASC`
    );
    return rows.map(mapAccountRow);
  }

  refundedTotalsByExpense(): Record<string, number> {
    const rows = this.db.getAllSync<{ expense_id: string; total_minor: number }>(
      `SELECT refund_of_id AS expense_id, COALESCE(SUM(amount_minor), 0) AS total_minor
       FROM transactions
       WHERE deleted_at IS NULL
         AND kind = 'refund'
         AND refund_of_id IS NOT NULL
       GROUP BY refund_of_id`
    );
    const out: Record<string, number> = {};
    for (const r of rows) {
      out[r.expense_id] = r.total_minor;
    }
    return out;
  }

  rawAccounts(): AccountRow[] {
    return this.db.getAllSync<AccountRow>(
      'SELECT * FROM accounts WHERE deleted_at IS NULL ORDER BY sort_order ASC, created_at ASC'
    );
  }

  rawCategories(): CategoryRow[] {
    return this.db.getAllSync<CategoryRow>(
      'SELECT * FROM categories WHERE deleted_at IS NULL ORDER BY sort_order ASC, created_at ASC'
    );
  }

  rawTransactions(): TransactionRow[] {
    return this.db.getAllSync<TransactionRow>(
      'SELECT * FROM transactions WHERE deleted_at IS NULL ORDER BY occurred_on DESC, id DESC'
    );
  }

  listByMonth(monthKey: string): Transaction[] {
    const { startInclusive, endExclusive } = monthDateBounds(monthKey);
    const rows = this.db.getAllSync<TransactionRow>(
      `SELECT * FROM transactions
       WHERE deleted_at IS NULL
         AND occurred_on >= ?
         AND occurred_on < ?
       ORDER BY occurred_on DESC, updated_at DESC, id DESC`,
      [startInclusive, endExclusive]
    );
    const accMap = this.getAccountKindMap();
    return rows.map((r) => mapTransactionRow(r, accMap));
  }

  listFirstPageByMonth(monthKey: string, limit = 50): Transaction[] {
    const { startInclusive, endExclusive } = monthDateBounds(monthKey);
    const rows = this.db.getAllSync<TransactionRow>(
      `SELECT * FROM transactions
       WHERE deleted_at IS NULL
         AND occurred_on >= ?
         AND occurred_on < ?
       ORDER BY occurred_on DESC, id ASC
       LIMIT ?`,
      [startInclusive, endExclusive, limit]
    );
    const accMap = this.getAccountKindMap();
    return rows.map((r) => mapTransactionRow(r, accMap));
  }

  getMonthAggregates(monthKey: string): MonthAggregateSummary {
    const { startInclusive, endExclusive } = monthDateBounds(monthKey);
    const rows = this.db.getAllSync<{ kind: string; total_minor: number }>(
      `SELECT kind, COALESCE(SUM(amount_minor), 0) AS total_minor
       FROM transactions
       WHERE deleted_at IS NULL
         AND status = 'posted'
         AND occurred_on >= ?
         AND occurred_on < ?
       GROUP BY kind`,
      [startInclusive, endExclusive]
    );

    let expenseTotalMinor = 0;
    let refundTotalMinor = 0;
    let incomeTotalMinor = 0;

    for (const r of rows) {
      if (r.kind === 'expense') expenseTotalMinor = r.total_minor;
      else if (r.kind === 'refund') refundTotalMinor = r.total_minor;
      else if (r.kind === 'income') incomeTotalMinor = r.total_minor;
    }

    const netSpentMinor = expenseTotalMinor - refundTotalMinor;
    return {
      monthKey,
      expenseTotalMinor,
      refundTotalMinor,
      netSpentMinor,
      incomeTotalMinor,
      netCashFlowMinor: incomeTotalMinor - netSpentMinor,
    };
  }

  earliestMonthKey(): string | null {
    const row = this.db.getFirstSync<{ min_date: string | null }>(
      'SELECT MIN(occurred_on) AS min_date FROM transactions WHERE deleted_at IS NULL'
    );
    if (!row?.min_date) return null;
    return row.min_date.slice(0, 7);
  }

  create(input: NewTransaction): Transaction {
    let saved: TransactionRow;
    switch (input.type) {
      case 'expense':
        saved = addExpense(
          this.db,
          {
            accountId: input.accountId,
            amountMinor: input.amountMinor,
            currency: input.currency,
            occurredOn: input.occurredOn,
            status: input.status,
            categoryId: input.categoryId,
            note: input.note,
            categorySource: input.categorySource,
            pendingCategorisation: input.pendingCategorisation,
            isDemo: input.isDemo,
          },
          this.notifier
        );
        break;
      case 'income':
        saved = addIncome(
          this.db,
          {
            accountId: input.accountId,
            amountMinor: input.amountMinor,
            currency: input.currency,
            occurredOn: input.occurredOn,
            status: input.status,
            categoryId: input.categoryId,
            note: input.note,
            categorySource: input.categorySource,
            pendingCategorisation: input.pendingCategorisation,
            isDemo: input.isDemo,
          },
          this.notifier
        );
        break;
      case 'transfer':
        saved = addTransfer(
          this.db,
          {
            accountId: input.accountId,
            toAccountId: input.toAccountId ?? '',
            amountMinor: input.amountMinor,
            currency: input.currency,
            toAmountMinor: input.toAmountMinor,
            fxRate: input.fxRate,
            occurredOn: input.occurredOn,
            status: input.status,
            note: input.note,
            categorySource: input.categorySource,
            isDemo: input.isDemo,
          },
          this.notifier
        );
        break;
      case 'refund':
        saved = addRefund(
          this.db,
          {
            accountId: input.accountId,
            amountMinor: input.amountMinor,
            currency: input.currency,
            occurredOn: input.occurredOn,
            status: input.status,
            refundOfId: input.refundOfId,
            categoryId: input.categoryId,
            note: input.note,
            categorySource: input.categorySource,
            isDemo: input.isDemo,
          },
          this.notifier
        );
        break;
    }

    return mapTransactionRow(saved, this.getAccountKindMap());
  }

  update(id: string, patch: Partial<NewTransaction>): Transaction | null {
    const updated = editTransaction(
      this.db,
      id,
      {
        kind: patch.type,
        status: patch.status,
        accountId: patch.accountId,
        toAccountId: patch.toAccountId,
        amountMinor: patch.amountMinor,
        currency: patch.currency,
        toAmountMinor: patch.toAmountMinor,
        fxRate: patch.fxRate,
        categoryId: patch.categoryId,
        refundOfId: patch.refundOfId,
        occurredOn: patch.occurredOn,
        note: patch.note,
        categorySource: patch.categorySource,
        pendingCategorisation: patch.pendingCategorisation,
      },
      this.notifier
    );
    if (!updated) return null;
    return mapTransactionRow(updated, this.getAccountKindMap());
  }

  remove(id: string): Transaction | null {
    const deleted = deleteTransaction(this.db, id, this.notifier);
    if (!deleted) return null;
    return mapTransactionRow(deleted, this.getAccountKindMap());
  }

  restore(id: string): Transaction | null {
    const restored = restoreTransaction(this.db, id, this.notifier);
    if (!restored) return null;
    return mapTransactionRow(restored, this.getAccountKindMap());
  }

  markPosted(id: string): Transaction | null {
    const updated = markTransactionPosted(this.db, id, this.notifier);
    if (!updated) return null;
    return mapTransactionRow(updated, this.getAccountKindMap());
  }

  ensureCategory(name: string): Category {
    const row = ensureCategoryUseCase(this.db, name, 'expense', this.notifier);
    return mapCategoryRow(row);
  }

  ensureAccount(kind: AccountKind, defaultName: string): Account {
    const row = runInTransaction(
      this.db,
      (ctx) =>
        ensureAccountByKindInTx(
          ctx,
          kind,
          defaultName,
          0,
          kind === 'cash' ? 1 : 0
        ),
      this.notifier
    );
    return mapAccountRow(row);
  }

  createAccount(input: {
    name: string;
    kind: AccountKind;
    openingMinor?: number;
    currency?: Currency;
  }): Account {
    const existingCount =
      this.db.getFirstSync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM accounts WHERE deleted_at IS NULL'
      )?.c ?? 0;
    const row = createAccountUseCase(
      this.db,
      {
        name: input.name,
        kind: input.kind,
        currency: input.currency ?? 'INR',
        openingMinor: input.openingMinor ?? 0,
        sortOrder: existingCount + 1,
      },
      this.notifier
    );
    return mapAccountRow(row);
  }

  renameAccount(id: string, name: string): Account | null {
    const row = renameAccountUseCase(this.db, id, name, this.notifier);
    return row ? mapAccountRow(row) : null;
  }

  archiveAccount(id: string): Account | null {
    const row = archiveAccountUseCase(this.db, id, this.notifier);
    return row ? mapAccountRow(row) : null;
  }

  unarchiveAccount(id: string): Account | null {
    const row = unarchiveAccountUseCase(this.db, id, this.notifier);
    return row ? mapAccountRow(row) : null;
  }

  subscribe(listener: () => void): () => void {
    return this.notifier.subscribe(() => listener());
  }

  subscribeTables(tables: readonly string[], listener: () => void): () => void {
    return this.notifier.subscribeTables(tables, () => listener());
  }

  getVersion(): number {
    return this.notifier.getVersion();
  }

  getTablesSnapshot(tables: readonly string[]): string {
    return this.notifier.getTablesSnapshot(tables);
  }
}
