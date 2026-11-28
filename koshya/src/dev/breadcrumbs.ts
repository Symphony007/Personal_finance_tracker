import * as SecureStore from 'expo-secure-store';
import { IS_DEBUG } from './debugConfig';

export interface BreadcrumbItem {
  name: string;
  timestamp: number;
}

const BREADCRUMBS_KEY = 'koshya.breadcrumbs.v0';
const MAX_MEMORY_BREADCRUMBS = 40;
const MAX_PERSISTED_BREADCRUMBS = 6;

const memoryRing: BreadcrumbItem[] = [];

/**
 * Records a breadcrumb entry in memory (last 40) and persists the last 6 entries
 * to SecureStore for post-crash inspection. Safe and non-throwing. Dev/debug only.
 */
export function breadcrumb(name: string): void {
  if (!IS_DEBUG) return;
  try {
    const item: BreadcrumbItem = {
      name,
      timestamp: Date.now(),
    };

    memoryRing.push(item);
    if (memoryRing.length > MAX_MEMORY_BREADCRUMBS) {
      memoryRing.shift();
    }

    const lastSlice = memoryRing.slice(-MAX_PERSISTED_BREADCRUMBS);
    const serialized = JSON.stringify(lastSlice);

    if (typeof SecureStore.setItem === 'function') {
      SecureStore.setItem(BREADCRUMBS_KEY, serialized);
    } else {
      SecureStore.setItemAsync(BREADCRUMBS_KEY, serialized).catch(() => {});
    }
  } catch {
    // Breadcrumbs must never throw or disrupt application execution
  }
}

/**
 * Synchronously retrieves persisted breadcrumbs from the last session if available.
 */
export function getStoredBreadcrumbs(): BreadcrumbItem[] {
  if (!IS_DEBUG) return [];
  try {
    if (typeof SecureStore.getItem === 'function') {
      const raw = SecureStore.getItem(BREADCRUMBS_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) return parsed;
      }
    }
  } catch {}
  return [];
}

/**
 * Asynchronously retrieves persisted breadcrumbs from the last session.
 */
export async function getStoredBreadcrumbsAsync(): Promise<BreadcrumbItem[]> {
  if (!IS_DEBUG) return [];
  try {
    if (typeof SecureStore.getItem === 'function') {
      const raw = SecureStore.getItem(BREADCRUMBS_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) return parsed;
      }
    }
    const raw = await SecureStore.getItemAsync(BREADCRUMBS_KEY);
    if (raw) {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed)) return parsed;
    }
  } catch {}
  return [];
}

/**
 * Clears stored breadcrumbs on clean session start or manual dismissal.
 */
export function clearStoredBreadcrumbs(): void {
  try {
    if (typeof SecureStore.deleteItemAsync === 'function') {
      SecureStore.deleteItemAsync(BREADCRUMBS_KEY).catch(() => {});
    }
  } catch {}
}

/**
 * Returns current in-memory breadcrumbs.
 */
export function getMemoryBreadcrumbs(): BreadcrumbItem[] {
  return [...memoryRing];
}
