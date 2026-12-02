/// <reference types="jest" />
/// <reference types="node" />
import { Directory, File, Paths } from 'expo-file-system';
import { defaultDatabaseDirectory } from 'expo-sqlite';
import {
  assertAbsoluteFileUri,
  DB_FILENAME,
  fileUriToLocalPath,
  getDatabaseDirectory,
} from '../src/db/driver';
import { bootstrapDatabase, createExpoFileBackupAdapter } from '../src/db/bootstrap';
import {
  getBootState,
  getDatabaseOrThrow,
  initializeDatabase,
  resetDatabaseServiceForTest,
  shareJsonExport,
  shareSqliteSnapshot,
} from '../src/db/databaseService';
import { addExpense } from '../src/domain/useCases';
import { getMemoryBreadcrumbs } from '../src/dev/breadcrumbs';
import { DatabaseCorruptionError } from '../src/db/types';

describe('Absolute file:// URI enforcement, startup recovery, and breadcrumbs', () => {
  afterEach(() => {
    resetDatabaseServiceForTest();
  });

  test('strict expo-file-system mock rejects raw defaultDatabaseDirectory and relative paths like Android does', () => {
    // Reproduces the exact Android crash: raw non-URI defaultDatabaseDirectory passed into Directory/File
    expect(() => new Directory(String(defaultDatabaseDirectory))).toThrow(
      /URI is not absolute/
    );
    expect(() => new Directory('/data/user/0/host.exp.exponent/files/SQLite')).toThrow(
      /URI is not absolute/
    );
    expect(() => new File('koshya.db')).toThrow(/URI is not absolute/);
    expect(() => createExpoFileBackupAdapter(String(defaultDatabaseDirectory))).toThrow(
      /Expected absolute file:\/\/ URI/
    );
    expect(() => assertAbsoluteFileUri('SQLite/koshya.db')).toThrow(
      /Expected absolute file:\/\/ URI/
    );
  });

  test('getDatabaseDirectory builds an absolute file:// URI from Paths.document', () => {
    const dbDir = getDatabaseDirectory();
    expect(dbDir.uri.startsWith(Paths.document.uri)).toBe(true);
    expect(dbDir.uri).toMatch(/^file:\/\/\/?/);

    const adapter = createExpoFileBackupAdapter(dbDir, DB_FILENAME);
    expect(typeof adapter.dbFileExists()).toBe('boolean');
  });

  test('fileUriToLocalPath converts file:// URIs cleanly and rejects non-URI strings', () => {
    expect(fileUriToLocalPath('file:///data/user/0/app/cache/snap.db')).toBe(
      '/data/user/0/app/cache/snap.db'
    );
    expect(fileUriToLocalPath('file:///C:/Users/Test/snap.db')).toBe(
      'C:/Users/Test/snap.db'
    );
    expect(() => fileUriToLocalPath('/data/user/0/snap.db')).toThrow(
      /Expected absolute file:\/\/ URI/
    );
  });

  test('initializeDatabase + shareJsonExport + shareSqliteSnapshot succeed end-to-end with strict file:// URIs', async () => {
    const state = initializeDatabase();
    expect(state.status).toBe('ready');
    expect(state.error).toBeNull();

    const db = getDatabaseOrThrow();
    addExpense(db, {
      accountId: 'acc-cash',
      amountMinor: 12300,
      occurredOn: '2026-12-02',
      categoryId: 'cat-food',
      note: 'Filter coffee',
    });

    const jsonRes = await shareJsonExport();
    expect(jsonRes.fileUri.startsWith(Paths.cache.uri)).toBe(true);
    expect(new File(jsonRes.fileUri).exists).toBe(true);

    const snapUri = await shareSqliteSnapshot();
    expect(snapUri.startsWith(Paths.cache.uri)).toBe(true);
    expect(new File(snapUri).exists).toBe(true);
  });

  test('logs failing step to breadcrumbs and preserves koshya.db on corruption/startup errors', () => {
    const state = initializeDatabase();
    expect(state.status).toBe('ready');

    const db = getDatabaseOrThrow();
    addExpense(db, {
      accountId: 'acc-cash',
      amountMinor: 50000,
      occurredOn: '2026-12-02',
      categoryId: 'cat-food',
      note: 'Preserve me',
    });

    const dbFile = new File(getDatabaseDirectory(), DB_FILENAME);
    expect(dbFile.exists).toBe(true);

    let failedStep: string | null = null;
    expect(() =>
      bootstrapDatabase(db, {
        appVersion: '9.9.9-corrupt-test',
        backupAdapter: createExpoFileBackupAdapter(getDatabaseDirectory(), DB_FILENAME),
        onStep: (s) => {
          failedStep = s;
        },
        runQuickCheck: () => ({ ok: false, detail: 'simulated quick_check fail' }),
      })
    ).toThrow(DatabaseCorruptionError);

    expect(failedStep).toBe('quick-check');
    const crumbs = getMemoryBreadcrumbs().map((b) => b.name);
    expect(crumbs).toContain('db-init:open-database');
    expect(crumbs).toContain('db-init:quick-check');

    // koshya.db still exists and data is untouched
    expect(dbFile.exists).toBe(true);
    const rows = db.getAllSync<{ note: string }>('SELECT note FROM transactions');
    expect(rows.map((r) => r.note)).toContain('Preserve me');
    expect(getBootState().status).toBe('ready');
  });
});
