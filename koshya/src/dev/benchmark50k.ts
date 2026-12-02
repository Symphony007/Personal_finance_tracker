import { SqlDatabase, CategoryRow } from '../db/types';
import { ChangeNotifier, defaultChangeNotifier } from '../db/changeNotifier';
import { runInTransaction } from '../db/unitOfWork';
import { ensureAccountByKindInTx } from '../db/seed';
import { SqliteTransactionsRepository } from '../repositories/sqliteTransactionsRepository';
import { IS_DEBUG } from './debugConfig';
import { breadcrumb } from './breadcrumbs';
import { uuid } from '../utils/uuid';
import { addMonths, monthKeyOf, todayLocal } from '../utils/dates';

export interface Benchmark50kResult {
  monthKey: string;
  totalRows: number;
  seededNow: number;
  aggMs: number;
  listMs: number;
}

const TARGET_BENCHMARK_ROWS = 50_000;

function nowMs(): number {
  return typeof performance !== 'undefined' && typeof performance.now === 'function'
    ? performance.now()
    : Date.now();
}

/**
 * Debug-only on-device performance timer.
 * Ensures 50,000 `is_demo=1` rows exist in SQLite inside `runInTransaction`,
 * then measures and logs month aggregate and first-page list query latencies.
 * No-op outside debug mode.
 */
export function runOnDevice50kBenchmark(
  db: SqlDatabase,
  notifier: ChangeNotifier = defaultChangeNotifier,
  forceDebug = false
): Benchmark50kResult | null {
  if (!IS_DEBUG && !forceDebug) {
    return null;
  }

  const currentMonthKey = monthKeyOf(todayLocal());
  const existingLiveCount =
    db.getFirstSync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM transactions WHERE deleted_at IS NULL'
    )?.c ?? 0;

  let seededNow = 0;
  const toInsert = Math.max(0, TARGET_BENCHMARK_ROWS - existingLiveCount);

  if (toInsert > 0) {
    const months = Array.from({ length: 12 }, (_, idx) =>
      addMonths(currentMonthKey, -idx)
    );
    const categories = db.getAllSync<CategoryRow>(
      "SELECT * FROM categories WHERE deleted_at IS NULL AND kind = 'expense' ORDER BY sort_order ASC"
    );
    const catIds = categories.map((c) => c.id);

    runInTransaction(
      db,
      (ctx) => {
        const cashAcc = ensureAccountByKindInTx(ctx, 'cash', 'Cash', 0, 1);
        for (let i = 0; i < toInsert; i++) {
          const month = months[i % months.length];
          const day = String((i % 28) + 1).padStart(2, '0');
          const kind = i % 23 === 0 ? 'income' : 'expense';
          const catId =
            kind === 'expense' && catIds.length > 0
              ? catIds[i % catIds.length]
              : null;
          const amount = 10000 + (i % 500) * 100;
          const ts = ctx.now + i;

          ctx.runSql(
            `INSERT INTO transactions (
              id, kind, status, account_id, amount_minor, currency, category_id,
              occurred_on, note, category_source, pending_categorisation, is_demo,
              rev, created_at, updated_at, deleted_at
            ) VALUES (?, ?, 'posted', ?, ?, 'INR', ?, ?, ?, 'default', 0, 1, 1, ?, ?, NULL)`,
            [
              uuid(),
              kind,
              cashAcc.id,
              amount,
              catId,
              `${month}-${day}`,
              `Bench ${i}`,
              ts,
              ts,
            ],
            ['transactions']
          );
          seededNow += 1;
        }
      },
      notifier
    );
  }

  const totalRows =
    db.getFirstSync<{ c: number }>(
      'SELECT COUNT(*) AS c FROM transactions WHERE deleted_at IS NULL'
    )?.c ?? 0;

  const repo = new SqliteTransactionsRepository(db, notifier);

  const tAgg0 = nowMs();
  repo.getMonthAggregates(currentMonthKey);
  const aggMs = nowMs() - tAgg0;

  const tList0 = nowMs();
  repo.listFirstPageByMonth(currentMonthKey, 50);
  const listMs = nowMs() - tList0;

  console.info(
    `[KoshyaBench 50k] rows=${totalRows} month=${currentMonthKey} monthAggregate=${aggMs.toFixed(
      2
    )}ms firstPageList=${listMs.toFixed(2)}ms`
  );
  breadcrumb(
    `bench50k:agg=${aggMs.toFixed(1)}ms,list=${listMs.toFixed(1)}ms`
  );

  return {
    monthKey: currentMonthKey,
    totalRows,
    seededNow,
    aggMs,
    listMs,
  };
}
