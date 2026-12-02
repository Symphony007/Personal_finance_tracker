/// <reference types="jest" />
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { bootstrapDatabase } from '../src/db/bootstrap';
import { ChangeNotifier } from '../src/db/changeNotifier';
import { runInTransaction } from '../src/db/unitOfWork';
import { addExpense, addTransfer, createAccount } from '../src/domain/useCases';
import { computeAllAccountBalances, computeMonthlySummary } from '../src/domain/accounting';
import { AccountRow, OutboxRow, TransactionRevisionRow, TransactionRow } from '../src/db/types';

describe('Unit of work atomicity and ChangeNotifier emission guarantees', () => {
  test('rolls back data, transaction_revisions, outbox, and suppresses notification when error is thrown after writes', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });

    let notifyCount = 0;
    notifier.subscribe(() => {
      notifyCount += 1;
    });

    const txId = '01950000-0000-7000-8000-000000000001';
    const fakeRow: TransactionRow = {
      id: txId,
      kind: 'expense',
      status: 'posted',
      account_id: 'acc-cash',
      to_account_id: null,
      amount_minor: 50000,
      currency: 'INR',
      to_amount_minor: null,
      fx_rate: null,
      category_id: 'cat-food',
      refund_of_id: null,
      recurring_id: null,
      occurred_on: '2026-12-01',
      note: 'Should rollback',
      category_source: 'user',
      pending_categorisation: 0,
      is_demo: 0,
      rev: 1,
      created_at: 1700000000000,
      updated_at: 1700000000000,
      deleted_at: null,
    };

    expect(() =>
      runInTransaction(
        db,
        (ctx) => {
          ctx.runSql(
            `INSERT INTO transactions (id, kind, status, account_id, to_account_id, amount_minor, currency, category_id, occurred_on, note, created_at, updated_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              fakeRow.id,
              fakeRow.kind,
              fakeRow.status,
              fakeRow.account_id,
              fakeRow.to_account_id,
              fakeRow.amount_minor,
              fakeRow.currency,
              fakeRow.category_id,
              fakeRow.occurred_on,
              fakeRow.note,
              fakeRow.created_at,
              fakeRow.updated_at,
            ],
            ['transactions']
          );
          ctx.recordTransactionChange({ action: 'create', row: fakeRow, baseRev: 0 });
          throw new Error('Simulated crash after data, revision, and outbox inserts');
        },
        notifier
      )
    ).toThrow(/Simulated crash/);

    const txFound = db.getFirstSync<TransactionRow>(
      'SELECT * FROM transactions WHERE id = ?',
      [txId]
    );
    const revFound = db.getAllSync<TransactionRevisionRow>(
      'SELECT * FROM transaction_revisions WHERE transaction_id = ?',
      [txId]
    );
    const outboxFound = db.getAllSync<OutboxRow>(
      'SELECT * FROM outbox WHERE entity_id = ?',
      [txId]
    );

    expect(txFound).toBeNull();
    expect(revFound).toHaveLength(0);
    expect(outboxFound).toHaveLength(0);
    expect(notifyCount).toBe(0);

    db.closeSync();
  });

  test('emits once per committed transaction and updates Home totals and account list subscribers exactly once on transfer', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });

    const bank = createAccount(
      db,
      { id: 'acc-bank', name: 'Bank', kind: 'bank', openingMinor: 100000 },
      notifier
    );

    let homeUpdates = 0;
    let accountsListUpdates = 0;
    const emittedSets: ReadonlySet<string>[] = [];

    // Home totals listens to ['transactions']
    notifier.subscribeTables(['transactions'], (changed) => {
      homeUpdates += 1;
      emittedSets.push(changed);
      const txs = db.getAllSync<TransactionRow>('SELECT * FROM transactions WHERE deleted_at IS NULL');
      const cats = db.getAllSync<any>('SELECT * FROM categories WHERE deleted_at IS NULL');
      computeMonthlySummary(txs, cats, '2026-12');
    });

    // Accounts list listens to ['accounts', 'transactions']
    notifier.subscribeTables(['accounts', 'transactions'], () => {
      accountsListUpdates += 1;
      const accs = db.getAllSync<AccountRow>('SELECT * FROM accounts WHERE deleted_at IS NULL');
      const txs = db.getAllSync<TransactionRow>('SELECT * FROM transactions WHERE deleted_at IS NULL');
      computeAllAccountBalances(accs, txs);
    });

    // Multi-statement unit of work (expense writes transaction + revision + outbox = 3 INSERT statements)
    addExpense(
      db,
      { accountId: bank.id, amountMinor: 25000, occurredOn: '2026-12-01', categoryId: 'cat-food' },
      notifier
    );
    expect(homeUpdates).toBe(1);
    expect(accountsListUpdates).toBe(1);

    // Transfer between two accounts touches transactions + affects two accounts' balances -> fires once!
    addTransfer(
      db,
      { accountId: bank.id, toAccountId: 'acc-cash', amountMinor: 15000, occurredOn: '2026-12-02' },
      notifier
    );
    expect(homeUpdates).toBe(2);
    expect(accountsListUpdates).toBe(2);
    const lastTables = emittedSets[emittedSets.length - 1];
    expect(lastTables.has('transactions')).toBe(true);
    expect(lastTables.has('transaction_revisions')).toBe(true);
    expect(lastTables.has('outbox')).toBe(true);

    db.closeSync();
  });
});
