/// <reference types="jest" />
/// <reference types="node" />
import fs from 'fs';
import os from 'os';
import path from 'path';
import { Directory, File, Paths } from 'expo-file-system';
import { defaultDatabaseDirectory, deleteDatabaseSync } from 'expo-sqlite';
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
  wipeDatabaseAndBindOwner,
} from '../src/db/databaseService';
import { bindOrVerifyOwner, getOwnerUserId } from '../src/db/meta';
import { findAccountByKind } from '../src/db/seed';
import { addExpense } from '../src/domain/useCases';
import { getMemoryBreadcrumbs } from '../src/dev/breadcrumbs';
import { DatabaseCorruptionError, OwnerMismatchError } from '../src/db/types';

describe('Absolute file:// URI enforcement, startup recovery, and breadcrumbs', () => {
  beforeEach(() => {
    resetDatabaseServiceForTest();
    try {
      const dbDir = getDatabaseDirectory();
      deleteDatabaseSync(DB_FILENAME, dbDir.uri);
      for (const suffix of ['', '-wal', '-shm', '.premigrate']) {
        const f = new File(dbDir, `${DB_FILENAME}${suffix}`);
        if (f.exists) f.delete();
      }
    } catch {}
  });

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
    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<{ id: string }>(
      "SELECT id FROM categories WHERE name = 'Food and Dining'"
    )!;
    addExpense(db, {
      accountId: cash.id,
      amountMinor: 12300,
      occurredOn: '2026-12-02',
      categoryId: foodCat.id,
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
    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<{ id: string }>(
      "SELECT id FROM categories WHERE name = 'Food and Dining'"
    )!;
    addExpense(db, {
      accountId: cash.id,
      amountMinor: 50000,
      occurredOn: '2026-12-02',
      categoryId: foodCat.id,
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

  test('owner mismatch preserves data on cancel and cleanly resets koshya.db via wipeDatabaseAndBindOwner', () => {
    const state = initializeDatabase();
    expect(state.status).toBe('ready');
    const db = getDatabaseOrThrow();
    bindOrVerifyOwner(db, 'alice@example.com');
    const cash = findAccountByKind(db, 'cash')!;
    const foodCat = db.getFirstSync<{ id: string }>(
      "SELECT id FROM categories WHERE name = 'Food and Dining'"
    )!;
    addExpense(db, {
      accountId: cash.id,
      amountMinor: 25000,
      occurredOn: '2026-12-02',
      categoryId: foodCat.id,
      note: 'Alice secret coffee',
    });

    // Attempting to sign in as another user throws OwnerMismatchError and keeps Alice's data
    expect(() => bindOrVerifyOwner(db, 'bob@example.com')).toThrow(OwnerMismatchError);
    expect(getOwnerUserId(db)).toBe('alice@example.com');
    expect(db.getAllSync('SELECT * FROM transactions')).toHaveLength(1);

    // Confirming "Wipe and continue" removes koshya.db + sidecars, re-initializes schema v2, and binds Bob
    const wipedState = wipeDatabaseAndBindOwner('bob@example.com');
    expect(wipedState.status).toBe('ready');
    const freshDb = getDatabaseOrThrow();
    expect(getOwnerUserId(freshDb)).toBe('bob@example.com');
    expect(freshDb.getAllSync('SELECT * FROM transactions')).toHaveLength(0);
    expect(findAccountByKind(freshDb, 'cash')).toBeTruthy();
  });

  test('app.json and withAndroidBackupExclusion exclude koshya.db, -wal, -shm, and .premigrate from Auto Backup', async () => {
    const appJsonPath = path.resolve(__dirname, '../app.json');
    const appJson = JSON.parse(fs.readFileSync(appJsonPath, 'utf8'));
    expect(appJson.expo.android.allowBackup).toBe(false);
    expect(appJson.expo.plugins).toEqual(
      expect.arrayContaining([
        ['expo-secure-store', { configureAndroidBackup: false }],
        'expo-sqlite',
        'expo-sharing',
        './plugins/withAndroidBackupExclusion',
      ])
    );

    const pluginSrc = fs.readFileSync(
      path.resolve(__dirname, '../plugins/withAndroidBackupExclusion.js'),
      'utf8'
    );
    for (const target of [
      'SQLite/koshya.db',
      'SQLite/koshya.db-wal',
      'SQLite/koshya.db-shm',
      'SQLite/koshya.db.premigrate',
      'koshya.db',
      'koshya.db-wal',
      'koshya.db-shm',
    ]) {
      expect(pluginSrc).toContain(target);
    }

    const plugin = require('../plugins/withAndroidBackupExclusion');
    const { compileModsAsync } = require('expo/config-plugins');
    const tmpProject = fs.mkdtempSync(path.join(os.tmpdir(), 'koshya-backup-mod-'));
    try {
      const manifestDir = path.join(tmpProject, 'android', 'app', 'src', 'main');
      fs.mkdirSync(manifestDir, { recursive: true });
      fs.writeFileSync(
        path.join(manifestDir, 'AndroidManifest.xml'),
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:name=".MainApplication" /></manifest>',
        'utf8'
      );
      const modded = plugin(appJson.expo);
      await compileModsAsync(modded, {
        projectRoot: tmpProject,
        platforms: ['android'],
      });
      const outManifest = fs.readFileSync(
        path.join(manifestDir, 'AndroidManifest.xml'),
        'utf8'
      );
      expect(outManifest).toContain('android:allowBackup="false"');
      expect(outManifest).toContain('android:fullBackupContent="@xml/koshya_backup_rules"');
      expect(outManifest).toContain(
        'android:dataExtractionRules="@xml/koshya_data_extraction_rules"'
      );
      const resXmlDir = path.join(manifestDir, 'res', 'xml');
      const fullRules = fs.readFileSync(
        path.join(resXmlDir, 'koshya_backup_rules.xml'),
        'utf8'
      );
      const extractRules = fs.readFileSync(
        path.join(resXmlDir, 'koshya_data_extraction_rules.xml'),
        'utf8'
      );
      expect(fullRules).toContain('SQLite/koshya.db-wal');
      expect(fullRules).toContain('SQLite/koshya.db-shm');
      expect(extractRules).toContain('SQLite/koshya.db-wal');
      expect(extractRules).toContain('SQLite/koshya.db-shm');
    } finally {
      fs.rmSync(tmpProject, { recursive: true, force: true });
    }
  });
});
