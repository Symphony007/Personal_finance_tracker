import { openDatabaseSync, type SQLiteDatabase } from 'expo-sqlite';
import { Directory, File, Paths } from 'expo-file-system';
import { SqlBindValue, SqlDatabase, SqlRunResult } from './types';

export const DB_FILENAME = 'koshya.db';
export const PREMIGRATE_FILENAME = 'koshya.db.premigrate';
export const SQLITE_DIR_NAME = 'SQLite';

/**
 * Validates that a URI string is an absolute file:// URI.
 */
export function assertAbsoluteFileUri(uri: string, label = 'path'): string {
  if (typeof uri !== 'string' || !/^file:\/\/\/?/.test(uri)) {
    throw new Error(
      `Expected absolute file:// URI for ${label}, received "${String(uri)}"`
    );
  }
  return uri;
}

/**
 * Converts a `file://` URI (or File) into a local filesystem path for SQLite C SQL
 * statements such as `VACUUM INTO '...'`. Rejects non-file:// URIs.
 */
export function fileUriToLocalPath(fileOrUri: File | string): string {
  const uri = typeof fileOrUri === 'string' ? fileOrUri : fileOrUri.uri;
  assertAbsoluteFileUri(uri, 'VACUUM INTO target');
  let raw = uri;
  if (raw.startsWith('file:///') && /^file:\/\/\/[A-Za-z]:/.test(raw)) {
    // Windows: file:///C:/dir/file -> C:/dir/file
    raw = raw.slice(8);
  } else if (raw.startsWith('file://')) {
    // POSIX / Android / iOS: file:///data/... -> /data/...
    raw = raw.slice(7);
  }
  return decodeURIComponent(raw);
}

/**
 * Returns the persistent SQLite directory as an expo-file-system Directory
 * backed by an absolute `file://` URI built from `Paths.document`.
 * Never uses the bare `defaultDatabaseDirectory` string.
 */
export function getDatabaseDirectory(): Directory {
  const dir = new Directory(Paths.document, SQLITE_DIR_NAME);
  assertAbsoluteFileUri(dir.uri, 'database directory');
  return dir;
}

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
      // BEGIN IMMEDIATE acquires the SQLite write lock up-front on the single connection
      expoDb.execSync('BEGIN IMMEDIATE;');
      try {
        const result = fn();
        expoDb.execSync('COMMIT;');
        return result;
      } catch (err) {
        try {
          expoDb.execSync('ROLLBACK;');
        } catch {
          // SQLite may have auto-rolled back; preserve the original error.
        }
        throw err;
      }
    },

    async withExclusiveTransactionAsync<T>(
      fn: (txDb: SqlDatabase) => Promise<T>
    ): Promise<T> {
      let result!: T;
      await expoDb.withExclusiveTransactionAsync(async (txn) => {
        // withExclusiveTransactionAsync opens a dedicated Transaction connection;
        // enforce foreign_keys=ON on that connection before running statements.
        txn.execSync('PRAGMA foreign_keys=ON;');
        const wrappedTxn = wrapExpoDatabase(txn);
        result = await fn(wrappedTxn);
      });
      return result;
    },

    closeSync(): void {
      expoDb.closeSync();
    },
  };
}

/**
 * Opens the single Koshya database (`koshya.db`) inside `getDatabaseDirectory()`
 * (absolute `file://` URI) with connection PRAGMAs enforced.
 */
export function openKoshyaExpoDatabase(
  databaseName = DB_FILENAME,
  directory: Directory | string = getDatabaseDirectory()
): { sqlDb: SqlDatabase; rawDb: SQLiteDatabase; dbDirectory: Directory } {
  const dir = directory instanceof Directory ? directory : new Directory(directory);
  assertAbsoluteFileUri(dir.uri, 'openKoshyaExpoDatabase directory');
  if (databaseName !== ':memory:' && !dir.exists) {
    dir.create({ intermediates: true, idempotent: true });
  }
  const rawDb = openDatabaseSync(databaseName, undefined, dir.uri);
  applyExpoConnectionPragmas(rawDb);
  return {
    sqlDb: wrapExpoDatabase(rawDb),
    rawDb,
    dbDirectory: dir,
  };
}
