import {
  CategoryRow,
  CategorySource,
  SqlDatabase,
  TransactionKind,
  TransactionRow,
  TransactionStatus,
  ValidationError,
  AccountKind,
  AccountRow,
} from '../db/types';
import { ChangeNotifier, defaultChangeNotifier } from '../db/changeNotifier';
import { runInTransaction } from '../db/unitOfWork';
import { isValidIsoDate } from './accounting';
import { isPositiveDecimalString } from '../utils/decimal';
import { uuid } from '../utils/uuid';

export interface BaseTxInput {
  id?: string;
  accountId: string;
  amountMinor: number;
  currency?: string;
  occurredOn: string;
  status?: TransactionStatus;
  note?: string | null;
  categorySource?: CategorySource;
  pendingCategorisation?: boolean;
  isDemo?: boolean;
}

export interface AddExpenseInput extends BaseTxInput {
  categoryId?: string | null;
}

export interface AddIncomeInput extends BaseTxInput {
  categoryId?: string | null;
}

export interface AddTransferInput extends BaseTxInput {
  toAccountId: string;
  toAmountMinor?: number | null;
  fxRate?: string | null;
}

export interface AddRefundInput extends BaseTxInput {
  refundOfId?: string | null;
  categoryId?: string | null;
}

export interface EditTransactionPatch {
  kind?: TransactionKind;
  status?: TransactionStatus;
  accountId?: string;
  toAccountId?: string | null;
  amountMinor?: number;
  currency?: string;
  toAmountMinor?: number | null;
  fxRate?: string | null;
  categoryId?: string | null;
  refundOfId?: string | null;
  occurredOn?: string;
  note?: string | null;
  categorySource?: CategorySource;
  pendingCategorisation?: boolean;
}

function assertPositiveInt(value: number, fieldName: string): void {
  if (!Number.isSafeInteger(value) || value <= 0) {
    throw new ValidationError([`${fieldName} must be a positive integer in minor units.`]);
  }
}

function assertValidDate(occurredOn: string): void {
  if (!isValidIsoDate(occurredOn)) {
    throw new ValidationError([`Invalid occurredOn date "${occurredOn}". Expected YYYY-MM-DD.`]);
  }
}

function sanitizeNote(note: string | null | undefined): string | null {
  if (note === null || note === undefined) return null;
  const trimmed = note.trim();
  if (trimmed.length === 0) return null;
  if (trimmed.length > 500) {
    throw new ValidationError(['note must be 500 characters or fewer.']);
  }
  return trimmed;
}

function assertCurrency(currency: string): void {
  if (typeof currency !== 'string' || currency.length !== 3) {
    throw new ValidationError([`Invalid 3-letter currency "${currency}".`]);
  }
}

function assertAccountExists(
  db: SqlDatabase,
  accountId: string,
  label = 'Account'
): void {
  const row = db.getFirstSync<Pick<AccountRow, 'id'>>(
    'SELECT id FROM accounts WHERE id = ? AND deleted_at IS NULL',
    [accountId]
  );
  if (!row) {
    throw new ValidationError([`${label} does not exist.`]);
  }
}

function assertRefundValid(
  db: SqlDatabase,
  refundOfId: string,
  amountMinor: number,
  excludeTxId = ''
): TransactionRow {
  const orig = db.getFirstSync<TransactionRow>(
    'SELECT * FROM transactions WHERE id = ? AND deleted_at IS NULL',
    [refundOfId]
  );
  if (!orig) {
    throw new ValidationError([`Referenced transaction "${refundOfId}" does not exist.`]);
  }
  if (orig.kind !== 'expense') {
    throw new ValidationError(['Refund must reference an expense transaction.']);
  }

  const refundedRow = db.getFirstSync<{ total: number }>(
    `SELECT COALESCE(SUM(amount_minor), 0) AS total
     FROM transactions
     WHERE deleted_at IS NULL
       AND kind = 'refund'
       AND refund_of_id = ?
       AND id <> ?`,
    [refundOfId, excludeTxId]
  );
  const alreadyRefunded = refundedRow?.total ?? 0;
  if (alreadyRefunded + amountMinor > orig.amount_minor) {
    throw new ValidationError([
      'Refund total cannot exceed the original expense amount.',
    ]);
  }
  return orig;
}

function insertTransactionInTx(
  ctx: Parameters<Parameters<typeof runInTransaction>[1]>[0],
  params: {
    id?: string;
    kind: TransactionKind;
    status: TransactionStatus;
    accountId: string;
    toAccountId: string | null;
    amountMinor: number;
    currency: string;
    toAmountMinor: number | null;
    fxRate: string | null;
    categoryId: string | null;
    refundOfId: string | null;
    occurredOn: string;
    note: string | null;
    categorySource: CategorySource;
    pendingCategorisation: boolean;
    isDemo: boolean;
  }
): TransactionRow {
  assertPositiveInt(params.amountMinor, 'amountMinor');
  assertValidDate(params.occurredOn);
  assertCurrency(params.currency);
  assertAccountExists(ctx.db, params.accountId, params.kind === 'transfer' ? 'From account' : 'Account');

  if (params.kind === 'transfer') {
    if (!params.toAccountId) {
      throw new ValidationError(['Transfer requires toAccountId.']);
    }
    assertAccountExists(ctx.db, params.toAccountId, 'To account');
    if (params.toAccountId === params.accountId) {
      throw new ValidationError(['Cannot transfer to the same account.']);
    }
    if (params.categoryId !== null) {
      throw new ValidationError(['Transfers cannot carry a categoryId.']);
    }
    if (params.toAmountMinor !== null) {
      assertPositiveInt(params.toAmountMinor, 'toAmountMinor');
    }
    if (params.fxRate !== null && !isPositiveDecimalString(params.fxRate)) {
      throw new ValidationError([`Invalid fxRate "${params.fxRate}".`]);
    }
  } else {
    if (params.toAccountId !== null) {
      throw new ValidationError([`${params.kind} cannot have toAccountId.`]);
    }
    if (params.toAmountMinor !== null) {
      throw new ValidationError([`${params.kind} cannot have toAmountMinor.`]);
    }
  }

  if (params.kind !== 'refund' && params.refundOfId !== null) {
    throw new ValidationError([`${params.kind} cannot have refundOfId.`]);
  }

  if (params.kind === 'refund' && params.refundOfId !== null) {
    assertRefundValid(ctx.db, params.refundOfId, params.amountMinor);
  }

  const row: TransactionRow = {
    id: params.id ?? uuid(),
    kind: params.kind,
    status: params.status,
    account_id: params.accountId,
    to_account_id: params.toAccountId,
    amount_minor: params.amountMinor,
    currency: params.currency,
    to_amount_minor: params.toAmountMinor,
    fx_rate: params.fxRate,
    category_id: params.categoryId,
    refund_of_id: params.refundOfId,
    recurring_id: null,
    occurred_on: params.occurredOn,
    note: sanitizeNote(params.note),
    category_source: params.categorySource,
    pending_categorisation: params.pendingCategorisation ? 1 : 0,
    is_demo: params.isDemo ? 1 : 0,
    rev: 1,
    created_at: ctx.now,
    updated_at: ctx.now,
    deleted_at: null,
  };

  ctx.runSql(
    `INSERT INTO transactions (
      id, kind, status, account_id, to_account_id, amount_minor, currency,
      to_amount_minor, fx_rate, category_id, refund_of_id, recurring_id,
      occurred_on, note, category_source, pending_categorisation, is_demo,
      rev, created_at, updated_at, deleted_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      row.id,
      row.kind,
      row.status,
      row.account_id,
      row.to_account_id,
      row.amount_minor,
      row.currency,
      row.to_amount_minor,
      row.fx_rate,
      row.category_id,
      row.refund_of_id,
      row.recurring_id,
      row.occurred_on,
      row.note,
      row.category_source,
      row.pending_categorisation,
      row.is_demo,
      row.rev,
      row.created_at,
      row.updated_at,
      row.deleted_at,
    ],
    ['transactions']
  );

  ctx.recordTransactionChange({
    action: 'create',
    row,
    baseRev: 0,
  });

  return row;
}

export function addExpense(
  db: SqlDatabase,
  input: AddExpenseInput,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow {
  return runInTransaction(
    db,
    (ctx) =>
      insertTransactionInTx(ctx, {
        id: input.id,
        kind: 'expense',
        status: input.status ?? 'posted',
        accountId: input.accountId,
        toAccountId: null,
        amountMinor: input.amountMinor,
        currency: input.currency ?? 'INR',
        toAmountMinor: null,
        fxRate: null,
        categoryId: input.categoryId ?? null,
        refundOfId: null,
        occurredOn: input.occurredOn,
        note: input.note ?? null,
        categorySource: input.categorySource ?? 'user',
        pendingCategorisation: input.pendingCategorisation ?? false,
        isDemo: input.isDemo ?? false,
      }),
    notifier
  );
}

export function addIncome(
  db: SqlDatabase,
  input: AddIncomeInput,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow {
  return runInTransaction(
    db,
    (ctx) =>
      insertTransactionInTx(ctx, {
        id: input.id,
        kind: 'income',
        status: input.status ?? 'posted',
        accountId: input.accountId,
        toAccountId: null,
        amountMinor: input.amountMinor,
        currency: input.currency ?? 'INR',
        toAmountMinor: null,
        fxRate: null,
        categoryId: input.categoryId ?? null,
        refundOfId: null,
        occurredOn: input.occurredOn,
        note: input.note ?? null,
        categorySource: input.categorySource ?? 'user',
        pendingCategorisation: input.pendingCategorisation ?? false,
        isDemo: input.isDemo ?? false,
      }),
    notifier
  );
}

export function addTransfer(
  db: SqlDatabase,
  input: AddTransferInput,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow {
  return runInTransaction(
    db,
    (ctx) =>
      insertTransactionInTx(ctx, {
        id: input.id,
        kind: 'transfer',
        status: input.status ?? 'posted',
        accountId: input.accountId,
        toAccountId: input.toAccountId,
        amountMinor: input.amountMinor,
        currency: input.currency ?? 'INR',
        toAmountMinor: input.toAmountMinor ?? null,
        fxRate: input.fxRate ?? null,
        categoryId: null,
        refundOfId: null,
        occurredOn: input.occurredOn,
        note: input.note ?? null,
        categorySource: input.categorySource ?? 'default',
        pendingCategorisation: false,
        isDemo: input.isDemo ?? false,
      }),
    notifier
  );
}

export function addRefund(
  db: SqlDatabase,
  input: AddRefundInput,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow {
  return runInTransaction(
    db,
    (ctx) => {
      let inheritedCategoryId = input.categoryId ?? null;
      if (input.refundOfId && inheritedCategoryId === null) {
        const orig = ctx.db.getFirstSync<TransactionRow>(
          'SELECT * FROM transactions WHERE id = ? AND deleted_at IS NULL',
          [input.refundOfId]
        );
        if (orig) {
          inheritedCategoryId = orig.category_id ?? null;
        }
      }

      return insertTransactionInTx(ctx, {
        id: input.id,
        kind: 'refund',
        status: input.status ?? 'posted',
        accountId: input.accountId,
        toAccountId: null,
        amountMinor: input.amountMinor,
        currency: input.currency ?? 'INR',
        toAmountMinor: null,
        fxRate: null,
        categoryId: inheritedCategoryId,
        refundOfId: input.refundOfId ?? null,
        occurredOn: input.occurredOn,
        note: input.note ?? null,
        categorySource: input.categorySource ?? 'user',
        pendingCategorisation: false,
        isDemo: input.isDemo ?? false,
      });
    },
    notifier
  );
}

export function editTransaction(
  db: SqlDatabase,
  id: string,
  patch: EditTransactionPatch,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow | null {
  return runInTransaction(
    db,
    (ctx) => {
      const current = ctx.db.getFirstSync<TransactionRow>(
        'SELECT * FROM transactions WHERE id = ?',
        [id]
      );
      if (!current) {
        return null;
      }

      const nextKind = patch.kind ?? current.kind;
      const nextStatus = patch.status ?? current.status;
      const nextAccountId = patch.accountId ?? current.account_id;
      const nextToAccountId =
        patch.toAccountId !== undefined ? patch.toAccountId : current.to_account_id;
      const nextAmountMinor = patch.amountMinor ?? current.amount_minor;
      const nextCurrency = patch.currency ?? current.currency;
      const nextToAmountMinor =
        patch.toAmountMinor !== undefined ? patch.toAmountMinor : current.to_amount_minor;
      const nextFxRate = patch.fxRate !== undefined ? patch.fxRate : current.fx_rate;
      const nextCategoryId =
        nextKind === 'transfer'
          ? null
          : patch.categoryId !== undefined
          ? patch.categoryId
          : current.category_id;
      const nextRefundOfId =
        patch.refundOfId !== undefined ? patch.refundOfId : current.refund_of_id;
      const nextOccurredOn = patch.occurredOn ?? current.occurred_on;
      const nextNote =
        patch.note !== undefined ? sanitizeNote(patch.note) : current.note;
      const nextCategorySource = patch.categorySource ?? current.category_source;
      const nextPendingCat =
        patch.pendingCategorisation !== undefined
          ? patch.pendingCategorisation
            ? 1
            : 0
          : current.pending_categorisation;

      assertPositiveInt(nextAmountMinor, 'amountMinor');
      assertValidDate(nextOccurredOn);
      assertCurrency(nextCurrency);
      assertAccountExists(
        ctx.db,
        nextAccountId,
        nextKind === 'transfer' ? 'From account' : 'Account'
      );

      if (nextKind === 'transfer') {
        if (!nextToAccountId || nextToAccountId === nextAccountId) {
          throw new ValidationError(['Transfer must specify a different To account.']);
        }
        assertAccountExists(ctx.db, nextToAccountId, 'To account');
      } else if (nextToAccountId !== null || nextToAmountMinor !== null) {
        throw new ValidationError([`${nextKind} cannot carry transfer fields.`]);
      }

      if (nextKind === 'refund' && nextRefundOfId !== null) {
        assertRefundValid(ctx.db, nextRefundOfId, nextAmountMinor, current.id);
      } else if (nextKind !== 'refund' && nextRefundOfId !== null) {
        throw new ValidationError([`${nextKind} cannot carry refundOfId.`]);
      }

      const nextRow: TransactionRow = {
        ...current,
        kind: nextKind,
        status: nextStatus,
        account_id: nextAccountId,
        to_account_id: nextToAccountId,
        amount_minor: nextAmountMinor,
        currency: nextCurrency,
        to_amount_minor: nextToAmountMinor,
        fx_rate: nextFxRate,
        category_id: nextCategoryId,
        refund_of_id: nextRefundOfId,
        occurred_on: nextOccurredOn,
        note: nextNote,
        category_source: nextCategorySource,
        pending_categorisation: nextPendingCat,
        rev: current.rev + 1,
        updated_at: ctx.now,
      };

      ctx.runSql(
        `UPDATE transactions SET
          kind = ?, status = ?, account_id = ?, to_account_id = ?, amount_minor = ?,
          currency = ?, to_amount_minor = ?, fx_rate = ?, category_id = ?,
          refund_of_id = ?, occurred_on = ?, note = ?, category_source = ?,
          pending_categorisation = ?, rev = ?, updated_at = ?
         WHERE id = ?`,
        [
          nextRow.kind,
          nextRow.status,
          nextRow.account_id,
          nextRow.to_account_id,
          nextRow.amount_minor,
          nextRow.currency,
          nextRow.to_amount_minor,
          nextRow.fx_rate,
          nextRow.category_id,
          nextRow.refund_of_id,
          nextRow.occurred_on,
          nextRow.note,
          nextRow.category_source,
          nextRow.pending_categorisation,
          nextRow.rev,
          nextRow.updated_at,
          nextRow.id,
        ],
        ['transactions']
      );

      ctx.recordTransactionChange({
        action: 'update',
        row: nextRow,
        baseRev: current.rev,
      });

      return nextRow;
    },
    notifier
  );
}

export function deleteTransaction(
  db: SqlDatabase,
  id: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow | null {
  return runInTransaction(
    db,
    (ctx) => {
      const current = ctx.db.getFirstSync<TransactionRow>(
        'SELECT * FROM transactions WHERE id = ?',
        [id]
      );
      if (!current || current.deleted_at !== null) {
        return null;
      }

      const deletedRow: TransactionRow = {
        ...current,
        rev: current.rev + 1,
        updated_at: ctx.now,
        deleted_at: ctx.now,
      };

      ctx.runSql(
        `UPDATE transactions SET rev = ?, updated_at = ?, deleted_at = ? WHERE id = ?`,
        [deletedRow.rev, deletedRow.updated_at, deletedRow.deleted_at, deletedRow.id],
        ['transactions']
      );

      ctx.recordTransactionChange({
        action: 'delete',
        row: deletedRow,
        baseRev: current.rev,
      });

      return deletedRow;
    },
    notifier
  );
}

export function restoreTransaction(
  db: SqlDatabase,
  id: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow | null {
  return runInTransaction(
    db,
    (ctx) => {
      const current = ctx.db.getFirstSync<TransactionRow>(
        'SELECT * FROM transactions WHERE id = ?',
        [id]
      );
      if (!current) {
        return null;
      }
      if (current.deleted_at === null) {
        return current;
      }

      const restoredRow: TransactionRow = {
        ...current,
        rev: current.rev + 1,
        updated_at: ctx.now,
        deleted_at: null,
      };

      ctx.runSql(
        `UPDATE transactions SET rev = ?, updated_at = ?, deleted_at = NULL WHERE id = ?`,
        [restoredRow.rev, restoredRow.updated_at, restoredRow.id],
        ['transactions']
      );

      ctx.recordTransactionChange({
        action: 'restore',
        row: restoredRow,
        baseRev: current.rev,
      });

      return restoredRow;
    },
    notifier
  );
}

export function markTransactionPosted(
  db: SqlDatabase,
  id: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): TransactionRow | null {
  return editTransaction(db, id, { status: 'posted' }, notifier);
}

export function createAccount(
  db: SqlDatabase,
  input: {
    id?: string;
    name: string;
    kind: AccountKind;
    currency?: string;
    openingMinor?: number;
    sortOrder?: number;
  },
  notifier: ChangeNotifier = defaultChangeNotifier
): AccountRow {
  return runInTransaction(
    db,
    (ctx) => {
      const trimmed = input.name.trim();
      if (trimmed.length < 1 || trimmed.length > 60) {
        throw new ValidationError(['Account name must be between 1 and 60 characters.']);
      }
      const row: AccountRow = {
        id: input.id ?? uuid(),
        name: trimmed,
        kind: input.kind,
        currency: input.currency ?? 'INR',
        opening_minor: input.openingMinor ?? 0,
        archived: 0,
        sort_order: input.sortOrder ?? 10,
        rev: 1,
        created_at: ctx.now,
        updated_at: ctx.now,
        deleted_at: null,
      };
      ctx.runSql(
        `INSERT INTO accounts (id, name, kind, currency, opening_minor, archived, sort_order, rev, created_at, updated_at, deleted_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          row.id,
          row.name,
          row.kind,
          row.currency,
          row.opening_minor,
          row.archived,
          row.sort_order,
          row.rev,
          row.created_at,
          row.updated_at,
          row.deleted_at,
        ],
        ['accounts']
      );
      ctx.enqueueOutbox({
        entity: 'accounts',
        entity_id: row.id,
        op: 'upsert',
        base_rev: 0,
        payload: row,
      });
      return row;
    },
    notifier
  );
}

export function renameAccount(
  db: SqlDatabase,
  id: string,
  name: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): AccountRow | null {
  return runInTransaction(
    db,
    (ctx) => {
      const current = ctx.db.getFirstSync<AccountRow>(
        'SELECT * FROM accounts WHERE id = ? AND deleted_at IS NULL',
        [id]
      );
      if (!current) return null;

      const trimmed = name.trim();
      if (trimmed.length < 1 || trimmed.length > 60) {
        throw new ValidationError(['Account name must be between 1 and 60 characters.']);
      }

      const nextRow: AccountRow = {
        ...current,
        name: trimmed,
        rev: current.rev + 1,
        updated_at: ctx.now,
      };
      ctx.runSql(
        'UPDATE accounts SET name = ?, rev = ?, updated_at = ? WHERE id = ?',
        [nextRow.name, nextRow.rev, nextRow.updated_at, nextRow.id],
        ['accounts']
      );
      ctx.enqueueOutbox({
        entity: 'accounts',
        entity_id: nextRow.id,
        op: 'upsert',
        base_rev: current.rev,
        payload: nextRow,
      });
      return nextRow;
    },
    notifier
  );
}

/**
 * Soft-archives an account (`archived = 1`).
 * Existing transactions referencing the account remain intact.
 */
export function archiveAccount(
  db: SqlDatabase,
  id: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): AccountRow | null {
  return runInTransaction(
    db,
    (ctx) => {
      const current = ctx.db.getFirstSync<AccountRow>(
        'SELECT * FROM accounts WHERE id = ? AND deleted_at IS NULL',
        [id]
      );
      if (!current) return null;
      if (current.archived === 1) return current;

      const activeOthers =
        ctx.db.getFirstSync<{ c: number }>(
          'SELECT COUNT(*) AS c FROM accounts WHERE deleted_at IS NULL AND archived = 0 AND id <> ?',
          [id]
        )?.c ?? 0;
      if (activeOthers < 1) {
        throw new ValidationError(['Keep at least one active account.']);
      }

      const nextRow: AccountRow = {
        ...current,
        archived: 1,
        rev: current.rev + 1,
        updated_at: ctx.now,
      };
      ctx.runSql(
        'UPDATE accounts SET archived = 1, rev = ?, updated_at = ? WHERE id = ?',
        [nextRow.rev, nextRow.updated_at, nextRow.id],
        ['accounts']
      );
      ctx.enqueueOutbox({
        entity: 'accounts',
        entity_id: nextRow.id,
        op: 'upsert',
        base_rev: current.rev,
        payload: nextRow,
      });
      return nextRow;
    },
    notifier
  );
}

export function unarchiveAccount(
  db: SqlDatabase,
  id: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): AccountRow | null {
  return runInTransaction(
    db,
    (ctx) => {
      const current = ctx.db.getFirstSync<AccountRow>(
        'SELECT * FROM accounts WHERE id = ? AND deleted_at IS NULL',
        [id]
      );
      if (!current) return null;
      if (current.archived === 0) return current;

      const nextRow: AccountRow = {
        ...current,
        archived: 0,
        rev: current.rev + 1,
        updated_at: ctx.now,
      };
      ctx.runSql(
        'UPDATE accounts SET archived = 0, rev = ?, updated_at = ? WHERE id = ?',
        [nextRow.rev, nextRow.updated_at, nextRow.id],
        ['accounts']
      );
      ctx.enqueueOutbox({
        entity: 'accounts',
        entity_id: nextRow.id,
        op: 'upsert',
        base_rev: current.rev,
        payload: nextRow,
      });
      return nextRow;
    },
    notifier
  );
}

export function ensureCategory(
  db: SqlDatabase,
  name: string,
  kind: 'expense' | 'income' = 'expense',
  notifier: ChangeNotifier = defaultChangeNotifier
): CategoryRow {
  const trimmed = name.trim().replace(/\s+/g, ' ');
  const titleCased = trimmed
    .split(' ')
    .filter(Boolean)
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1).toLowerCase())
    .join(' ');

  const all = db.getAllSync<CategoryRow>(
    'SELECT * FROM categories WHERE deleted_at IS NULL ORDER BY sort_order ASC, created_at ASC'
  );
  const existing = all.find(
    (c) => c.name.toLowerCase() === titleCased.toLowerCase()
  );
  if (existing) {
    return existing;
  }

  // Cap at 14 categories; fall back to Others/first category if cap reached
  if (all.length >= 14) {
    const others = all.find((c) => c.name.toLowerCase() === 'others');
    if (others) return others;
    if (all[0]) return all[0];
  }

  return runInTransaction(
    db,
    (ctx) => {
      const row: CategoryRow = {
        id: uuid(),
        name: titleCased || 'Others',
        kind,
        parent_id: null,
        is_system: 0,
        sort_order: all.length,
        rev: 1,
        created_at: ctx.now,
        updated_at: ctx.now,
        deleted_at: null,
      };
      ctx.runSql(
        `INSERT INTO categories (id, name, kind, parent_id, is_system, sort_order, rev, created_at, updated_at, deleted_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          row.id,
          row.name,
          row.kind,
          row.parent_id,
          row.is_system,
          row.sort_order,
          row.rev,
          row.created_at,
          row.updated_at,
          row.deleted_at,
        ],
        ['categories']
      );
      ctx.enqueueOutbox({
        entity: 'categories',
        entity_id: row.id,
        op: 'upsert',
        base_rev: 0,
        payload: row,
      });
      return row;
    },
    notifier
  );
}
