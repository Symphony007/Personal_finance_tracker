/// <reference types="jest" />
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { bootstrapDatabase } from '../src/db/bootstrap';
import { ChangeNotifier } from '../src/db/changeNotifier';
import { findAccountByKind } from '../src/db/seed';
import { runOnDevice50kBenchmark } from '../src/dev/benchmark50k';
import { SqliteTransactionsRepository } from '../src/repositories/sqliteTransactionsRepository';

describe('Performance benchmark on 50,000 SQLite transactions', () => {
  test('month aggregate query and first-page list query each run under 50 ms on 50,000 transactions', () => {
    const db = createNodeSqliteDatabase(':memory:');
    bootstrapDatabase(db, { appVersion: '1.0.0' });
    const repo = new SqliteTransactionsRepository(db);

    const now = 1_700_000_000_000;
    const months = [
      '2026-01',
      '2026-02',
      '2026-03',
      '2026-04',
      '2026-05',
      '2026-06',
      '2026-07',
      '2026-08',
      '2026-09',
      '2026-10',
      '2026-11',
      '2026-12',
    ];
    const cash = findAccountByKind(db, 'cash')!;
    const expenseCats = db.getAllSync<{ id: string }>(
      "SELECT id FROM categories WHERE kind = 'expense' AND deleted_at IS NULL"
    );
    const incomeCat = db.getFirstSync<{ id: string }>(
      "SELECT id FROM categories WHERE kind = 'income' AND deleted_at IS NULL"
    )!;
    const catIds = expenseCats.map((c) => c.id);

    // Seed 50,000 transactions inside one bulk transaction
    db.withTransactionSync(() => {
      for (let i = 0; i < 50_000; i++) {
        const month = months[i % months.length];
        const day = String((i % 28) + 1).padStart(2, '0');
        const kind = i % 23 === 0 ? 'income' : 'expense';
        const cat = kind === 'income' ? incomeCat.id : catIds[i % catIds.length];
        db.runSync(
          `INSERT INTO transactions (
            id, kind, status, account_id, amount_minor, currency, category_id,
            occurred_on, note, rev, created_at, updated_at
          ) VALUES (?, ?, 'posted', ?, ?, 'INR', ?, ?, ?, 1, ?, ?)`,
          [
            `tx-perf-${String(i).padStart(6, '0')}`,
            kind,
            cash.id,
            10000 + (i % 500) * 100,
            cat,
            `${month}-${day}`,
            `Item ${i}`,
            now + i,
            now + i,
          ]
        );
      }
    });

    const countRow = db.getFirstSync<{ c: number }>('SELECT COUNT(*) AS c FROM transactions');
    expect(countRow?.c).toBe(50_000);

    // Warm statement parse/page cache and measure query times
    repo.getMonthAggregates('2026-12');
    repo.listFirstPageByMonth('2026-12', 50);

    const t0 = performance.now();
    const agg = repo.getMonthAggregates('2026-12');
    const aggMs = performance.now() - t0;

    const t1 = performance.now();
    const firstPage = repo.listFirstPageByMonth('2026-12', 50);
    const listMs = performance.now() - t1;

    console.info(
      `[Perf 50k txns] monthAggregate=${aggMs.toFixed(2)}ms (spent=${agg.netSpentMinor}, income=${agg.incomeTotalMinor}), firstPage50=${listMs.toFixed(2)}ms (rows=${firstPage.length})`
    );

    expect(firstPage).toHaveLength(50);
    expect(agg.expenseTotalMinor).toBeGreaterThan(0);
    expect(aggMs).toBeLessThan(50);
    expect(listMs).toBeLessThan(50);

    db.closeSync();
  });

  test('debug-only on-device 50k benchmark helper seeds demo rows and logs aggregate + first-page times', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });

    const infoSpy = jest.spyOn(console, 'info').mockImplementation(() => {});
    try {
      const result = runOnDevice50kBenchmark(db, notifier, true);
      expect(result).not.toBeNull();
      expect(result!.totalRows).toBe(50_000);
      expect(result!.seededNow).toBe(50_000);
      expect(result!.aggMs).toBeLessThan(50);
      expect(result!.listMs).toBeLessThan(50);
      const demoCount = db.getFirstSync<{ c: number }>(
        'SELECT COUNT(*) AS c FROM transactions WHERE is_demo = 1'
      )?.c;
      expect(demoCount).toBe(50_000);
      expect(infoSpy).toHaveBeenCalledWith(expect.stringContaining('[KoshyaBench 50k]'));
    } finally {
      infoSpy.mockRestore();
      db.closeSync();
    }
  });
});
