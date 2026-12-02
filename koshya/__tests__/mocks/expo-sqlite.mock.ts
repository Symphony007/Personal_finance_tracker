/// <reference types="node" />
import path from 'path';
import os from 'os';
import fs from 'fs';
import { fileURLToPath } from 'url';
import { createNodeSqliteDatabase } from '../../src/db/nodeSqliteDriver';
import { SqlDatabase } from '../../src/db/types';

// Intentionally raw filesystem path without file:// scheme, matching Android SQLiteModule.kt
export let defaultDatabaseDirectory = path.join(os.tmpdir(), 'koshya-jest-sqlite');

export function __setTestDatabaseDirectory(dir: string) {
  defaultDatabaseDirectory = dir;
  fs.mkdirSync(dir, { recursive: true });
}

function resolveFsDirectory(directory?: string): string {
  const dir = directory ?? defaultDatabaseDirectory;
  if (dir.startsWith('file://')) {
    return fileURLToPath(dir);
  }
  return dir;
}

export function openDatabaseSync(
  databaseName: string,
  _options?: Record<string, unknown>,
  directory?: string
): SqlDatabase {
  const dir = resolveFsDirectory(directory);
  if (databaseName !== ':memory:') {
    fs.mkdirSync(dir, { recursive: true });
  }
  const fullPath =
    databaseName === ':memory:' ? ':memory:' : path.join(dir, databaseName);
  return createNodeSqliteDatabase(fullPath);
}

export function deleteDatabaseSync(databaseName: string, directory?: string): void {
  const dir = resolveFsDirectory(directory);
  const fullPath = path.join(dir, databaseName);
  for (const suffix of ['', '-wal', '-shm']) {
    if (fs.existsSync(fullPath + suffix)) {
      fs.unlinkSync(fullPath + suffix);
    }
  }
}
