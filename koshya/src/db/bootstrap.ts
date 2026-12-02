import { File, Directory } from 'expo-file-system';
import {
  DatabaseCorruptionError,
  DatabaseTooNewError,
  MigrationFailedError,
  SqlDatabase,
} from './types';
import {
  APP_SCHEMA_VERSION,
  MIGRATIONS,
  Migration,
} from './migrations/0001_v2';
import {
  assertAbsoluteFileUri,
  DB_FILENAME,
  PREMIGRATE_FILENAME,
} from './driver';
import { uuid } from '../utils/uuid';
import { seedInitialDataIfEmpty } from './seed';
import { ChangeNotifier, defaultChangeNotifier } from './changeNotifier';
import { breadcrumb } from '../dev/breadcrumbs';

export type BootstrapStep =
  | 'read-schema-version'
  | 'downgrade-check'
  | 'premigrate-copy'
  | 'migrate'
  | 'premigrate-restore'
  | 'premigrate-cleanup'
  | 'quick-check'
  | 'seed-meta'
  | 'seed-initial-data';

export interface FileBackupAdapter {
  dbFileExists(): boolean;
  premigrateExists(): boolean;
  copyDbToPremigrate(): void;
  restoreDbFromPremigrate(): void;
  deletePremigrate(): void;
}

export function createExpoFileBackupAdapter(
  dbDirectory: Directory | string,
  dbFilename = DB_FILENAME
): FileBackupAdapter {
  const dir =
    dbDirectory instanceof Directory
      ? dbDirectory
      : new Directory(assertAbsoluteFileUri(dbDirectory, 'backup directory'));
  assertAbsoluteFileUri(dir.uri, 'backup directory');

  const dbFile = new File(dir, dbFilename);
  const premigrateFile = new File(dir, PREMIGRATE_FILENAME);
  assertAbsoluteFileUri(dbFile.uri, 'dbFile');
  assertAbsoluteFileUri(premigrateFile.uri, 'premigrateFile');

  return {
    dbFileExists: () => dbFile.exists,
    premigrateExists: () => premigrateFile.exists,
    copyDbToPremigrate: () => {
      if (dbFile.exists) {
        if (!dir.exists) {
          dir.create({ intermediates: true, idempotent: true });
        }
        dbFile.copySync(premigrateFile, { overwrite: true });
      }
    },
    restoreDbFromPremigrate: () => {
      if (premigrateFile.exists) {
        if (!dir.exists) {
          dir.create({ intermediates: true, idempotent: true });
        }
        premigrateFile.copySync(dbFile, { overwrite: true });
      }
    },
    deletePremigrate: () => {
      if (premigrateFile.exists) {
        premigrateFile.delete();
      }
    },
  };
}

export interface BootstrapOptions {
  /** Current app binary/package version for once-per-version quick_check gating */
  appVersion: string;
  /** Target schema version supported by this app build (defaults to APP_SCHEMA_VERSION) */
  targetSchemaVersion?: number;
  /** Migration list override (for migration tests) */
  migrations?: readonly Migration[];
  /** File backup adapter (for premigrate copy / restore / cleanup) */
  backupAdapter?: FileBackupAdapter;
  /** Change notifier */
  notifier?: ChangeNotifier;
  /** Optional opener callback if backup restore requires closing & reopening the handle */
  onReopenAfterRestore?: () => void;
  /** Whether to seed default categories and Cash account on first run */
  seedInitialData?: boolean;
  /** Override quick_check runner (used in tests to simulate SQLITE_CORRUPT) */
  runQuickCheck?: (db: SqlDatabase) => { ok: boolean; detail: string };
  /** Step progress hook for diagnostics & recovery UI */
  onStep?: (step: BootstrapStep) => void;
}

export function readCurrentSchemaVersion(db: SqlDatabase): number {
  try {
    const hasMeta = db.getFirstSync<{ name: string }>(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='meta'"
    );
    if (!hasMeta) {
      return 0;
    }
    const row = db.getFirstSync<{ value: string }>(
      "SELECT value FROM meta WHERE key = 'schema_version'"
    );
    if (!row) {
      return 0;
    }
    const parsed = parseInt(row.value, 10);
    return Number.isFinite(parsed) ? parsed : 0;
  } catch (err) {
    const msg = err instanceof Error ? err.message : String(err);
    if (msg.toLowerCase().includes('corrupt') || msg.toLowerCase().includes('malformed')) {
      throw new DatabaseCorruptionError(msg);
    }
    throw err;
  }
}

function defaultRunQuickCheck(db: SqlDatabase): { ok: boolean; detail: string } {
  try {
    const rows = db.getAllSync<{ quick_check: string }>('PRAGMA quick_check;');
    if (rows.length === 1 && rows[0]?.quick_check === 'ok') {
      return { ok: true, detail: 'ok' };
    }
    return {
      ok: false,
      detail: rows.map((r) => r.quick_check).join('; ') || 'unknown quick_check failure',
    };
  } catch (err) {
    return {
      ok: false,
      detail: err instanceof Error ? err.message : String(err),
    };
  }
}

function executeMigrationSql(db: SqlDatabase, sql: string): void {
  db.execSync(sql);
}

function ensureFirstRunMeta(db: SqlDatabase): void {
  const defaults: Array<[string, string]> = [
    ['device_id', uuid()],
    ['install_id', uuid()],
    ['base_currency', 'INR'],
  ];

  db.withTransactionSync(() => {
    for (const [key, defaultValue] of defaults) {
      const existing = db.getFirstSync<{ value: string }>(
        'SELECT value FROM meta WHERE key = ?',
        [key]
      );
      if (!existing) {
        db.runSync('INSERT INTO meta (key, value) VALUES (?, ?)', [key, defaultValue]);
      }
    }
  });
}

/**
 * Runs startup safety checks, forward-only transactional migrations,
 * pre-migration copy & next-launch cleanup, quick_check once per app version,
 * and first-run seeding.
 */
export function bootstrapDatabase(
  db: SqlDatabase,
  options: BootstrapOptions
): {
  schemaVersion: number;
  migrated: boolean;
  quickCheckRan: boolean;
  deletedPremigrate: boolean;
} {
  const targetSchemaVersion = options.targetSchemaVersion ?? APP_SCHEMA_VERSION;
  const migrations = options.migrations ?? MIGRATIONS;
  const notifier = options.notifier ?? defaultChangeNotifier;
  const backupAdapter = options.backupAdapter;
  const quickCheckFn = options.runQuickCheck ?? defaultRunQuickCheck;

  const enterStep = (step: BootstrapStep) => {
    breadcrumb(`db-init:${step}`);
    options.onStep?.(step);
  };

  // 1. Inspect current DB version without modifying anything
  enterStep('read-schema-version');
  const currentVersion = readCurrentSchemaVersion(db);

  // 2. Downgrade protection: DB schema_version NEWER than app -> refuse immediately, write nothing
  enterStep('downgrade-check');
  if (currentVersion > targetSchemaVersion) {
    throw new DatabaseTooNewError(currentVersion, targetSchemaVersion);
  }

  let migrated = false;
  let deletedPremigrate = false;
  let finalVersion = currentVersion;

  // 3. Forward-only migrations in a transaction
  const pending = migrations
    .filter((m) => m.version > currentVersion && m.version <= targetSchemaVersion)
    .sort((a, b) => a.version - b.version);

  if (pending.length > 0) {
    const isExistingDb = currentVersion > 0 && (backupAdapter?.dbFileExists() ?? false);
    if (isExistingDb && backupAdapter) {
      enterStep('premigrate-copy');
      try {
        db.execSync('PRAGMA wal_checkpoint(TRUNCATE);');
      } catch {
        // Non-fatal if WAL not active
      }
      backupAdapter.copyDbToPremigrate();
    }

    try {
      enterStep('migrate');
      db.withTransactionSync(() => {
        for (const migration of pending) {
          executeMigrationSql(db, migration.sql);
          db.runSync(
            `INSERT INTO meta (key, value) VALUES ('schema_version', ?)
             ON CONFLICT(key) DO UPDATE SET value = excluded.value`,
            [String(migration.version)]
          );
          finalVersion = migration.version;
        }
      });
      migrated = true;
    } catch (err) {
      let restored = false;
      if (isExistingDb && backupAdapter?.premigrateExists()) {
        enterStep('premigrate-restore');
        try {
          db.closeSync();
        } catch {
          // ignore close failure on broken connection
        }
        try {
          backupAdapter.restoreDbFromPremigrate();
          restored = true;
          options.onReopenAfterRestore?.();
        } catch {
          restored = false;
        }
      }
      throw new MigrationFailedError(
        currentVersion,
        pending[pending.length - 1].version,
        restored,
        err
      );
    }
  } else {
    // No migration ran on this launch: delete premigrate copy if it survived from prior migration
    if (backupAdapter?.premigrateExists()) {
      enterStep('premigrate-cleanup');
      backupAdapter.deletePremigrate();
      deletedPremigrate = true;
    }
  }

  // 4. Run PRAGMA quick_check once per app version
  enterStep('quick-check');
  let quickCheckRan = false;
  const lastCheckedAppVersion = db.getFirstSync<{ value: string }>(
    "SELECT value FROM meta WHERE key = 'quick_check_app_version'"
  )?.value;

  if (lastCheckedAppVersion !== options.appVersion) {
    quickCheckRan = true;
    const qc = quickCheckFn(db);
    if (!qc.ok) {
      throw new DatabaseCorruptionError(qc.detail);
    }
    db.withTransactionSync(() => {
      db.runSync(
        `INSERT INTO meta (key, value) VALUES ('quick_check_app_version', ?)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value`,
        [options.appVersion]
      );
    });
  }

  // 5. Ensure first-run meta (device_id, install_id, base_currency)
  enterStep('seed-meta');
  ensureFirstRunMeta(db);

  // 6. First-run seed (default categories + default Cash account)
  if (options.seedInitialData !== false) {
    enterStep('seed-initial-data');
    seedInitialDataIfEmpty(db, notifier);
  }

  return {
    schemaVersion: finalVersion,
    migrated,
    quickCheckRan,
    deletedPremigrate,
  };
}
