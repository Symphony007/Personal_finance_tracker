/// <reference types="jest" />
/// <reference types="node" />
import fs from 'fs';
import os from 'os';
import path from 'path';
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { bootstrapDatabase } from '../src/db/bootstrap';
import { findAccountByKind } from '../src/db/seed';
import { bindOrVerifyOwner, getOwnerUserId } from '../src/db/meta';
import {
  exportJsonV2,
  importJsonV2,
  vacuumIntoSnapshot,
} from '../src/db/exportImport';
import {
  addExpense,
  addIncome,
  addRefund,
  addTransfer,
  createAccount,
  deleteTransaction,
  editTransaction,
} from '../src/domain/useCases';
import { ValidationError } from '../src/db/types';

describe('Export v2, strict import validation, rev-merge, and VACUUM INTO snapshots', () => {
  test('export -> wipe -> import restores identical dataset and ignores incoming owner_user_id', () => {
    const db1 = createNodeSqliteDatabase(':memory:');
    bootstrapDatabase(db1, { appVersion: '1.0.0' });
    bindOrVerifyOwner(db1, 'alice@example.com');

    const cash = findAccountByKind(db1, 'cash')!;
    const catIdByName = (name: string): string =>
      db1.getFirstSync<{ id: string }>('SELECT id FROM categories WHERE name = ?', [name])!.id;
    const catFoodId = catIdByName('Food and Dining');
    const catIncomeId = catIdByName('Income');
    const catCafesId = catIdByName('Cafes');

    const bank = createAccount(db1, {
      id: 'acc-bank',
      name: 'Bank',
      kind: 'bank',
      openingMinor: 200000,
    });
    const exp = addExpense(db1, {
      accountId: bank.id,
      amountMinor: 35000,
      occurredOn: '2026-12-01',
      categoryId: catFoodId,
      note: 'Lunch',
    });
    addIncome(db1, {
      accountId: bank.id,
      amountMinor: 500000,
      occurredOn: '2026-12-02',
      categoryId: catIncomeId,
      note: 'Salary',
    });
    addTransfer(db1, {
      accountId: bank.id,
      toAccountId: cash.id,
      amountMinor: 20000,
      occurredOn: '2026-12-03',
    });
    addRefund(db1, {
      accountId: bank.id,
      refundOfId: exp.id,
      amountMinor: 10000,
      occurredOn: '2026-12-04',
    });
    const toDelete = addExpense(db1, {
      accountId: cash.id,
      amountMinor: 5000,
      occurredOn: '2026-12-05',
      categoryId: catCafesId,
    });
    deleteTransaction(db1, toDelete.id);

    const exported = exportJsonV2(db1);
    expect(exported.version).toBe(2);
    expect(exported.encrypted).toBe(false);

    // Simulate malicious/stale owner_user_id injected into exported JSON
    const withForeignOwner = { ...exported, owner_user_id: 'attacker@evil.com' };

    // Wipe into fresh DB belonging to bob@example.com
    const db2 = createNodeSqliteDatabase(':memory:');
    bootstrapDatabase(db2, { appVersion: '1.0.0', seedInitialData: false });
    bindOrVerifyOwner(db2, 'bob@example.com');

    const summary = importJsonV2(db2, withForeignOwner);
    expect(summary.inserted).toBeGreaterThan(0);

    // Owner must remain bob@example.com
    expect(getOwnerUserId(db2)).toBe('bob@example.com');

    const normalize = (rows: any[]) =>
      [...rows].sort((a, b) => String(a.id).localeCompare(String(b.id)));

    expect(normalize(db2.getAllSync('SELECT * FROM accounts'))).toEqual(
      normalize(db1.getAllSync('SELECT * FROM accounts'))
    );
    expect(normalize(db2.getAllSync('SELECT * FROM categories'))).toEqual(
      normalize(db1.getAllSync('SELECT * FROM categories'))
    );
    expect(normalize(db2.getAllSync('SELECT * FROM transactions'))).toEqual(
      normalize(db1.getAllSync('SELECT * FROM transactions'))
    );

    db1.closeSync();
    db2.closeSync();
  });

  test('strict validation rejects bad kinds, non-positive amounts, bad dates, and dangling refs all-or-nothing', () => {
    const db = createNodeSqliteDatabase(':memory:');
    bootstrapDatabase(db, { appVersion: '1.0.0' });

    const cash = findAccountByKind(db, 'cash')!;
    const baseline = exportJsonV2(db);
    const badPayload = {
      ...baseline,
      transactions: [
        {
          id: 'tx-valid',
          kind: 'expense',
          status: 'posted',
          account_id: cash.id,
          to_account_id: null,
          amount_minor: 1000,
          currency: 'INR',
          occurred_on: '2026-12-01',
          rev: 1,
          created_at: 1700000000000,
          updated_at: 1700000000000,
          deleted_at: null,
        },
        {
          id: 'tx-bad',
          kind: 'mystery_kind',
          status: 'posted',
          account_id: 'nonexistent-acc',
          to_account_id: null,
          amount_minor: -50,
          currency: 'INR',
          occurred_on: '2026-02-30',
          category_id: 'missing-cat',
          rev: 1,
          created_at: 1700000000000,
          updated_at: 1700000000000,
          deleted_at: null,
        },
      ],
    };

    let caught: ValidationError | null = null;
    try {
      importJsonV2(db, badPayload);
    } catch (err) {
      if (err instanceof ValidationError) caught = err;
    }

    expect(caught).toBeInstanceOf(ValidationError);
    expect(caught!.errors.some((e) => e.includes('unknown kind'))).toBe(true);
    expect(caught!.errors.some((e) => e.includes('amount_minor'))).toBe(true);
    expect(caught!.errors.some((e) => e.includes('invalid occurred_on'))).toBe(true);
    expect(caught!.errors.some((e) => e.includes('dangling account_id'))).toBe(true);
    expect(caught!.errors.some((e) => e.includes('dangling category_id'))).toBe(true);

    // Nothing was imported (not even tx-valid)
    expect(db.getAllSync('SELECT * FROM transactions')).toHaveLength(0);
    db.closeSync();
  });

  test('merge by id keeps higher rev', () => {
    const db = createNodeSqliteDatabase(':memory:');
    bootstrapDatabase(db, { appVersion: '1.0.0' });

    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<{ id: string }>(
      "SELECT id FROM categories WHERE name = 'Food and Dining'"
    )!;
    const tx = addExpense(db, {
      id: 'tx-merge-1',
      accountId: cash.id,
      amountMinor: 10000,
      occurredOn: '2026-12-01',
      categoryId: foodCat.id,
      note: 'Original',
    });
    // Edit twice -> rev becomes 3
    editTransaction(db, tx.id, { note: 'Rev 2' });
    editTransaction(db, tx.id, { note: 'Rev 3 winner' });

    const snapshot = exportJsonV2(db);
    // Lower rev (rev 2) should be ignored
    const lowerRevImport = {
      ...snapshot,
      transactions: snapshot.transactions.map((t) =>
        t.id === tx.id ? { ...t, rev: 2, note: 'Stale Rev 2' } : t
      ),
    };
    const res1 = importJsonV2(db, lowerRevImport);
    expect(res1.updated).toBe(0);
    expect(
      db.getFirstSync<{ note: string }>('SELECT note FROM transactions WHERE id = ?', [tx.id])?.note
    ).toBe('Rev 3 winner');

    // Higher rev (rev 4) should win
    const higherRevImport = {
      ...snapshot,
      transactions: snapshot.transactions.map((t) =>
        t.id === tx.id ? { ...t, rev: 4, note: 'Newer Rev 4' } : t
      ),
    };
    const res2 = importJsonV2(db, higherRevImport);
    expect(res2.updated).toBe(1);
    expect(
      db.getFirstSync<{ note: string; rev: number }>('SELECT note, rev FROM transactions WHERE id = ?', [tx.id])
    ).toEqual({ note: 'Newer Rev 4', rev: 4 });

    db.closeSync();
  });

  test('VACUUM INTO creates a consistent standalone SQLite snapshot', () => {
    const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'koshya-vac-'));
    try {
      const dbPath = path.join(tmpDir, 'koshya.db');
      const snapPath = path.join(tmpDir, 'snap.db');
      const db = createNodeSqliteDatabase(dbPath);
      bootstrapDatabase(db, { appVersion: '1.0.0' });
      const cash = findAccountByKind(db, 'cash')!;
      const foodCat = db.getFirstSync<{ id: string }>(
        "SELECT id FROM categories WHERE name = 'Food and Dining'"
      )!;
      addExpense(db, {
        accountId: cash.id,
        amountMinor: 42000,
        occurredOn: '2026-12-02',
        categoryId: foodCat.id,
        note: 'Coffee',
      });

      vacuumIntoSnapshot(db, snapPath);
      db.closeSync();

      const snapDb = createNodeSqliteDatabase(snapPath);
      const ic = snapDb.getFirstSync<{ integrity_check: string }>('PRAGMA integrity_check;');
      expect(ic?.integrity_check).toBe('ok');
      const rows = snapDb.getAllSync<{ note: string }>('SELECT note FROM transactions');
      expect(rows).toEqual([{ note: 'Coffee' }]);
      snapDb.closeSync();
    } finally {
      fs.rmSync(tmpDir, { recursive: true, force: true });
    }
  });
});
