import { ChangeNotifier, defaultChangeNotifier } from './changeNotifier';
import {
  OutboxOp,
  RevisionAction,
  SqlBindValue,
  SqlDatabase,
  SqlRunResult,
  TransactionRow,
} from './types';
import { uuid } from '../utils/uuid';

export interface OutboxEntryInput {
  entity: string;
  entity_id: string;
  op: OutboxOp;
  base_rev: number;
  payload: unknown;
}

export interface TransactionRevisionInput {
  transaction_id: string;
  rev: number;
  action: RevisionAction;
  snapshot: TransactionRow | Record<string, unknown>;
  at?: number;
}

export interface UnitOfWorkContext {
  readonly db: SqlDatabase;
  readonly now: number;
  touch(tableName: string): void;
  runSql(sql: string, params?: SqlBindValue[], touchedTables?: string[]): SqlRunResult;
  recordTransactionRevision(input: TransactionRevisionInput): void;
  enqueueOutbox(input: OutboxEntryInput): void;
  recordTransactionChange(params: {
    action: RevisionAction;
    row: TransactionRow;
    baseRev: number;
  }): void;
}

// Re-entrancy guard for synchronous transactions on the single shared connection
const activeSyncTxDbs = new WeakSet<SqlDatabase>();

// Per-connection async mutex queue ensuring overlapping async writes serialize cleanly
const asyncTxQueueByDb = new WeakMap<SqlDatabase, Promise<void>>();

function createUnitOfWorkContext(
  txDb: SqlDatabase,
  now: number,
  touchedTables: Set<string>
): UnitOfWorkContext {
  const ctx: UnitOfWorkContext = {
    db: txDb,
    now,

    touch(tableName: string) {
      touchedTables.add(tableName);
    },

    runSql(
      sql: string,
      params: SqlBindValue[] = [],
      tables: string[] = []
    ): SqlRunResult {
      const res = txDb.runSync(sql, params);
      for (const t of tables) {
        touchedTables.add(t);
      }
      return res;
    },

    recordTransactionRevision(input: TransactionRevisionInput): void {
      txDb.runSync(
        `INSERT INTO transaction_revisions (transaction_id, rev, action, snapshot_json, at)
         VALUES (?, ?, ?, ?, ?)`,
        [
          input.transaction_id,
          input.rev,
          input.action,
          JSON.stringify(input.snapshot),
          input.at ?? now,
        ]
      );
      touchedTables.add('transaction_revisions');
    },

    enqueueOutbox(input: OutboxEntryInput): void {
      txDb.runSync(
        `INSERT INTO outbox (op_id, entity, entity_id, op, base_rev, payload_json, created_at, attempts, state)
         VALUES (?, ?, ?, ?, ?, ?, ?, 0, 'pending')`,
        [
          uuid(),
          input.entity,
          input.entity_id,
          input.op,
          input.base_rev,
          input.payload === null || input.payload === undefined
            ? null
            : JSON.stringify(input.payload),
          now,
        ]
      );
      touchedTables.add('outbox');
    },

    recordTransactionChange({ action, row, baseRev }): void {
      touchedTables.add('transactions');
      ctx.recordTransactionRevision({
        transaction_id: row.id,
        rev: row.rev,
        action,
        snapshot: row,
        at: row.updated_at,
      });
      ctx.enqueueOutbox({
        entity: 'transactions',
        entity_id: row.id,
        op: action === 'delete' ? 'delete' : 'upsert',
        base_rev: baseRev,
        payload: row,
      });
    },
  };
  return ctx;
}

/**
 * The ONLY synchronous write entry point for Koshya SQLite data.
 *
 * All app writes share one connection, acquire `BEGIN IMMEDIATE`, forbid
 * re-entrant overlapping calls via `activeSyncTxDbs`, commit atomically, and
 * emit ONE table-level notification AFTER COMMIT.
 */
export function runInTransaction<T>(
  db: SqlDatabase,
  fn: (ctx: UnitOfWorkContext) => T,
  notifier: ChangeNotifier = defaultChangeNotifier
): T {
  if (activeSyncTxDbs.has(db)) {
    throw new Error(
      'Overlapping synchronous transaction detected on the same SQLite connection.'
    );
  }

  const touchedTables = new Set<string>();
  const now = Date.now();
  activeSyncTxDbs.add(db);

  let result!: T;
  try {
    result = db.withTransactionSync(() => {
      const ctx = createUnitOfWorkContext(db, now, touchedTables);
      return fn(ctx);
    });
  } finally {
    activeSyncTxDbs.delete(db);
  }

  if (touchedTables.size > 0) {
    notifier.emit(touchedTables);
  }

  return result;
}

/**
 * Asynchronous exclusive transaction entry point built on expo-sqlite's
 * `withExclusiveTransactionAsync` and serialized per-connection so overlapping
 * async writers can never interleave statements, revisions, or outbox rows.
 */
export async function runExclusiveTransactionAsync<T>(
  db: SqlDatabase,
  fn: (ctx: UnitOfWorkContext) => Promise<T>,
  notifier: ChangeNotifier = defaultChangeNotifier
): Promise<T> {
  const prevTail = asyncTxQueueByDb.get(db) ?? Promise.resolve();

  let releaseCurrent!: () => void;
  const currentDone = new Promise<void>((resolve) => {
    releaseCurrent = resolve;
  });
  const chainedTail = prevTail.then(() => currentDone);
  asyncTxQueueByDb.set(db, chainedTail);

  await prevTail;

  try {
    const touchedTables = new Set<string>();
    const now = Date.now();

    const executeExclusive = async (txDb: SqlDatabase): Promise<T> => {
      if (activeSyncTxDbs.has(db)) {
        throw new Error('Cannot start async exclusive transaction while sync transaction is active.');
      }
      activeSyncTxDbs.add(txDb);
      try {
        const ctx = createUnitOfWorkContext(txDb, now, touchedTables);
        return await fn(ctx);
      } finally {
        activeSyncTxDbs.delete(txDb);
      }
    };

    const result = db.withExclusiveTransactionAsync
      ? await db.withExclusiveTransactionAsync(executeExclusive)
      : db.withTransactionSync(() => {
          throw new Error('withExclusiveTransactionAsync is unavailable on this driver.');
        });

    if (touchedTables.size > 0) {
      notifier.emit(touchedTables);
    }

    return result;
  } finally {
    releaseCurrent();
  }
}
