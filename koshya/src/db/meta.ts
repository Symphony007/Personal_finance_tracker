import { OwnerMismatchError, SqlDatabase } from './types';
import { runInTransaction } from './unitOfWork';
import { ChangeNotifier, defaultChangeNotifier } from './changeNotifier';

export type MetaKey =
  | 'schema_version'
  | 'device_id'
  | 'owner_user_id'
  | 'base_currency'
  | 'last_pull_seq'
  | 'install_id'
  | 'quick_check_app_version';

export function getMeta(db: SqlDatabase, key: MetaKey | string): string | null {
  const row = db.getFirstSync<{ value: string }>(
    'SELECT value FROM meta WHERE key = ?',
    [key]
  );
  return row ? row.value : null;
}

export function setMeta(
  db: SqlDatabase,
  key: MetaKey | string,
  value: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): void {
  runInTransaction(
    db,
    (ctx) => {
      ctx.runSql(
        `INSERT INTO meta (key, value) VALUES (?, ?)
         ON CONFLICT(key) DO UPDATE SET value = excluded.value`,
        [key, value],
        ['meta']
      );
    },
    notifier
  );
}

export function getOwnerUserId(db: SqlDatabase): string | null {
  const val = getMeta(db, 'owner_user_id');
  return val && val.trim().length > 0 ? val : null;
}

export function getDeviceId(db: SqlDatabase): string | null {
  return getMeta(db, 'device_id');
}

export function getBaseCurrency(db: SqlDatabase): string {
  return getMeta(db, 'base_currency') ?? 'INR';
}

/**
 * Stub handler invoked whenever a signed-in user differs from the DB's bound owner_user_id.
 * Throws typed OwnerMismatchError (never silently merges two accounts' data).
 */
export function handleOwnerMismatch(
  existingOwnerId = 'unknown',
  incomingUserId = 'unknown'
): never {
  throw new OwnerMismatchError(existingOwnerId, incomingUserId);
}

/**
 * Verifies that `incomingUserId` matches `owner_user_id`, or binds it if currently null.
 * Throws OwnerMismatchError via handleOwnerMismatch() if bound to a different user.
 */
export function bindOrVerifyOwner(
  db: SqlDatabase,
  incomingUserId: string,
  notifier: ChangeNotifier = defaultChangeNotifier
): void {
  const normalized = incomingUserId.trim().toLowerCase();
  if (!normalized) {
    throw new Error('Cannot bind empty user identifier');
  }

  const existing = getOwnerUserId(db);
  if (existing !== null) {
    if (existing.toLowerCase() !== normalized) {
      handleOwnerMismatch(existing, normalized);
    }
    return;
  }

  setMeta(db, 'owner_user_id', normalized, notifier);
}
