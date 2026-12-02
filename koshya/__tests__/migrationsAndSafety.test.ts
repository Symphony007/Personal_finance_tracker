/// <reference types="jest" />
/// <reference types="node" />
import fs from 'fs';
import os from 'os';
import path from 'path';
import { pathToFileURL } from 'url';
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import {
  bootstrapDatabase,
  createExpoFileBackupAdapter,
} from '../src/db/bootstrap';
import { bindOrVerifyOwner, getBaseCurrency, getDeviceId, getMeta, getOwnerUserId, handleOwnerMismatch } from '../src/db/meta';
import { ChangeNotifier } from '../src/db/changeNotifier';
import {
  DatabaseCorruptionError,
  DatabaseTooNewError,
  MigrationFailedError,
  OwnerMismatchError,
} from '../src/db/types';
import { MIGRATIONS } from '../src/db/migrations/0001_v2';

describe('Migrations, safety checks, premigrate backup, and owner binding', () => {
  let tmpDir: string;

  beforeEach(() => {
    tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'koshya-mig-'));
  });

  afterEach(() => {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  });

  test('fresh install creates schema v2, seeds meta, default categories, and Cash account on first run only', () => {
    const dbPath = path.join(tmpDir, 'koshya.db');
    const db = createNodeSqliteDatabase(dbPath);
    const notifier = new ChangeNotifier();
    const adapter = createExpoFileBackupAdapter(pathToFileURL(tmpDir).href, 'koshya.db');

    const res1 = bootstrapDatabase(db, {
      appVersion: '1.0.0',
      backupAdapter: adapter,
      notifier,
    });
    expect(res1.migrated).toBe(true);
    expect(res1.schemaVersion).toBe(2);
    expect(res1.quickCheckRan).toBe(true);

    expect(getMeta(db, 'schema_version')).toBe('2');
    expect(getDeviceId(db)).toBeTruthy();
    expect(getBaseCurrency(db)).toBe('INR');
    expect(getOwnerUserId(db)).toBeNull();

    const accounts = db.getAllSync<{ id: string; name: string; kind: string }>('SELECT * FROM accounts');
    expect(accounts).toHaveLength(1);
    expect(accounts[0].name).toBe('Cash');
    expect(accounts[0].kind).toBe('cash');

    const categories = db.getAllSync<{ id: string }>('SELECT * FROM categories');
    expect(categories.length).toBeGreaterThanOrEqual(10);

    // Second launch on same version: no migration, no quick_check re-run, no duplicate seeds
    const res2 = bootstrapDatabase(db, {
      appVersion: '1.0.0',
      backupAdapter: adapter,
      notifier,
    });
    expect(res2.migrated).toBe(false);
    expect(res2.quickCheckRan).toBe(false);
    expect(db.getAllSync('SELECT * FROM accounts')).toHaveLength(1);

    // Version bump triggers quick_check once for new version
    const res3 = bootstrapDatabase(db, {
      appVersion: '1.0.1',
      backupAdapter: adapter,
      notifier,
    });
    expect(res3.quickCheckRan).toBe(true);

    db.closeSync();
  });

  test('refuses to open DB when schema_version is newer than app (DatabaseTooNewError) and writes nothing', () => {
    const dbPath = path.join(tmpDir, 'koshya.db');
    let db = createNodeSqliteDatabase(dbPath);
    bootstrapDatabase(db, { appVersion: '1.0.0' });
    db.runSync("UPDATE meta SET value = '99' WHERE key = 'schema_version'");
    db.runSync("UPDATE meta SET value = '0.9.0' WHERE key = 'quick_check_app_version'");
    db.closeSync();

    db = createNodeSqliteDatabase(dbPath);
    expect(() =>
      bootstrapDatabase(db, { appVersion: '1.0.0' })
    ).toThrow(DatabaseTooNewError);

    // Confirm quick_check_app_version was NOT touched
    expect(getMeta(db, 'quick_check_app_version')).toBe('0.9.0');
    db.closeSync();
  });

  test('creates koshya.db.premigrate before migrating, restores on failure, and deletes on next clean launch', () => {
    const dbPath = path.join(tmpDir, 'koshya.db');
    let db = createNodeSqliteDatabase(dbPath);
    const adapter = createExpoFileBackupAdapter(pathToFileURL(tmpDir).href, 'koshya.db');

    bootstrapDatabase(db, { appVersion: '1.0.0', backupAdapter: adapter });
    expect(adapter.premigrateExists()).toBe(false);

    // Simulate failed v3 migration -> should snapshot premigrate, fail, and restore v2 intact
    const badMigrations = [
      ...MIGRATIONS,
      {
        version: 3,
        name: '0002_bad',
        sql: 'ALTER TABLE accounts ADD COLUMN temp_col TEXT; THIS IS INVALID SQL;',
      },
    ];

    expect(() =>
      bootstrapDatabase(db, {
        appVersion: '1.1.0',
        targetSchemaVersion: 3,
        migrations: badMigrations,
        backupAdapter: adapter,
      })
    ).toThrow(MigrationFailedError);

    expect(adapter.premigrateExists()).toBe(true);

    // Reopen restored DB -> still schema_version 2 without partial temp_col
    db = createNodeSqliteDatabase(dbPath);
    expect(getMeta(db, 'schema_version')).toBe('2');

    // Run valid v3 migration -> premigrate stays until next clean launch
    const goodMigrations = [
      ...MIGRATIONS,
      {
        version: 3,
        name: '0002_good',
        sql: 'ALTER TABLE accounts ADD COLUMN extra_note TEXT;',
      },
    ];
    const migRes = bootstrapDatabase(db, {
      appVersion: '1.1.0',
      targetSchemaVersion: 3,
      migrations: goodMigrations,
      backupAdapter: adapter,
    });
    expect(migRes.migrated).toBe(true);
    expect(adapter.premigrateExists()).toBe(true);

    // Next successful launch with no migration deletes koshya.db.premigrate
    const cleanRes = bootstrapDatabase(db, {
      appVersion: '1.1.0',
      targetSchemaVersion: 3,
      migrations: goodMigrations,
      backupAdapter: adapter,
    });
    expect(cleanRes.migrated).toBe(false);
    expect(cleanRes.deletedPremigrate).toBe(true);
    expect(adapter.premigrateExists()).toBe(false);

    db.closeSync();
  });

  test('throws DatabaseCorruptionError when PRAGMA quick_check fails', () => {
    const db = createNodeSqliteDatabase(':memory:');
    expect(() =>
      bootstrapDatabase(db, {
        appVersion: '1.0.0',
        runQuickCheck: () => ({ ok: false, detail: 'database disk image is malformed' }),
      })
    ).toThrow(DatabaseCorruptionError);
    db.closeSync();
  });

  test('handleOwnerMismatch and bindOrVerifyOwner reject different signed-in account with OwnerMismatchError', () => {
    expect(() => handleOwnerMismatch('a@x.com', 'b@y.com')).toThrow(OwnerMismatchError);

    const db = createNodeSqliteDatabase(':memory:');
    bootstrapDatabase(db, { appVersion: '1.0.0' });

    bindOrVerifyOwner(db, 'alice@example.com');
    expect(getOwnerUserId(db)).toBe('alice@example.com');

    // Same user (case-insensitive) succeeds
    expect(() => bindOrVerifyOwner(db, 'ALICE@example.com')).not.toThrow();

    // Different user throws OwnerMismatchError and keeps original owner bound
    expect(() => bindOrVerifyOwner(db, 'bob@example.com')).toThrow(OwnerMismatchError);
    expect(getOwnerUserId(db)).toBe('alice@example.com');

    db.closeSync();
  });
});
