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
  assertAbsoluteFileUri,
  DB_FILENAME,
  fileUriToLocalPath,
  getDatabaseDirectory,
  openKoshyaExpoDatabase,
  PREMIGRATE_FILENAME,
} from './driver';
import { bindOrVerifyOwner } from './meta';
import { resetSettingsCache } from '../settings/settingsStore';
import {
  bootstrapDatabase,
  BootstrapStep,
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
import { breadcrumb } from '../dev/breadcrumbs';

export type DbBootStatus =
  | 'uninitialized'
  | 'ready'
  | 'too_new'
  | 'corrupted'
  | 'migration_failed'
  | 'error';

export type DbStartupStep =
  | 'open-database'
  | 'create-backup-adapter'
  | BootstrapStep;

export interface DbBootState {
  status: DbBootStatus;
  error: Error | null;
  failedStep?: DbStartupStep;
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
 * Resets module state (primarily for Retry and unit testing).
 * Does NOT delete or touch koshya.db on disk.
 */
export function resetDatabaseServiceForTest(): void {
  try {
    activeDb?.closeSync();
  } catch {}
  activeDb = null;
  activeRepo = null;
  bootState = { status: 'uninitialized', error: null };
}

/**
 * Deletes `koshya.db` (plus `-wal`, `-shm`, `.premigrate`), re-initializes a
 * clean schema v2 database, and binds `owner_user_id` to `newOwnerUserId`.
 * Only called after explicit user confirmation on OwnerMismatchError recovery.
 */
export function wipeDatabaseAndBindOwner(newOwnerUserId: string): DbBootState {
  if (activeDb) {
    try {
      activeDb.closeSync();
    } catch {}
  }
  activeDb = null;
  activeRepo = null;
  bootState = { status: 'uninitialized', error: null };

  const dbDir = getDatabaseDirectory();
  for (const name of [
    DB_FILENAME,
    `${DB_FILENAME}-wal`,
    `${DB_FILENAME}-shm`,
    PREMIGRATE_FILENAME,
  ]) {
    const f = new File(dbDir, name);
    if (f.exists) {
      f.delete();
    }
  }

  resetSettingsCache();
  const nextState = initializeDatabase();
  if (nextState.status === 'ready') {
    bindOrVerifyOwner(getDatabaseOrThrow(), newOwnerUserId, defaultChangeNotifier);
  }
  return nextState;
}

/**
 * Initializes the single `koshya.db` connection, runs safety checks & migrations,
 * and prepares the singleton SqliteTransactionsRepository.
 * Never deletes or overwrites `koshya.db` on any error.
 */
export function initializeDatabase(): DbBootState {
  if (bootState.status === 'ready' && activeDb && activeRepo) {
    return bootState;
  }

  // Close any stale handle before retrying startup
  if (activeDb) {
    try {
      activeDb.closeSync();
    } catch {}
    activeDb = null;
    activeRepo = null;
  }

  let currentStep: DbStartupStep = 'open-database';
  let dbHandle: SqlDatabase | null = null;

  try {
    breadcrumb(`db-init:${currentStep}`);
    const dbDir = getDatabaseDirectory();
    const { sqlDb } = openKoshyaExpoDatabase(DB_FILENAME, dbDir);
    dbHandle = sqlDb;

    currentStep = 'create-backup-adapter';
    breadcrumb(`db-init:${currentStep}`);
    const backupAdapter = createExpoFileBackupAdapter(dbDir, DB_FILENAME);

    bootstrapDatabase(sqlDb, {
      appVersion: getAppVersionString(),
      backupAdapter,
      notifier: defaultChangeNotifier,
      seedInitialData: true,
      onStep: (step) => {
        currentStep = step;
      },
    });

    activeDb = sqlDb;
    activeRepo = new SqliteTransactionsRepository(sqlDb, defaultChangeNotifier);
    bootState = { status: 'ready', error: null };
    notifyBootListeners();
    return bootState;
  } catch (err) {
    breadcrumb(`db-init:failed:${currentStep}`);
    const normalizedErr = err instanceof Error ? err : new Error(String(err));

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
        failedStep: currentStep,
        dbVersion: err.dbVersion,
        appSchemaVersion: err.appVersion,
      };
    } else if (err instanceof DatabaseCorruptionError) {
      // Keep handle around only for read-only recovery export if needed
      activeDb = dbHandle;
      activeRepo = null;
      bootState = {
        status: 'corrupted',
        error: err,
        failedStep: currentStep,
      };
    } else if (err instanceof MigrationFailedError) {
      activeDb = dbHandle;
      activeRepo = null;
      bootState = {
        status: 'migration_failed',
        error: err,
        failedStep: currentStep,
      };
    } else {
      try {
        dbHandle?.closeSync();
      } catch {}
      activeDb = null;
      activeRepo = null;
      bootState = {
        status: 'error',
        error: normalizedErr,
        failedStep: currentStep,
      };
    }
    notifyBootListeners();
    return bootState;
  }
}

/**
 * Exports unencrypted JSON v2 backup (or readable recovery dump if DB is damaged)
 * via a cache temp file (`file://` URI from Paths.cache) and the native share sheet.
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
  assertAbsoluteFileUri(file.uri, 'export json file');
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
 * (`file://` URI built from `Paths.cache`, never copying live WAL files directly).
 */
export async function shareSqliteSnapshot(): Promise<string> {
  const db = getDatabaseOrThrow();
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const tempFile = new File(Paths.cache, `koshya-snapshot-${stamp}.db`);
  assertAbsoluteFileUri(tempFile.uri, 'export snapshot file');
  if (tempFile.exists) {
    tempFile.delete();
  }
  const localPath = fileUriToLocalPath(tempFile);
  vacuumIntoSnapshot(db, localPath);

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
