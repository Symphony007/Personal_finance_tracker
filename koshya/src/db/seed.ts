import { AccountRow, CategoryRow, SqlDatabase } from './types';
import { runInTransaction } from './unitOfWork';
import { ChangeNotifier, defaultChangeNotifier } from './changeNotifier';
import { getMockCategories, getMockTransactionsByMonth } from '../mocks/spending';
import { addMonths, monthKeyOf, todayLocal } from '../utils/dates';

export interface DefaultCategorySeed {
  id: string;
  name: string;
  kind: 'expense' | 'income';
  sortOrder: number;
}

export const DEFAULT_CASH_ACCOUNT_ID = 'acc-cash';
export const DEFAULT_BANK_ACCOUNT_ID = 'acc-bank';

/**
 * Seed categories aligned with localCategoriser & existing colors.category palette.
 * `sort_order % 8` matches the existing UI colorIndex for every category.
 */
export const DEFAULT_CATEGORIES: readonly DefaultCategorySeed[] = [
  { id: 'cat-food', name: 'Food and Dining', kind: 'expense', sortOrder: 0 },
  { id: 'cat-groceries', name: 'Groceries', kind: 'expense', sortOrder: 1 },
  { id: 'cat-transport', name: 'Transport', kind: 'expense', sortOrder: 2 },
  { id: 'cat-cafes', name: 'Cafes', kind: 'expense', sortOrder: 3 },
  { id: 'cat-shopping', name: 'Shopping', kind: 'expense', sortOrder: 4 },
  { id: 'cat-utilities', name: 'Utilities', kind: 'expense', sortOrder: 5 },
  { id: 'cat-entertainment', name: 'Entertainment', kind: 'expense', sortOrder: 6 },
  { id: 'cat-health', name: 'Health', kind: 'expense', sortOrder: 7 },
  { id: 'cat-rent', name: 'Rent', kind: 'expense', sortOrder: 8 },
  { id: 'cat-income', name: 'Income', kind: 'income', sortOrder: 10 },
];

/**
 * Seeds default system categories and a default "Cash" account on FIRST RUN ONLY.
 * Checks existing rows so re-running is a safe no-op.
 */
export function seedInitialDataIfEmpty(
  db: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): void {
  const seeded = db.getFirstSync<{ value: string }>(
    "SELECT value FROM meta WHERE key = 'initial_seeded'"
  );
  if (seeded?.value === '1') {
    return;
  }

  const accCount =
    db.getFirstSync<{ c: number }>('SELECT COUNT(*) AS c FROM accounts')?.c ?? 0;
  const catCount =
    db.getFirstSync<{ c: number }>('SELECT COUNT(*) AS c FROM categories')?.c ?? 0;

  runInTransaction(
    db,
    (ctx) => {
      if (accCount === 0) {
        const cashAccount: AccountRow = {
          id: DEFAULT_CASH_ACCOUNT_ID,
          name: 'Cash',
          kind: 'cash',
          currency: 'INR',
          opening_minor: 0,
          archived: 0,
          sort_order: 1,
          rev: 1,
          created_at: ctx.now,
          updated_at: ctx.now,
          deleted_at: null,
        };
        ctx.runSql(
          `INSERT INTO accounts (id, name, kind, currency, opening_minor, archived, sort_order, rev, created_at, updated_at, deleted_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
          [
            cashAccount.id,
            cashAccount.name,
            cashAccount.kind,
            cashAccount.currency,
            cashAccount.opening_minor,
            cashAccount.archived,
            cashAccount.sort_order,
            cashAccount.rev,
            cashAccount.created_at,
            cashAccount.updated_at,
            cashAccount.deleted_at,
          ],
          ['accounts']
        );
        ctx.enqueueOutbox({
          entity: 'accounts',
          entity_id: cashAccount.id,
          op: 'upsert',
          base_rev: 0,
          payload: cashAccount,
        });
      }

      if (catCount === 0) {
        for (const cat of DEFAULT_CATEGORIES) {
          const row: CategoryRow = {
            id: cat.id,
            name: cat.name,
            kind: cat.kind,
            parent_id: null,
            is_system: 1,
            sort_order: cat.sortOrder,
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
        }
      }

      ctx.runSql(
        `INSERT INTO meta (key, value) VALUES ('initial_seeded', '1')
         ON CONFLICT(key) DO UPDATE SET value = '1'`,
        [],
        ['meta']
      );
    },
    notifier
  );
}

/**
 * Ensures the default Bank & UPI account exists (used by Setup screen and UPI entries).
 */
export function ensureDefaultBankAccountInTx(
  ctx: Parameters<Parameters<typeof runInTransaction>[1]>[0],
  openingMinor = 0
): AccountRow {
  const existing = ctx.db.getFirstSync<AccountRow>(
    'SELECT * FROM accounts WHERE id = ?',
    [DEFAULT_BANK_ACCOUNT_ID]
  );
  if (existing) {
    return existing;
  }
  const row: AccountRow = {
    id: DEFAULT_BANK_ACCOUNT_ID,
    name: 'Bank and UPI',
    kind: 'bank',
    currency: 'INR',
    opening_minor: openingMinor,
    archived: 0,
    sort_order: 0,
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
}

/**
 * Applies onboarding setup opening balances to Cash and Bank & UPI in one transaction.
 */
export function applySetupBalances(
  db: SqlDatabase,
  opening: { bankMinor: number; cashMinor: number },
  notifier: ChangeNotifier = defaultChangeNotifier
): void {
  runInTransaction(
    db,
    (ctx) => {
      const cash = ctx.db.getFirstSync<AccountRow>(
        'SELECT * FROM accounts WHERE id = ?',
        [DEFAULT_CASH_ACCOUNT_ID]
      );
      if (cash) {
        const nextRev = cash.rev + 1;
        const updated: AccountRow = {
          ...cash,
          opening_minor: opening.cashMinor,
          rev: nextRev,
          updated_at: ctx.now,
          deleted_at: null,
        };
        ctx.runSql(
          `UPDATE accounts SET opening_minor = ?, rev = ?, updated_at = ?, deleted_at = NULL WHERE id = ?`,
          [updated.opening_minor, updated.rev, updated.updated_at, updated.id],
          ['accounts']
        );
        ctx.enqueueOutbox({
          entity: 'accounts',
          entity_id: updated.id,
          op: 'upsert',
          base_rev: cash.rev,
          payload: updated,
        });
      }

      const bank = ctx.db.getFirstSync<AccountRow>(
        'SELECT * FROM accounts WHERE id = ?',
        [DEFAULT_BANK_ACCOUNT_ID]
      );
      if (bank) {
        const nextRev = bank.rev + 1;
        const updated: AccountRow = {
          ...bank,
          opening_minor: opening.bankMinor,
          rev: nextRev,
          updated_at: ctx.now,
          deleted_at: null,
        };
        ctx.runSql(
          `UPDATE accounts SET opening_minor = ?, rev = ?, updated_at = ?, deleted_at = NULL WHERE id = ?`,
          [updated.opening_minor, updated.rev, updated.updated_at, updated.id],
          ['accounts']
        );
        ctx.enqueueOutbox({
          entity: 'accounts',
          entity_id: updated.id,
          op: 'upsert',
          base_rev: bank.rev,
          payload: updated,
        });
      } else {
        ensureDefaultBankAccountInTx(ctx, opening.bankMinor);
      }
    },
    notifier
  );
}

/**
 * Debug tool: seeds deterministic 7-month mock transactions with is_demo=1.
 */
export function seedDemoTransactions(
  db: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): number {
  const currentMonthKey = monthKeyOf(todayLocal());
  let inserted = 0;

  runInTransaction(
    db,
    (ctx) => {
      ensureDefaultBankAccountInTx(ctx, 0);

      for (const cat of getMockCategories()) {
        const existingCat = ctx.db.getFirstSync<{ id: string }>(
          'SELECT id FROM categories WHERE id = ?',
          [cat.id]
        );
        if (!existingCat) {
          ctx.runSql(
            `INSERT INTO categories (id, name, kind, parent_id, is_system, sort_order, rev, created_at, updated_at, deleted_at)
             VALUES (?, ?, ?, NULL, 1, ?, 1, ?, ?, NULL)`,
            [
              cat.id,
              cat.name,
              cat.id === 'cat-income' ? 'income' : 'expense',
              cat.id === 'cat-income' ? 10 : cat.colorIndex,
              ctx.now,
              ctx.now,
            ],
            ['categories']
          );
        }
      }

      for (let i = 0; i >= -6; i--) {
        const mKey = addMonths(currentMonthKey, i);
        const mockTxs = getMockTransactionsByMonth(mKey);
        for (const mtx of mockTxs) {
          const existing = ctx.db.getFirstSync<{ id: string }>(
            'SELECT id FROM transactions WHERE id = ?',
            [mtx.id]
          );
          if (existing) continue;

          const toAccountId = mtx.type === 'transfer' ? (mtx.toAccountId ?? DEFAULT_CASH_ACCOUNT_ID) : null;
          const catId = mtx.type === 'transfer' ? null : mtx.categoryId;

          const row = {
            id: mtx.id,
            kind: mtx.type,
            status: 'posted' as const,
            account_id: mtx.accountId,
            to_account_id: toAccountId,
            amount_minor: mtx.amountMinor,
            currency: mtx.currency,
            to_amount_minor: null,
            fx_rate: null,
            category_id: catId,
            refund_of_id: null,
            recurring_id: null,
            occurred_on: mtx.occurredOn,
            note: mtx.note,
            category_source: 'default' as const,
            pending_categorisation: 0 as const,
            is_demo: 1 as const,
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
          inserted += 1;
        }
      }
    },
    notifier
  );

  return inserted;
}

/**
 * Debug tool: soft-deletes all demo transactions (is_demo=1) in one unit of work.
 */
export function clearDemoTransactions(
  db: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier
): number {
  let cleared = 0;

  runInTransaction(
    db,
    (ctx) => {
      const demoRows = ctx.db.getAllSync<any>(
        'SELECT * FROM transactions WHERE is_demo = 1 AND deleted_at IS NULL'
      );
      for (const row of demoRows) {
        const nextRev = row.rev + 1;
        const updated = {
          ...row,
          rev: nextRev,
          updated_at: ctx.now,
          deleted_at: ctx.now,
        };
        ctx.runSql(
          `UPDATE transactions SET rev = ?, updated_at = ?, deleted_at = ? WHERE id = ?`,
          [updated.rev, updated.updated_at, updated.deleted_at, updated.id],
          ['transactions']
        );
        ctx.recordTransactionChange({
          action: 'delete',
          row: updated,
          baseRev: row.rev,
        });
        cleared += 1;
      }
    },
    notifier
  );

  return cleared;
}
