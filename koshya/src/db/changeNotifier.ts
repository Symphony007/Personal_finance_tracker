import { useSyncExternalStore, useCallback } from 'react';

export type ChangeListener = (changedTables: ReadonlySet<string>) => void;

/**
 * Table-level invalidation emitter.
 * Emits ONCE per committed transaction with the Set of changed table names.
 * Supports useSyncExternalStore via global and per-table-set versions.
 */
export class ChangeNotifier {
  private _version = 0;
  private _tableVersions = new Map<string, number>();
  private _listeners = new Set<ChangeListener>();

  /**
   * Emits a single batch notification for all tables modified in a committed transaction.
   */
  emit(tables: ReadonlySet<string> | string[]): void {
    const changed = tables instanceof Set ? tables : new Set(tables);
    if (changed.size === 0) {
      return;
    }

    this._version += 1;
    for (const table of changed) {
      this._tableVersions.set(table, (this._tableVersions.get(table) ?? 0) + 1);
    }

    for (const listener of this._listeners) {
      try {
        listener(changed);
      } catch (err) {
        console.warn('[ChangeNotifier] listener error:', err);
      }
    }
  }

  /**
   * Monotonically increasing global revision counter across all tables.
   */
  getVersion(): number {
    return this._version;
  }

  /**
   * Deterministic snapshot key representing the combined versions of specific tables.
   */
  getTablesSnapshot(tables: readonly string[]): string {
    if (tables.length === 0) return String(this._version);
    return tables.map((t) => `${t}:${this._tableVersions.get(t) ?? 0}`).join('|');
  }

  /**
   * Subscribes to all committed transaction notifications.
   */
  subscribe(listener: ChangeListener): () => void {
    this._listeners.add(listener);
    return () => {
      this._listeners.delete(listener);
    };
  }

  /**
   * Subscribes only to commits that touched at least one table in `tables`.
   */
  subscribeTables(tables: readonly string[], listener: ChangeListener): () => void {
    const watched = new Set(tables);
    const filtered: ChangeListener = (changed) => {
      for (const table of changed) {
        if (watched.has(table)) {
          listener(changed);
          return;
        }
      }
    };
    return this.subscribe(filtered);
  }
}

export const defaultChangeNotifier = new ChangeNotifier();

/**
 * React hook backed by useSyncExternalStore that re-queries only when at least one
 * of `tables` changes on a committed transaction.
 */
export function useTableVersion(
  notifier: ChangeNotifier,
  tables: readonly string[]
): string {
  const key = tables.join(',');
  const subscribe = useCallback(
    (onStoreChange: () => void) => {
      if (tables.length === 0) {
        return notifier.subscribe(() => onStoreChange());
      }
      return notifier.subscribeTables(tables, () => onStoreChange());
    },
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [notifier, key]
  );

  const getSnapshot = useCallback(
    () => notifier.getTablesSnapshot(tables),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [notifier, key]
  );

  return useSyncExternalStore(subscribe, getSnapshot, getSnapshot);
}
