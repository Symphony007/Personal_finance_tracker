/**
 * Shared SQLite types, row records, and typed errors for Koshya Stage 9/10 v2.
 */

export type SqlBindValue = string | number | null | Uint8Array;

export interface SqlRunResult {
  changes: number;
  lastInsertRowId: number;
}

/**
 * Synchronous SQLite connection interface implemented identically by
 * expo-sqlite in production and node:sqlite in Jest tests.
 */
export interface SqlDatabase {
  readonly databasePath: string;
  execSync(sql: string): void;
  runSync(sql: string, params?: SqlBindValue[]): SqlRunResult;
  getFirstSync<T = Record<string, unknown>>(sql: string, params?: SqlBindValue[]): T | null;
  getAllSync<T = Record<string, unknown>>(sql: string, params?: SqlBindValue[]): T[];
  withTransactionSync<T>(fn: () => T): T;
  withExclusiveTransactionAsync?<T>(fn: (txDb: SqlDatabase) => Promise<T>): Promise<T>;
  closeSync(): void;
}

export class OwnerMismatchError extends Error {
  readonly code = 'OWNER_MISMATCH' as const;
  readonly existingOwnerId: string;
  readonly incomingUserId: string;

  constructor(existingOwnerId: string, incomingUserId: string) {
    super(
      `Local database is bound to a different account (${existingOwnerId}); refusing to merge incoming account (${incomingUserId}).`
    );
    this.name = 'OwnerMismatchError';
    this.existingOwnerId = existingOwnerId;
    this.incomingUserId = incomingUserId;
  }
}

export class DatabaseTooNewError extends Error {
  readonly code = 'DATABASE_TOO_NEW' as const;
  readonly dbVersion: number;
  readonly appVersion: number;

  constructor(dbVersion: number, appVersion: number) {
    super(
      `Database schema version ${dbVersion} is newer than app schema version ${appVersion}. Please update Koshya.`
    );
    this.name = 'DatabaseTooNewError';
    this.dbVersion = dbVersion;
    this.appVersion = appVersion;
  }
}

export class DatabaseCorruptionError extends Error {
  readonly code = 'DATABASE_CORRUPT' as const;
  readonly details: string;

  constructor(details: string) {
    super(`Database integrity check failed: ${details}`);
    this.name = 'DatabaseCorruptionError';
    this.details = details;
  }
}

export class MigrationFailedError extends Error {
  readonly code = 'MIGRATION_FAILED' as const;
  readonly fromVersion: number;
  readonly toVersion: number;
  readonly restoredBackup: boolean;
  readonly causeError?: unknown;

  constructor(
    fromVersion: number,
    toVersion: number,
    restoredBackup: boolean,
    causeError?: unknown
  ) {
    const causeMsg =
      causeError instanceof Error
        ? causeError.message
        : causeError
        ? String(causeError)
        : '';
    super(
      `Migration from v${fromVersion} to v${toVersion} failed${
        restoredBackup ? ' (previous database restored safely)' : ''
      }${causeMsg ? `: ${causeMsg}` : '.'}`
    );
    this.name = 'MigrationFailedError';
    this.fromVersion = fromVersion;
    this.toVersion = toVersion;
    this.restoredBackup = restoredBackup;
    this.causeError = causeError;
  }
}

export class ValidationError extends Error {
  readonly code = 'VALIDATION_ERROR' as const;
  readonly errors: string[];

  constructor(errors: string[]) {
    super(errors.join('; '));
    this.name = 'ValidationError';
    this.errors = errors;
  }
}

// ---------- Exact SQLite v2 Row Types ----------

export type AccountKind =
  | 'cash'
  | 'bank'
  | 'wallet'
  | 'credit_card'
  | 'loan'
  | 'brokerage';

export type CategoryKind = 'expense' | 'income';

export type TransactionKind = 'expense' | 'income' | 'transfer' | 'refund';

export type TransactionStatus = 'pending' | 'posted';

export type CategorySource = 'user' | 'rule' | 'ai' | 'default';

export type RevisionAction = 'create' | 'update' | 'delete' | 'restore';

export type OutboxOp = 'upsert' | 'delete';

export type OutboxState = 'pending' | 'inflight' | 'failed';

export type AssetClass =
  | 'equity'
  | 'etf'
  | 'mutual_fund'
  | 'crypto'
  | 'gold'
  | 'other';

export type PortfolioEventKind =
  | 'opening'
  | 'buy'
  | 'sell'
  | 'split'
  | 'dividend'
  | 'fee';

export interface AccountRow {
  id: string;
  name: string;
  kind: AccountKind;
  currency: string;
  opening_minor: number;
  archived: 0 | 1;
  sort_order: number;
  rev: number;
  created_at: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface CategoryRow {
  id: string;
  name: string;
  kind: CategoryKind;
  parent_id: string | null;
  is_system: 0 | 1;
  sort_order: number;
  rev: number;
  created_at: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface TransactionRow {
  id: string;
  kind: TransactionKind;
  status: TransactionStatus;
  account_id: string;
  to_account_id: string | null;
  amount_minor: number;
  currency: string;
  to_amount_minor: number | null;
  fx_rate: string | null;
  category_id: string | null;
  refund_of_id: string | null;
  recurring_id: string | null;
  occurred_on: string;
  note: string | null;
  category_source: CategorySource;
  pending_categorisation: 0 | 1;
  is_demo: 0 | 1;
  rev: number;
  created_at: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface TransactionSplitRow {
  id: string;
  transaction_id: string;
  category_id: string;
  amount_minor: number;
  note: string | null;
  rev: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface RecurringRuleRow {
  id: string;
  template_json: string;
  cadence: 'weekly' | 'monthly' | 'yearly';
  day_anchor: number;
  next_due_on: string;
  ends_on: string | null;
  active: 0 | 1;
  rev: number;
  created_at: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface TransactionRevisionRow {
  id: number;
  transaction_id: string;
  rev: number;
  action: RevisionAction;
  snapshot_json: string;
  at: number;
}

export interface InstrumentRow {
  id: string;
  asset_class: AssetClass;
  symbol: string;
  name: string;
  currency: string;
  qty_decimals: number;
  rev: number;
  created_at: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface PortfolioEventRow {
  id: string;
  instrument_id: string;
  kind: PortfolioEventKind;
  occurred_on: string;
  qty: string | null;
  unit_price: string | null;
  fee_minor: number;
  split_num: number | null;
  split_den: number | null;
  cash_account_id: string | null;
  cost_basis_known: 0 | 1;
  note: string | null;
  rev: number;
  created_at: number;
  updated_at: number;
  deleted_at: number | null;
}

export interface SettingRow {
  key: string;
  value: string;
  updated_at: number;
}

export interface OutboxRow {
  seq: number;
  op_id: string;
  entity: string;
  entity_id: string;
  op: OutboxOp;
  base_rev: number;
  payload_json: string | null;
  created_at: number;
  attempts: number;
  last_error: string | null;
  state: OutboxState;
}
