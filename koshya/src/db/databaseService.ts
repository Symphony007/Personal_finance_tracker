import Constants from 'expo-constants';
import { File, Paths } from 'expo-file-system';
import * as Sharing from 'expo-sharing';
import {
  DatabaseCorruptionError,
  DatabaseTooNewError,
  MigrationFailedError,
  SqlDatabase,
} from './types';
import {
  DB_FILENAME,
  getDefaultDbDirectory,
  openKoshyaExpoDatabase,
} from './driver';
import {
  bootstrapDatabase,
  createExpoFileBackupAdapter,
} from './bootstrap';
import { defaultChangeNotifier } from './changeNotifier';
import { SqliteTransactionsRepository } from '../repositories/sqliteTransactionsRepository';
import {
  exportJsonV2,
  exportReadableDataV2,
  importJsonV2,
  ImportSummary,
  vacuumIntoSnapshot,
} from './exportImport';

export type DbBootStatus =
  | 'uninitialized'
  | 'ready'
  | 'too_new'
  | 'corrupted'
  | 'migration_failed'
  | 'error';

export interface DbBootState {
  status: DbBootStatus;
  error: Error | null;
  dbVersion?: number;
  appSchemaVersion?: number;
}

let activeDb: SqlDatabase | null = null;
let activeRepo: SqliteTransactionsRepository | null = null;
let bootState: DbBootState = { status: 'uninitialized', error: null };
const bootListeners = new Set<() => void>();

function notifyBootListeners(): void {
  for (const listener of bootListeners) {
    try {
      listener();
    } catch {}
  }
}

export function subscribeBootState(listener: () => void): () => void {
  bootListeners.add(listener);
  return () => {
    bootListeners.delete(listener);
  };
}

export function getBootState(): DbBootState {
  return bootState;
}

export function getDatabaseOrThrow(): SqlDatabase {
  if (!activeDb || bootState.status !== 'ready') {
    throw bootState.error ?? new Error('SQLite database is not initialized.');
  }
  return activeDb;
}

export function getTransactionsRepository(): SqliteTransactionsRepository {
  if (!activeRepo || bootState.status !== 'ready') {
    throw bootState.error ?? new Error('Transactions repository is not ready.');
  }
  return activeRepo;
}

function getAppVersionString(): string {
  return Constants.expoConfig?.version ?? '1.0.0';
}

/**
 * Initializes the single `koshya.db` connection, runs safety checks & migrations,
 * and prepares the singleton SqliteTransactionsRepository.
 */
export function initializeDatabase(): DbBootState {
  if (bootState.status === 'ready' && activeDb && activeRepo) {
    return bootState;
  }

  let dbHandle: SqlDatabase | null = null;
  try {
    const { sqlDb } = openKoshyaExpoDatabase(DB_FILENAME);
    dbHandle = sqlDb;

    const dbDir = getDefaultDbDirectory();
    const backupAdapter = dbDir
      ? createExpoFileBackupAdapter(dbDir, DB_FILENAME)
      : undefined;

    bootstrapDatabase(sqlDb, {
      appVersion: getAppVersionString(),
      backupAdapter,
      notifier: defaultChangeNotifier,
      seedInitialData: true,
    });

    activeDb = sqlDb;
    activeRepo = new SqliteTransactionsRepository(sqlDb, defaultChangeNotifier);
    bootState = { status: 'ready', error: null };
    notifyBootListeners();
    return bootState;
  } catch (err) {
    if (err instanceof DatabaseTooNewError) {
      // Never write anything; close immediately and keep activeDb null
      try {
        dbHandle?.closeSync();
      } catch {}
      activeDb = null;
      activeRepo = null;
      bootState = {
        status: 'too_new',
        error: err,
        dbVersion: err.dbVersion,
        appSchemaVersion: err.appVersion,
      };
    } else if (err instanceof DatabaseCorruptionError) {
      // Keep handle around only for read-only recovery export if needed
      activeDb = dbHandle;
      activeRepo = null;
      bootState = { status: 'corrupted', error: err };
    } else if (err instanceof MigrationFailedError) {
      activeDb = dbHandle;
      activeRepo = null;
      bootState = { status: 'migration_failed', error: err };
    } else {
      activeDb = null;
      activeRepo = null;
      bootState = {
        status: 'error',
        error: err instanceof Error ? err : new Error(String(err)),
      };
    }
    notifyBootListeners();
    return bootState;
  }
}

/**
 * Exports unencrypted JSON v2 backup (or readable recovery dump if DB is damaged)
 * via a cache temp file and the native share sheet.
 */
export async function shareJsonExport(): Promise<{
  fileUri: string;
  warnings: string[];
}> {
  const db = activeDb ?? openKoshyaExpoDatabase(DB_FILENAME).sqlDb;
  const payload =
    bootState.status === 'ready' ? exportJsonV2(db) : exportReadableDataV2(db);

  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const file = new File(Paths.cache, `koshya-backup-${stamp}.json`);
  await file.write(JSON.stringify(payload, null, 2));

  if (await Sharing.isAvailableAsync()) {
    await Sharing.shareAsync(file.uri, {
      dialogTitle: 'Export Koshya backup (unencrypted JSON)',
      mimeType: 'application/json',
    });
  }

  return {
    fileUri: file.uri,
    warnings: payload.recoveryWarnings ?? [],
  };
}

/**
 * Exports a consistent SQLite snapshot using `VACUUM INTO` a cache temp file
 * (never copies live WAL files directly) and shares it.
 */
export async function shareSqliteSnapshot(): Promise<string> {
  const db = getDatabaseOrThrow();
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const tempFile = new File(Paths.cache, `koshya-snapshot-${stamp}.db`);
  if (tempFile.exists) {
    tempFile.delete();
  }
  const fsPath =
    tempFile.uri.startsWith('file:///') && /^file:\/\/\/[A-Za-z]:/.test(tempFile.uri)
      ? tempFile.uri.slice(8)
      : tempFile.uri.replace(/^file:\/\//, '');
  vacuumIntoSnapshot(db, fsPath);

  if (await Sharing.isAvailableAsync()) {
    await Sharing.shareAsync(tempFile.uri, {
      dialogTitle: 'Export Koshya SQLite snapshot (unencrypted)',
      mimeType: 'application/x-sqlite3',
    });
  }

  return tempFile.uri;
}

/**
 * Validates and imports a JSON v2 backup string into the active database.
 */
export function importJsonBackupText(jsonText: string): ImportSummary {
  const parsed: unknown = JSON.parse(jsonText);
  const db = getDatabaseOrThrow();
  return importJsonV2(db, parsed, defaultChangeNotifier);
}
