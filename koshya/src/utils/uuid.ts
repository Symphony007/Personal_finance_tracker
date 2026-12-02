import { v7 as uuidv7 } from 'uuid';

/**
 * Fallback PRNG byte generator used only if globalThis.crypto.getRandomValues
 * is unavailable on an older JS runtime.
 */
function fallbackRandomBytes(): Uint8Array {
  const bytes = new Uint8Array(16);
  for (let i = 0; i < 16; i++) {
    bytes[i] = Math.floor(Math.random() * 256);
  }
  return bytes;
}

/**
 * Generates a time-ordered UUID v7 string for local primary keys and outbox ops.
 */
export function uuid(): string {
  if (
    typeof globalThis.crypto !== 'undefined' &&
    typeof globalThis.crypto.getRandomValues === 'function'
  ) {
    return uuidv7();
  }
  return uuidv7({ random: fallbackRandomBytes() });
}
