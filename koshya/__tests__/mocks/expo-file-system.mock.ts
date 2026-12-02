/// <reference types="node" />
import fs from 'fs';
import path from 'path';
import os from 'os';
import { pathToFileURL, fileURLToPath } from 'url';

const rootDir = path.join(os.tmpdir(), 'koshya-jest-fs');
fs.mkdirSync(path.join(rootDir, 'document'), { recursive: true });
fs.mkdirSync(path.join(rootDir, 'cache'), { recursive: true });

function ensureTrailingSlash(uri: string): string {
  return uri.endsWith('/') ? uri : `${uri}/`;
}

const VALID_URI_SCHEMES = /^(file|content|asset):\/\//;

function assertAbsoluteUri(uri: string): string {
  if (typeof uri !== 'string' || !VALID_URI_SCHEMES.test(uri)) {
    throw new Error(
      'Exception in HostFunction: java.lang.IllegalArgumentException: URI is not absolute'
    );
  }
  return uri;
}

function joinUris(...parts: (string | { uri: string })[]): string {
  const strs = parts.map((p) => (typeof p === 'string' ? p : p.uri));
  const first = strs[0] ?? '';
  assertAbsoluteUri(first);

  let combined = first;
  for (let i = 1; i < strs.length; i++) {
    const seg = strs[i].replace(/^\/+/, '');
    combined = combined.endsWith('/') ? `${combined}${seg}` : `${combined}/${seg}`;
  }
  return combined;
}

function uriToFsPath(uri: string): string {
  assertAbsoluteUri(uri);
  if (uri.startsWith('file://')) {
    return fileURLToPath(uri);
  }
  return uri;
}

export class Directory {
  readonly uri: string;

  constructor(...uris: (string | Directory | File)[]) {
    this.uri = joinUris(...uris);
  }

  get exists(): boolean {
    const p = uriToFsPath(this.uri);
    return fs.existsSync(p) && fs.statSync(p).isDirectory();
  }

  create(_options?: { intermediates?: boolean; idempotent?: boolean }): void {
    const p = uriToFsPath(this.uri);
    fs.mkdirSync(p, { recursive: true });
  }

  delete(): void {
    const p = uriToFsPath(this.uri);
    fs.rmSync(p, { recursive: true, force: true });
  }
}

export class File {
  readonly uri: string;

  constructor(...uris: (string | Directory | File)[]) {
    this.uri = joinUris(...uris);
  }

  get exists(): boolean {
    const p = uriToFsPath(this.uri);
    return fs.existsSync(p) && fs.statSync(p).isFile();
  }

  get name(): string {
    return path.basename(uriToFsPath(this.uri));
  }

  create(): void {
    const p = uriToFsPath(this.uri);
    fs.mkdirSync(path.dirname(p), { recursive: true });
    fs.writeFileSync(p, '');
  }

  async text(): Promise<string> {
    return fs.readFileSync(uriToFsPath(this.uri), 'utf8');
  }

  textSync(): string {
    return fs.readFileSync(uriToFsPath(this.uri), 'utf8');
  }

  async write(content: string | Uint8Array): Promise<void> {
    const p = uriToFsPath(this.uri);
    fs.mkdirSync(path.dirname(p), { recursive: true });
    fs.writeFileSync(p, content);
  }

  writeSync(content: string | Uint8Array): void {
    const p = uriToFsPath(this.uri);
    fs.mkdirSync(path.dirname(p), { recursive: true });
    fs.writeFileSync(p, content);
  }

  copySync(dest: File | Directory, options?: { overwrite?: boolean }): void {
    const srcPath = uriToFsPath(this.uri);
    const destPath =
      dest instanceof Directory
        ? path.join(uriToFsPath(dest.uri), this.name)
        : uriToFsPath(dest.uri);
    if (!options?.overwrite && fs.existsSync(destPath)) {
      throw new Error('DestinationAlreadyExistsException');
    }
    fs.mkdirSync(path.dirname(destPath), { recursive: true });
    fs.copyFileSync(srcPath, destPath);
  }

  async copy(dest: File | Directory, options?: { overwrite?: boolean }): Promise<void> {
    this.copySync(dest, options);
  }

  delete(): void {
    const p = uriToFsPath(this.uri);
    if (fs.existsSync(p)) {
      fs.unlinkSync(p);
    }
  }
}

export const Paths = {
  get document(): Directory {
    return new Directory(ensureTrailingSlash(pathToFileURL(path.join(rootDir, 'document')).href));
  },
  get cache(): Directory {
    return new Directory(ensureTrailingSlash(pathToFileURL(path.join(rootDir, 'cache')).href));
  },
};
