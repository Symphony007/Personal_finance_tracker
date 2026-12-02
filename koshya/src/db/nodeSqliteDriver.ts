import { SqlBindValue, SqlDatabase, SqlRunResult } from './types';

// Connection pragmas required on every SQLite connection
export const CONNECTION_PRAGMAS_SQL = `
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
`;

/**
 * Applies required connection-level PRAGMAs on any opened SqlDatabase.
 */
export function applyConnectionPragmas(db: SqlDatabase): void {
  db.execSync('PRAGMA foreign_keys=ON;');
  db.execSync('PRAGMA journal_mode=WAL;');
  db.execSync('PRAGMA synchronous=NORMAL;');
}

/**
 * Node 24 built-in `node:sqlite` DatabaseSync wrapper implementing the exact
 * SqlDatabase contract used by expo-sqlite in the app.
 */
export function createNodeSqliteDatabase(databasePath = ':memory:'): SqlDatabase {
  // Dynamically require node:sqlite so Metro bundler never tries to bundle it.
  // eslint-disable-next-line @typescript-eslint/no-require-imports
  const { DatabaseSync } = require('node:sqlite') as {
    DatabaseSync: new (path: string) => {
      exec(sql: string): void;
      prepare(sql: string): {
        run(...params: SqlBindValue[]): { changes: number | bigint; lastInsertRowid: number | bigint };
        get(...params: SqlBindValue[]): Record<string, unknown> | undefined;
        all(...params: SqlBindValue[]): Record<string, unknown>[];
      };
      close(): void;
    };
  };

  const native = new DatabaseSync(databasePath);

  const driver: SqlDatabase = {
    databasePath,

    execSync(sql: string): void {
      native.exec(sql);
    },

    runSync(sql: string, params: SqlBindValue[] = []): SqlRunResult {
      const stmt = native.prepare(sql);
      const res = stmt.run(...params);
      return {
        changes: Number(res.changes),
        lastInsertRowId: Number(res.lastInsertRowid),
      };
    },

    getFirstSync<T = Record<string, unknown>>(
      sql: string,
      params: SqlBindValue[] = []
    ): T | null {
      const stmt = native.prepare(sql);
      const row = stmt.get(...params);
      if (row === undefined || row === null) {
        return null;
      }
      return { ...row } as T;
    },

    getAllSync<T = Record<string, unknown>>(
      sql: string,
      params: SqlBindValue[] = []
    ): T[] {
      const stmt = native.prepare(sql);
      const rows = stmt.all(...params);
      return rows.map((r) => ({ ...r }) as T);
    },

    withTransactionSync<T>(fn: () => T): T {
      native.exec('BEGIN IMMEDIATE');
      try {
        const result = fn();
        native.exec('COMMIT');
        return result;
      } catch (err) {
        try {
          native.exec('ROLLBACK');
        } catch {
          // SQLite may have auto-rolled back on certain constraint/IO errors.
        }
        throw err;
      }
    },

    async withExclusiveTransactionAsync<T>(
      fn: (txDb: SqlDatabase) => Promise<T>
    ): Promise<T> {
      native.exec('BEGIN IMMEDIATE');
      try {
        const result = await fn(driver);
        native.exec('COMMIT');
        return result;
      } catch (err) {
        try {
          native.exec('ROLLBACK');
        } catch {
          // SQLite may have auto-rolled back.
        }
        throw err;
      }
    },

    closeSync(): void {
      native.close();
    },
  };

  applyConnectionPragmas(driver);
  return driver;
}
