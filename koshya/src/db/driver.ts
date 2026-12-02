import {
  openDatabaseSync,
  defaultDatabaseDirectory,
  type SQLiteDatabase,
} from 'expo-sqlite';
import { SqlBindValue, SqlDatabase, SqlRunResult } from './types';

export const DB_FILENAME = 'koshya.db';
export const PREMIGRATE_FILENAME = 'koshya.db.premigrate';

/**
 * Applies required PRAGMA settings on every SQLite connection.
 */
export function applyExpoConnectionPragmas(db: SQLiteDatabase | SqlDatabase): void {
  db.execSync('PRAGMA foreign_keys=ON;');
  db.execSync('PRAGMA journal_mode=WAL;');
  db.execSync('PRAGMA synchronous=NORMAL;');
}

/**
 * Wraps an expo-sqlite SQLiteDatabase in the shared SqlDatabase contract.
 */
export function wrapExpoDatabase(expoDb: SQLiteDatabase): SqlDatabase {
  return {
    databasePath: expoDb.databasePath,

    execSync(sql: string): void {
      expoDb.execSync(sql);
    },

    runSync(sql: string, params: SqlBindValue[] = []): SqlRunResult {
      const res = expoDb.runSync(sql, params);
      return {
        changes: res.changes,
        lastInsertRowId: res.lastInsertRowId,
      };
    },

    getFirstSync<T = Record<string, unknown>>(
      sql: string,
      params: SqlBindValue[] = []
    ): T | null {
      return expoDb.getFirstSync<T>(sql, params);
    },

    getAllSync<T = Record<string, unknown>>(
      sql: string,
      params: SqlBindValue[] = []
    ): T[] {
      return expoDb.getAllSync<T>(sql, params);
    },

    withTransactionSync<T>(fn: () => T): T {
      let result!: T;
      expoDb.withTransactionSync(() => {
        result = fn();
      });
      return result;
    },

    closeSync(): void {
      expoDb.closeSync();
    },
  };
}

/**
 * Opens the single Koshya database (`koshya.db`) with connection PRAGMAs enforced.
 */
export function openKoshyaExpoDatabase(
  databaseName = DB_FILENAME,
  directory?: string
): { sqlDb: SqlDatabase; rawDb: SQLiteDatabase } {
  const rawDb = openDatabaseSync(databaseName, undefined, directory);
  applyExpoConnectionPragmas(rawDb);
  return {
    sqlDb: wrapExpoDatabase(rawDb),
    rawDb,
  };
}

export function getDefaultDbDirectory(): string {
  return String(defaultDatabaseDirectory ?? '');
}
