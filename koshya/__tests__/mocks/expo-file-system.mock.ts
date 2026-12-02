/// <reference types="node" />
import fs from 'fs';
import path from 'path';
import os from 'os';

const rootDir = path.join(os.tmpdir(), 'koshya-jest-fs');
fs.mkdirSync(path.join(rootDir, 'document'), { recursive: true });
fs.mkdirSync(path.join(rootDir, 'cache'), { recursive: true });

function toFsPath(parts: (string | { uri: string })[]): string {
  const mapped = parts.map((p) => {
    const raw = typeof p === 'string' ? p : p.uri;
    return raw.replace(/^file:\/\//, '');
  });
  return path.join(...mapped);
}

export class Directory {
  readonly uri: string;
  constructor(...uris: (string | Directory | File)[]) {
    this.uri = toFsPath(uris);
  }
  get exists(): boolean {
    return fs.existsSync(this.uri) && fs.statSync(this.uri).isDirectory();
  }
  create(_options?: { intermediates?: boolean; idempotent?: boolean }): void {
    fs.mkdirSync(this.uri, { recursive: true });
  }
  delete(): void {
    fs.rmSync(this.uri, { recursive: true, force: true });
  }
}

export class File {
  readonly uri: string;
  constructor(...uris: (string | Directory | File)[]) {
    this.uri = toFsPath(uris);
  }
  get exists(): boolean {
    return fs.existsSync(this.uri) && fs.statSync(this.uri).isFile();
  }
  get name(): string {
    return path.basename(this.uri);
  }
  create(): void {
    fs.mkdirSync(path.dirname(this.uri), { recursive: true });
    fs.writeFileSync(this.uri, '');
  }
  async text(): Promise<string> {
    return fs.readFileSync(this.uri, 'utf8');
  }
  textSync(): string {
    return fs.readFileSync(this.uri, 'utf8');
  }
  async write(content: string | Uint8Array): Promise<void> {
    fs.mkdirSync(path.dirname(this.uri), { recursive: true });
    fs.writeFileSync(this.uri, content);
  }
  writeSync(content: string | Uint8Array): void {
    fs.mkdirSync(path.dirname(this.uri), { recursive: true });
    fs.writeFileSync(this.uri, content);
  }
  copySync(dest: File | Directory): void {
    const destPath = dest instanceof Directory ? path.join(dest.uri, this.name) : dest.uri;
    fs.mkdirSync(path.dirname(destPath), { recursive: true });
    fs.copyFileSync(this.uri, destPath);
  }
  async copy(dest: File | Directory): Promise<void> {
    this.copySync(dest);
  }
  delete(): void {
    if (fs.existsSync(this.uri)) {
      fs.unlinkSync(this.uri);
    }
  }
}

export const Paths = {
  document: new Directory(path.join(rootDir, 'document')),
  cache: new Directory(path.join(rootDir, 'cache')),
};
