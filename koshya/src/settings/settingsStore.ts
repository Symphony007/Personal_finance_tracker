import { useSyncExternalStore } from 'react';
import { getBootState, getDatabaseOrThrow } from '../db/databaseService';
import { runInTransaction } from '../db/unitOfWork';
import { defaultChangeNotifier } from '../db/changeNotifier';
import { SettingRow } from '../db/types';

export interface AppSettings {
  aiCategorisation: boolean;
  appLock: boolean;
}

const DEFAULT_SETTINGS: AppSettings = {
  aiCategorisation: false,
  appLock: false,
};

let cachedSettings: AppSettings = { ...DEFAULT_SETTINGS };
let hydratedFromDb = false;

const listeners = new Set<() => void>();

export function resetSettingsCache(): void {
  cachedSettings = { ...DEFAULT_SETTINGS };
  hydratedFromDb = false;
  for (const listener of listeners) {
    try {
      listener();
    } catch {}
  }
}

function readSettingsFromDbIfReady(): AppSettings {
  try {
    if (getBootState().status !== 'ready') {
      return cachedSettings;
    }
    const db = getDatabaseOrThrow();
    const rows = db.getAllSync<SettingRow>('SELECT key, value, updated_at FROM settings');
    const next: AppSettings = { ...DEFAULT_SETTINGS };
    for (const row of rows) {
      if (row.key === 'aiCategorisation') {
        next.aiCategorisation = row.value === 'true';
      } else if (row.key === 'appLock') {
        next.appLock = row.value === 'true';
      }
    }
    cachedSettings = next;
    hydratedFromDb = true;
    return cachedSettings;
  } catch {
    return cachedSettings;
  }
}

export function getSettings(): AppSettings {
  if (!hydratedFromDb && getBootState().status === 'ready') {
    return readSettingsFromDbIfReady();
  }
  return cachedSettings;
}

export function updateSettings(patch: Partial<AppSettings>): void {
  const current = getSettings();
  const next = { ...current, ...patch };
  cachedSettings = next;

  try {
    if (getBootState().status === 'ready') {
      const db = getDatabaseOrThrow();
      runInTransaction(
        db,
        (ctx) => {
          for (const [key, val] of Object.entries(patch)) {
            if (val === undefined) continue;
            const serialized = String(Boolean(val));
            ctx.runSql(
              `INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)
               ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at`,
              [key, serialized, ctx.now],
              ['settings']
            );
            ctx.enqueueOutbox({
              entity: 'settings',
              entity_id: key,
              op: 'upsert',
              base_rev: 0,
              payload: { key, value: serialized, updated_at: ctx.now },
            });
          }
        },
        defaultChangeNotifier
      );
      hydratedFromDb = true;
    }
  } catch (err) {
    console.warn('[settingsStore] failed to persist settings to SQLite:', err);
  }

  for (const listener of listeners) {
    try {
      listener();
    } catch (err) {
      console.warn('[settingsStore] listener error:', err);
    }
  }
}

export function subscribeSettings(listener: () => void): () => void {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

export function useSettings(): [AppSettings, (patch: Partial<AppSettings>) => void] {
  const current = useSyncExternalStore(subscribeSettings, getSettings, getSettings);
  return [current, updateSettings];
}
