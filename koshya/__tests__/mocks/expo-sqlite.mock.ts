/// <reference types="node" />
import path from 'path';
import os from 'os';
import fs from 'fs';
import { createNodeSqliteDatabase } from '../../src/db/nodeSqliteDriver';
import { SqlDatabase } from '../../src/db/types';

export let defaultDatabaseDirectory = path.join(os.tmpdir(), 'koshya-jest-sqlite');

export function __setTestDatabaseDirectory(dir: string) {
  defaultDatabaseDirectory = dir;
  fs.mkdirSync(dir, { recursive: true });
}

export function openDatabaseSync(
  databaseName: string,
  _options?: Record<string, unknown>,
  directory?: string
): SqlDatabase {
  const dir = directory ?? defaultDatabaseDirectory;
  if (databaseName !== ':memory:') {
    fs.mkdirSync(dir, { recursive: true });
  }
  const fullPath =
    databaseName === ':memory:' ? ':memory:' : path.join(dir, databaseName);
  return createNodeSqliteDatabase(fullPath);
}

export function deleteDatabaseSync(databaseName: string, directory?: string): void {
  const dir = directory ?? defaultDatabaseDirectory;
  const fullPath = path.join(dir, databaseName);
  for (const suffix of ['', '-wal', '-shm']) {
    if (fs.existsSync(fullPath + suffix)) {
      fs.unlinkSync(fullPath + suffix);
    }
  }
}
