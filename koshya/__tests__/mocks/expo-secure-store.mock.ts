const store = new Map<string, string>();
export function getItem(key: string): string | null {
  return store.get(key) ?? null;
}
export function setItem(key: string, val: string): void {
  store.set(key, val);
}
export async function getItemAsync(key: string): Promise<string | null> {
  return store.get(key) ?? null;
}
export async function setItemAsync(key: string, val: string): Promise<void> {
  store.set(key, val);
}
export async function deleteItemAsync(key: string): Promise<void> {
  store.delete(key);
}
