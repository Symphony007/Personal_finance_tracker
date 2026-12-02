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
  /**
   * Convenience helper to bump rev, write transaction_revisions, and write outbox
   * inside the same active transaction.
   */
  recordTransactionChange(params: {
    action: RevisionAction;
    row: TransactionRow;
    baseRev: number;
  }): void;
}

/**
 * The ONLY supported write entry point for Koshya SQLite data.
 *
 * Inside a single SQLite transaction (`BEGIN IMMEDIATE` .. `COMMIT`):
 * - Executes `fn(ctx)` which performs data writes, bumps `rev`, records
 *   `transaction_revisions`, and inserts `outbox` entries.
 * - Rolls back completely if any statement or step inside `fn` throws.
 * - Emits ONE table-level notification to `notifier` ONLY AFTER `COMMIT`.
 */
export function runInTransaction<T>(
  db: SqlDatabase,
  fn: (ctx: UnitOfWorkContext) => T,
  notifier: ChangeNotifier = defaultChangeNotifier
): T {
  const touchedTables = new Set<string>();
  const now = Date.now();

  const result = db.withTransactionSync(() => {
    const ctx: UnitOfWorkContext = {
      db,
      now,

      touch(tableName: string) {
        touchedTables.add(tableName);
      },

      runSql(
        sql: string,
        params: SqlBindValue[] = [],
        tables: string[] = []
      ): SqlRunResult {
        const res = db.runSync(sql, params);
        for (const t of tables) {
          touchedTables.add(t);
        }
        return res;
      },

      recordTransactionRevision(input: TransactionRevisionInput): void {
        db.runSync(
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
        db.runSync(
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
        // Whenever a transaction changes, account balances also change conceptually,
        // though screens subscribed to 'transactions' or ['transactions', 'accounts'] re-query cleanly.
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

    return fn(ctx);
  });

  // Only reached if COMMIT succeeded. Emit once with all touched table names.
  if (touchedTables.size > 0) {
    notifier.emit(touchedTables);
  }

  return result;
}
