/// <reference types="jest" />
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { bootstrapDatabase } from '../src/db/bootstrap';
import { ChangeNotifier } from '../src/db/changeNotifier';
import { findAccountByKind } from '../src/db/seed';
import { runExclusiveTransactionAsync, runInTransaction } from '../src/db/unitOfWork';
import { addExpense, addTransfer, createAccount } from '../src/domain/useCases';
import { computeAllAccountBalances, computeMonthlySummary } from '../src/domain/accounting';
import { AccountRow, CategoryRow, OutboxRow, TransactionRevisionRow, TransactionRow } from '../src/db/types';

describe('Unit of work atomicity and ChangeNotifier emission guarantees', () => {
  test('rolls back data, transaction_revisions, outbox, and suppresses notification when error is thrown after writes', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });

    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<CategoryRow>("SELECT * FROM categories WHERE name = 'Food and Dining'")!;

    let notifyCount = 0;
    notifier.subscribe(() => {
      notifyCount += 1;
    });

    const txId = '01950000-0000-7000-8000-000000000001';
    const fakeRow: TransactionRow = {
      id: txId,
      kind: 'expense',
      status: 'posted',
      account_id: cash.id,
      to_account_id: null,
      amount_minor: 50000,
      currency: 'INR',
      to_amount_minor: null,
      fx_rate: null,
      category_id: foodCat.id,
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
    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<CategoryRow>("SELECT * FROM categories WHERE name = 'Food and Dining'")!;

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
      { accountId: bank.id, amountMinor: 25000, occurredOn: '2026-12-01', categoryId: foodCat.id },
      notifier
    );
    expect(homeUpdates).toBe(1);
    expect(accountsListUpdates).toBe(1);

    // Transfer between two accounts touches transactions + affects two accounts' balances -> fires once!
    addTransfer(
      db,
      { accountId: bank.id, toAccountId: cash.id, amountMinor: 15000, occurredOn: '2026-12-02' },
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

  test('rejects overlapping synchronous runInTransaction calls without corrupting outer rollback', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });
    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<CategoryRow>("SELECT * FROM categories WHERE name = 'Food and Dining'")!;

    const outerId = '01950000-0000-7000-8000-000000000010';
    expect(() =>
      runInTransaction(
        db,
        (ctx) => {
          ctx.runSql(
            `INSERT INTO transactions (id, kind, status, account_id, amount_minor, currency, category_id, occurred_on, note, created_at, updated_at)
             VALUES (?, 'expense', 'posted', ?, 1000, 'INR', ?, '2026-12-01', 'Outer', 1700000000000, 1700000000000)`,
            [outerId, cash.id, foodCat.id],
            ['transactions']
          );
          runInTransaction(db, () => 'nested', notifier);
        },
        notifier
      )
    ).toThrow(/Overlapping synchronous transaction detected/);

    expect(
      db.getFirstSync<TransactionRow>('SELECT * FROM transactions WHERE id = ?', [outerId])
    ).toBeNull();
    db.closeSync();
  });

  test('serializes two overlapping async exclusive writes without interleaving or breaking rollback isolation', async () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });
    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<CategoryRow>("SELECT * FROM categories WHERE name = 'Food and Dining'")!;

    const trace: string[] = [];
    let emitCount = 0;
    notifier.subscribeTables(['transactions'], () => {
      emitCount += 1;
    });

    const writeTx = (id: string, note: string, shouldFail = false): Promise<string> =>
      runExclusiveTransactionAsync(
        db,
        async (ctx) => {
          trace.push(`${id}:start`);
          const now = Date.now();
          const row: TransactionRow = {
            id,
            kind: 'expense',
            status: 'posted',
            account_id: cash.id,
            to_account_id: null,
            amount_minor: 15000,
            currency: 'INR',
            to_amount_minor: null,
            fx_rate: null,
            category_id: foodCat.id,
            refund_of_id: null,
            recurring_id: null,
            occurred_on: '2026-12-02',
            note,
            category_source: 'user',
            pending_categorisation: 0,
            is_demo: 0,
            rev: 1,
            created_at: now,
            updated_at: now,
            deleted_at: null,
          };
          ctx.runSql(
            `INSERT INTO transactions (id, kind, status, account_id, amount_minor, currency, category_id, occurred_on, note, rev, created_at, updated_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              row.id,
              row.kind,
              row.status,
              row.account_id,
              row.amount_minor,
              row.currency,
              row.category_id,
              row.occurred_on,
              row.note,
              row.rev,
              row.created_at,
              row.updated_at,
            ],
            ['transactions']
          );
          // Yield to event loop so a non-serialized concurrent writer would interleave here
          await new Promise((r) => setTimeout(r, 15));
          trace.push(`${id}:after-yield`);
          ctx.recordTransactionChange({ action: 'create', row, baseRev: 0 });
          if (shouldFail) {
            throw new Error(`Abort ${id}`);
          }
          trace.push(`${id}:end`);
          return id;
        },
        notifier
      );

    const idA = '01950000-0000-7000-8000-0000000000a1';
    const idB = '01950000-0000-7000-8000-0000000000b2';
    const [resA, resB] = await Promise.all([
      writeTx(idA, 'Writer A'),
      writeTx(idB, 'Writer B'),
    ]);

    expect([resA, resB]).toEqual([idA, idB]);
    // Strict non-interleaved execution order: A finishes completely before B starts
    expect(trace).toEqual([
      `${idA}:start`,
      `${idA}:after-yield`,
      `${idA}:end`,
      `${idB}:start`,
      `${idB}:after-yield`,
      `${idB}:end`,
    ]);
    expect(emitCount).toBe(2);
    expect(db.getAllSync('SELECT * FROM transactions')).toHaveLength(2);
    expect(db.getAllSync('SELECT * FROM transaction_revisions')).toHaveLength(2);
    expect(
      db.getAllSync("SELECT * FROM outbox WHERE entity = 'transactions'")
    ).toHaveLength(2);

    // Overlapping pair where writer C fails after yield, writer D still succeeds cleanly
    const idC = '01950000-0000-7000-8000-0000000000c3';
    const idD = '01950000-0000-7000-8000-0000000000d4';
    const [resC, resD] = await Promise.allSettled([
      writeTx(idC, 'Writer C fails', true),
      writeTx(idD, 'Writer D succeeds', false),
    ]);
    expect(resC.status).toBe('rejected');
    expect(resD.status).toBe('fulfilled');
    expect(emitCount).toBe(3);
    expect(
      db.getFirstSync<TransactionRow>('SELECT * FROM transactions WHERE id = ?', [idC])
    ).toBeNull();
    expect(
      db.getFirstSync<TransactionRow>('SELECT * FROM transactions WHERE id = ?', [idD])?.note
    ).toBe('Writer D succeeds');

    db.closeSync();
  });
});
