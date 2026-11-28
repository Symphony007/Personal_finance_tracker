import * as SecureStore from 'expo-secure-store';

const DEFAULT_TIMEOUT_MS = 1500;

function withTimeout<T>(
  promise: Promise<T>,
  timeoutMs: number,
  operationName: string
): Promise<T> {
  return Promise.race([
    promise,
    new Promise<T>((_, reject) =>
      setTimeout(
        () => reject(new Error(`[SecureStore] ${operationName} timed out after ${timeoutMs}ms`)),
        timeoutMs
      )
    ),
  ]);
}

/**
 * Safely reads a value from SecureStore with a 1500ms timeout and catch block.
 * Returns null if the read throws, times out, or the key is not found.
 */
export async function safeGetItem(
  key: string,
  timeoutMs = DEFAULT_TIMEOUT_MS
): Promise<string | null> {
  try {
    return await withTimeout(
      SecureStore.getItemAsync(key),
      timeoutMs,
      `getItemAsync("${key}")`
    );
  } catch (err) {
    console.warn(`[SecureStore] Failed to read "${key}":`, err);
    return null;
  }
}

/**
 * Safely writes a value to SecureStore with a 1500ms timeout and catch block.
 * Returns true if successful, false otherwise.
 */
export async function safeSetItem(
  key: string,
  value: string,
  timeoutMs = DEFAULT_TIMEOUT_MS
): Promise<boolean> {
  try {
    await withTimeout(
      SecureStore.setItemAsync(key, value),
      timeoutMs,
      `setItemAsync("${key}")`
    );
    return true;
  } catch (err) {
    console.warn(`[SecureStore] Failed to write "${key}":`, err);
    return false;
  }
}

/**
 * Safely deletes an item from SecureStore with a 1500ms timeout and catch block.
 * Returns true if successful, false otherwise.
 */
export async function safeDeleteItem(
  key: string,
  timeoutMs = DEFAULT_TIMEOUT_MS
): Promise<boolean> {
  try {
    await withTimeout(
      SecureStore.deleteItemAsync(key),
      timeoutMs,
      `deleteItemAsync("${key}")`
    );
    return true;
  } catch (err) {
    console.warn(`[SecureStore] Failed to delete "${key}":`, err);
    return false;
  }
}
