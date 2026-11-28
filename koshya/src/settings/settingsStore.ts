import { useSyncExternalStore } from 'react';

export interface AppSettings {
  aiCategorisation: boolean;
  appLock: boolean;
}

let settings: AppSettings = {
  aiCategorisation: false,
  appLock: false,
};

const listeners = new Set<() => void>();

export function getSettings(): AppSettings {
  return settings;
}

export function updateSettings(patch: Partial<AppSettings>): void {
  settings = { ...settings, ...patch };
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
  const current = useSyncExternalStore(subscribeSettings, getSettings);
  return [current, updateSettings];
}
