/// <reference types="jest" />
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { MIGRATION_0001_V2_SQL } from '../src/db/migrations/0001_v2';
import { SqlDatabase } from '../src/db/types';

describe('SQLite v2 constraints and triggers (mirroring test_sqlite.py)', () => {
  let db: SqlDatabase;
  const now = 1_700_000_000_000;

  beforeEach(() => {
    db = createNodeSqliteDatabase(':memory:');
    db.execSync(MIGRATION_0001_V2_SQL);
    for (const a of ['A', 'B']) {
      db.runSync(
        "INSERT INTO accounts(id,name,kind,currency,created_at,updated_at) VALUES(?,?,'bank','INR',?,?)",
        [a, a, now, now]
      );
    }
    db.runSync(
      "INSERT INTO categories(id,name,kind,created_at,updated_at) VALUES('food','Food','expense',?,?)",
      [now, now]
    );
  });

  afterEach(() => {
    db.closeSync();
  });

  function insertTx(
    id: string,
    kind: string,
    acc: string,
    amt: number,
    opts?: {
      to?: string | null;
      cat?: string | null;
      refund?: string | null;
      day?: string;
    }
  ) {
    db.runSync(
      `INSERT INTO transactions(id,kind,account_id,to_account_id,amount_minor,currency,category_id,refund_of_id,occurred_on,created_at,updated_at)
       VALUES(?,?,?,?,?,'INR',?,?,?,?,?)`,
      [
        id,
        kind,
        acc,
        opts?.to ?? null,
        amt,
        opts?.cat ?? null,
        opts?.refund ?? null,
        opts?.day ?? '2026-12-01',
        now,
        now,
      ]
    );
  }

  test('verifies PRAGMA foreign_keys = ON on every connection', () => {
    const fk = db.getFirstSync<{ foreign_keys: number }>('PRAGMA foreign_keys;');
    expect(fk?.foreign_keys).toBe(1);
  });

  test('enforces all transaction CHECKs, FKs, and integrity triggers', () => {
    insertTx('t1', 'expense', 'A', 50000, { cat: 'food' });

    // transfer needs to_account
    expect(() => insertTx('x1', 'transfer', 'A', 100)).toThrow();
    // transfer to self
    expect(() => insertTx('x2', 'transfer', 'A', 100, { to: 'A' })).toThrow();
    // transfer with category
    expect(() =>
      insertTx('x3', 'transfer', 'A', 100, { to: 'B', cat: 'food' })
    ).toThrow();
    // valid transfer
    expect(() => insertTx('t2', 'transfer', 'A', 100, { to: 'B' })).not.toThrow();
    // expense with to_account
    expect(() => insertTx('x4', 'expense', 'A', 100, { to: 'B' })).toThrow();
    // zero amount
    expect(() => insertTx('x5', 'expense', 'A', 0)).toThrow();
    // negative amount
    expect(() => insertTx('x6', 'expense', 'A', -5)).toThrow();
    // bad date
    expect(() => insertTx('x7', 'expense', 'A', 5, { day: '2026-1-1' })).toThrow();
    // unknown account FK
    expect(() => insertTx('x8', 'expense', 'Z', 5)).toThrow();
    // refund of expense
    expect(() => insertTx('r1', 'refund', 'A', 100, { refund: 't1' })).not.toThrow();
    // refund of transfer blocked by trigger
    expect(() => insertTx('r2', 'refund', 'A', 100, { refund: 't2' })).toThrow(
      /refund must reference an expense/
    );
    // refund_of on expense
    expect(() => insertTx('x9', 'expense', 'A', 5, { refund: 't1' })).toThrow();
    // hard delete blocked by trigger
    expect(() => db.runSync("DELETE FROM transactions WHERE id='t1'")).toThrow(
      /transactions are soft-deleted only/
    );
    // delete account with txns blocked by FK RESTRICT
    expect(() => db.runSync("DELETE FROM accounts WHERE id='A'")).toThrow();

    // splits: overflow vs exact remainder
    db.runSync(
      "INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,updated_at) VALUES('s1','t1','food',30000,?)",
      [now]
    );
    expect(() =>
      db.runSync(
        "INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,updated_at) VALUES('s2','t1','food',30000,?)",
        [now]
      )
    ).toThrow(/splits exceed transaction amount/);
    expect(() =>
      db.runSync(
        "INSERT INTO transaction_splits(id,transaction_id,category_id,amount_minor,updated_at) VALUES('s3','t1','food',20000,?)",
        [now]
      )
    ).not.toThrow();

    // portfolio constraints
    db.runSync(
      "INSERT INTO instruments(id,asset_class,symbol,name,currency,created_at,updated_at) VALUES('i1','equity','NSE:X','X','INR',?,?)",
      [now, now]
    );
    expect(() =>
      db.runSync(
        "INSERT INTO portfolio_events(id,instrument_id,kind,occurred_on,created_at,updated_at) VALUES('p','i1','buy','2026-01-01',?,?)",
        [now, now]
      )
    ).toThrow();
    expect(() =>
      db.runSync(
        "INSERT INTO portfolio_events(id,instrument_id,kind,occurred_on,created_at,updated_at) VALUES('p','i1','split','2026-01-01',?,?)",
        [now, now]
      )
    ).toThrow();
    expect(() =>
      db.runSync(
        "INSERT INTO portfolio_events(id,instrument_id,kind,occurred_on,qty,unit_price,created_at,updated_at) VALUES('p1','i1','buy','2026-01-01','10.5','100.25',?,?)",
        [now, now]
      )
    ).not.toThrow();
    expect(() =>
      db.runSync(
        "INSERT INTO instruments(id,asset_class,symbol,name,currency,created_at,updated_at) VALUES('i2','equity','NSE:X','X','INR',?,?)",
        [now, now]
      )
    ).toThrow();

    // outbox duplicate op_id
    db.runSync(
      "INSERT INTO outbox(op_id,entity,entity_id,op,base_rev,created_at) VALUES('op1','transactions','t1','upsert',1,?)",
      [now]
    );
    expect(() =>
      db.runSync(
        "INSERT INTO outbox(op_id,entity,entity_id,op,base_rev,created_at) VALUES('op1','transactions','t1','upsert',1,?)",
        [now]
      )
    ).toThrow();

    // SQLite integrity & FK audit
    const ic = db.getFirstSync<{ integrity_check: string }>('PRAGMA integrity_check;');
    const fkViolations = db.getAllSync('PRAGMA foreign_key_check;');
    expect(ic?.integrity_check).toBe('ok');
    expect(fkViolations).toHaveLength(0);
  });
});
