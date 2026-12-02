import {
  AccountKind,
  AccountRow,
  AssetClass,
  CategoryKind,
  CategoryRow,
  CategorySource,
  InstrumentRow,
  PortfolioEventKind,
  PortfolioEventRow,
  RecurringRuleRow,
  SettingRow,
  SqlDatabase,
  TransactionKind,
  TransactionRow,
  TransactionSplitRow,
  TransactionStatus,
  ValidationError,
} from './types';
import { ChangeNotifier, defaultChangeNotifier } from './changeNotifier';
import { runInTransaction } from './unitOfWork';
import { isValidIsoDate } from '../domain/accounting';
import { isPositiveDecimalString } from '../utils/decimal';
import { getBaseCurrency } from './meta';

export const EXPORT_FORMAT_V2 = 'koshya.export.v2' as const;
export const EXPORT_VERSION_V2 = 2 as const;

export interface KoshyaExportV2 {
  format: typeof EXPORT_FORMAT_V2;
  version: typeof EXPORT_VERSION_V2;
  exportedAt: string;
  baseCurrency: string;
  encrypted: false;
  accounts: AccountRow[];
  categories: CategoryRow[];
  transactions: TransactionRow[];
  transaction_splits: TransactionSplitRow[];
  recurring_rules: RecurringRuleRow[];
  instruments: InstrumentRow[];
  portfolio_events: PortfolioEventRow[];
  settings: SettingRow[];
  recoveryWarnings?: string[];
}

export interface ImportSummary {
  inserted: number;
  updated: number;
  skippedLowerOrEqualRev: number;
}

const VALID_ACCOUNT_KINDS = new Set<AccountKind>([
  'cash',
  'bank',
  'wallet',
  'credit_card',
  'loan',
  'brokerage',
]);
const VALID_CATEGORY_KINDS = new Set<CategoryKind>(['expense', 'income']);
const VALID_TX_KINDS = new Set<TransactionKind>([
  'expense',
  'income',
  'transfer',
  'refund',
]);
const VALID_TX_STATUSES = new Set<TransactionStatus>(['pending', 'posted']);
const VALID_CATEGORY_SOURCES = new Set<CategorySource>([
  'user',
  'rule',
  'ai',
  'default',
]);
const VALID_ASSET_CLASSES = new Set<AssetClass>([
  'equity',
  'etf',
  'mutual_fund',
  'crypto',
  'gold',
  'other',
]);
const VALID_PE_KINDS = new Set<PortfolioEventKind>([
  'opening',
  'buy',
  'sell',
  'split',
  'dividend',
  'fee',
]);

/**
 * Creates a clean, consistent SQLite snapshot file at `destPath` using `VACUUM INTO`.
 * Never raw-copies a live WAL database file.
 */
export function vacuumIntoSnapshot(db: SqlDatabase, destPath: string): void {
  const escaped = destPath.replace(/'/g, "''");
  db.execSync(`VACUUM INTO '${escaped}';`);
}

/**
 * Exports all local data in JSON format version 2 (unencrypted).
 * Never exports or trusts `owner_user_id`.
 */
export function exportJsonV2(db: SqlDatabase): KoshyaExportV2 {
  return {
    format: EXPORT_FORMAT_V2,
    version: EXPORT_VERSION_V2,
    exportedAt: new Date().toISOString(),
    baseCurrency: getBaseCurrency(db),
    encrypted: false,
    accounts: db.getAllSync<AccountRow>('SELECT * FROM accounts'),
    categories: db.getAllSync<CategoryRow>('SELECT * FROM categories'),
    transactions: db.getAllSync<TransactionRow>('SELECT * FROM transactions'),
    transaction_splits: db.getAllSync<TransactionSplitRow>('SELECT * FROM transaction_splits'),
    recurring_rules: db.getAllSync<RecurringRuleRow>('SELECT * FROM recurring_rules'),
    instruments: db.getAllSync<InstrumentRow>('SELECT * FROM instruments'),
    portfolio_events: db.getAllSync<PortfolioEventRow>('SELECT * FROM portfolio_events'),
    settings: db.getAllSync<SettingRow>('SELECT * FROM settings'),
  };
}

/**
 * Best-effort recovery export when `quick_check` or migration failed:
 * reads whatever tables are readable without failing on a single damaged table.
 */
export function exportReadableDataV2(db: SqlDatabase): KoshyaExportV2 {
  const warnings: string[] = [];

  const readTable = <T>(table: string): T[] => {
    try {
      return db.getAllSync<T>(`SELECT * FROM ${table}`);
    } catch (err) {
      warnings.push(
        `Could not read ${table}: ${err instanceof Error ? err.message : String(err)}`
      );
      return [];
    }
  };

  let baseCurrency = 'INR';
  try {
    baseCurrency = getBaseCurrency(db);
  } catch {
    warnings.push('Could not read meta.base_currency; defaulted to INR.');
  }

  return {
    format: EXPORT_FORMAT_V2,
    version: EXPORT_VERSION_V2,
    exportedAt: new Date().toISOString(),
    baseCurrency,
    encrypted: false,
    accounts: readTable<AccountRow>('accounts'),
    categories: readTable<CategoryRow>('categories'),
    transactions: readTable<TransactionRow>('transactions'),
    transaction_splits: readTable<TransactionSplitRow>('transaction_splits'),
    recurring_rules: readTable<RecurringRuleRow>('recurring_rules'),
    instruments: readTable<InstrumentRow>('instruments'),
    portfolio_events: readTable<PortfolioEventRow>('portfolio_events'),
    settings: readTable<SettingRow>('settings'),
    recoveryWarnings: warnings,
  };
}

function isNonEmptyString(val: unknown): val is string {
  return typeof val === 'string' && val.trim().length > 0;
}

function isPositiveInt(val: unknown): val is number {
  return typeof val === 'number' && Number.isSafeInteger(val) && val > 0;
}

function isSafeInt(val: unknown): val is number {
  return typeof val === 'number' && Number.isSafeInteger(val);
}

function isZeroOrOne(val: unknown): val is 0 | 1 {
  return val === 0 || val === 1;
}

/**
 * Validates an incoming v2 JSON payload strictly, returning a normalized copy
 * with all validation failures listed cleanly.
 */
export function validateImportPayloadV2(
  rawInput: unknown,
  existingDb?: SqlDatabase
): { payload: KoshyaExportV2; errors: string[] } {
  const errors: string[] = [];

  if (!rawInput || typeof rawInput !== 'object' || Array.isArray(rawInput)) {
    return {
      payload: null as unknown as KoshyaExportV2,
      errors: ['Root export payload must be a JSON object.'],
    };
  }

  const obj = rawInput as Record<string, unknown>;
  if (obj.version !== EXPORT_VERSION_V2) {
    errors.push(`Unsupported export version "${String(obj.version)}"; expected ${EXPORT_VERSION_V2}.`);
  }
  if (obj.format !== undefined && obj.format !== EXPORT_FORMAT_V2) {
    errors.push(`Invalid export format "${String(obj.format)}"; expected "${EXPORT_FORMAT_V2}".`);
  }

  const ensureArray = (key: string, optional = false): unknown[] => {
    if (obj[key] === undefined && optional) return [];
    if (!Array.isArray(obj[key])) {
      errors.push(`"${key}" must be an array.`);
      return [];
    }
    return obj[key] as unknown[];
  };

  const rawAccounts = ensureArray('accounts');
  const rawCategories = ensureArray('categories');
  const rawTransactions = ensureArray('transactions');
  const rawSplits = ensureArray('transaction_splits', true);
  const rawRules = ensureArray('recurring_rules', true);
  const rawInstruments = ensureArray('instruments', true);
  const rawEvents = ensureArray('portfolio_events', true);
  const rawSettings = ensureArray('settings', true);

  // Build known ID sets (existing DB + incoming valid IDs) to catch dangling references
  const accountIds = new Set<string>();
  const categoryIds = new Set<string>();
  const txById = new Map<string, { kind: unknown; amount_minor: unknown }>();
  const ruleIds = new Set<string>();
  const instrumentIds = new Set<string>();

  if (existingDb) {
    for (const r of existingDb.getAllSync<{ id: string }>('SELECT id FROM accounts')) {
      accountIds.add(r.id);
    }
    for (const r of existingDb.getAllSync<{ id: string }>('SELECT id FROM categories')) {
      categoryIds.add(r.id);
    }
    for (const r of existingDb.getAllSync<{ id: string; kind: string; amount_minor: number }>(
      'SELECT id, kind, amount_minor FROM transactions'
    )) {
      txById.set(r.id, { kind: r.kind, amount_minor: r.amount_minor });
    }
    for (const r of existingDb.getAllSync<{ id: string }>('SELECT id FROM recurring_rules')) {
      ruleIds.add(r.id);
    }
    for (const r of existingDb.getAllSync<{ id: string }>('SELECT id FROM instruments')) {
      instrumentIds.add(r.id);
    }
  }

  // Validate accounts
  const validAccounts: AccountRow[] = [];
  rawAccounts.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`accounts[${idx}]: must be an object.`);
      return;
    }
    const a = item as Record<string, unknown>;
    if (!isNonEmptyString(a.id)) errors.push(`accounts[${idx}]: missing id.`);
    if (!isNonEmptyString(a.name) || a.name.trim().length > 60) {
      errors.push(`accounts[${idx}] (${String(a.id)}): name must be 1..60 characters.`);
    }
    if (!VALID_ACCOUNT_KINDS.has(a.kind as AccountKind)) {
      errors.push(`accounts[${idx}] (${String(a.id)}): unknown account kind "${String(a.kind)}".`);
    }
    if (typeof a.currency !== 'string' || a.currency.length !== 3) {
      errors.push(`accounts[${idx}] (${String(a.id)}): invalid 3-letter currency "${String(a.currency)}".`);
    }
    if (!isSafeInt(a.opening_minor)) {
      errors.push(`accounts[${idx}] (${String(a.id)}): opening_minor must be an integer.`);
    }
    if (!isPositiveInt(a.rev)) {
      errors.push(`accounts[${idx}] (${String(a.id)}): rev must be a positive integer.`);
    }
    if (!isSafeInt(a.created_at) || !isSafeInt(a.updated_at)) {
      errors.push(`accounts[${idx}] (${String(a.id)}): created_at/updated_at must be integer timestamps.`);
    }
    if (a.deleted_at !== null && a.deleted_at !== undefined && !isSafeInt(a.deleted_at)) {
      errors.push(`accounts[${idx}] (${String(a.id)}): deleted_at must be null or integer.`);
    }
    if (isNonEmptyString(a.id)) {
      accountIds.add(a.id);
    }
    validAccounts.push({
      id: String(a.id),
      name: String(a.name),
      kind: a.kind as AccountKind,
      currency: String(a.currency),
      opening_minor: Number(a.opening_minor ?? 0),
      archived: isZeroOrOne(a.archived) ? a.archived : 0,
      sort_order: isSafeInt(a.sort_order) ? a.sort_order : 0,
      rev: Number(a.rev),
      created_at: Number(a.created_at),
      updated_at: Number(a.updated_at),
      deleted_at: a.deleted_at === null || a.deleted_at === undefined ? null : Number(a.deleted_at),
    });
  });

  // First pass collect category IDs, then validate parent_id refs
  for (const item of rawCategories) {
    if (item && typeof item === 'object' && isNonEmptyString((item as Record<string, unknown>).id)) {
      categoryIds.add((item as Record<string, unknown>).id as string);
    }
  }
  const validCategories: CategoryRow[] = [];
  rawCategories.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`categories[${idx}]: must be an object.`);
      return;
    }
    const c = item as Record<string, unknown>;
    if (!isNonEmptyString(c.id)) errors.push(`categories[${idx}]: missing id.`);
    if (!isNonEmptyString(c.name) || c.name.trim().length > 40) {
      errors.push(`categories[${idx}] (${String(c.id)}): name must be 1..40 characters.`);
    }
    if (!VALID_CATEGORY_KINDS.has(c.kind as CategoryKind)) {
      errors.push(`categories[${idx}] (${String(c.id)}): unknown category kind "${String(c.kind)}".`);
    }
    if (c.parent_id !== null && c.parent_id !== undefined) {
      if (!isNonEmptyString(c.parent_id) || !categoryIds.has(c.parent_id)) {
        errors.push(`categories[${idx}] (${String(c.id)}): dangling parent_id "${String(c.parent_id)}".`);
      }
    }
    if (!isPositiveInt(c.rev)) {
      errors.push(`categories[${idx}] (${String(c.id)}): rev must be a positive integer.`);
    }
    if (!isSafeInt(c.created_at) || !isSafeInt(c.updated_at)) {
      errors.push(`categories[${idx}] (${String(c.id)}): created_at/updated_at must be integers.`);
    }
    validCategories.push({
      id: String(c.id),
      name: String(c.name),
      kind: c.kind as CategoryKind,
      parent_id: c.parent_id ? String(c.parent_id) : null,
      is_system: isZeroOrOne(c.is_system) ? c.is_system : 0,
      sort_order: isSafeInt(c.sort_order) ? c.sort_order : 0,
      rev: Number(c.rev),
      created_at: Number(c.created_at),
      updated_at: Number(c.updated_at),
      deleted_at: c.deleted_at === null || c.deleted_at === undefined ? null : Number(c.deleted_at),
    });
  });

  // Validate recurring rules
  const validRules: RecurringRuleRow[] = [];
  rawRules.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`recurring_rules[${idx}]: must be an object.`);
      return;
    }
    const r = item as Record<string, unknown>;
    if (!isNonEmptyString(r.id)) errors.push(`recurring_rules[${idx}]: missing id.`);
    else ruleIds.add(r.id);
    if (typeof r.template_json !== 'string') {
      errors.push(`recurring_rules[${idx}] (${String(r.id)}): template_json must be a string.`);
    }
    if (!['weekly', 'monthly', 'yearly'].includes(String(r.cadence))) {
      errors.push(`recurring_rules[${idx}] (${String(r.id)}): unknown cadence "${String(r.cadence)}".`);
    }
    if (!isSafeInt(r.day_anchor) || r.day_anchor < 1 || r.day_anchor > 31) {
      errors.push(`recurring_rules[${idx}] (${String(r.id)}): day_anchor must be 1..31.`);
    }
    if (!isPositiveInt(r.rev)) {
      errors.push(`recurring_rules[${idx}] (${String(r.id)}): rev must be positive integer.`);
    }
    validRules.push({
      id: String(r.id),
      template_json: String(r.template_json),
      cadence: r.cadence as RecurringRuleRow['cadence'],
      day_anchor: Number(r.day_anchor),
      next_due_on: String(r.next_due_on),
      ends_on: r.ends_on ? String(r.ends_on) : null,
      active: isZeroOrOne(r.active) ? r.active : 1,
      rev: Number(r.rev),
      created_at: Number(r.created_at),
      updated_at: Number(r.updated_at),
      deleted_at: r.deleted_at === null || r.deleted_at === undefined ? null : Number(r.deleted_at),
    });
  });

  // Pre-register incoming transactions so refund_of_id checks work regardless of array order
  for (const item of rawTransactions) {
    if (item && typeof item === 'object') {
      const t = item as Record<string, unknown>;
      if (isNonEmptyString(t.id)) {
        txById.set(t.id, { kind: t.kind, amount_minor: t.amount_minor });
      }
    }
  }

  // Validate transactions
  const validTransactions: TransactionRow[] = [];
  rawTransactions.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`transactions[${idx}]: must be an object.`);
      return;
    }
    const t = item as Record<string, unknown>;
    const tid = String(t.id ?? `index-${idx}`);
    if (!isNonEmptyString(t.id)) errors.push(`transactions[${idx}]: missing id.`);
    if (!VALID_TX_KINDS.has(t.kind as TransactionKind)) {
      errors.push(`transactions[${idx}] (${tid}): unknown kind "${String(t.kind)}".`);
    }
    const status = (t.status ?? 'posted') as TransactionStatus;
    if (!VALID_TX_STATUSES.has(status)) {
      errors.push(`transactions[${idx}] (${tid}): unknown status "${String(t.status)}".`);
    }
    if (!isPositiveInt(t.amount_minor)) {
      errors.push(`transactions[${idx}] (${tid}): amount_minor must be a positive integer (got ${String(t.amount_minor)}).`);
    }
    if (typeof t.currency !== 'string' || t.currency.length !== 3) {
      errors.push(`transactions[${idx}] (${tid}): invalid 3-letter currency "${String(t.currency)}".`);
    }
    if (!isNonEmptyString(t.occurred_on) || !isValidIsoDate(t.occurred_on)) {
      errors.push(`transactions[${idx}] (${tid}): invalid occurred_on date "${String(t.occurred_on)}".`);
    }
    if (!isNonEmptyString(t.account_id) || !accountIds.has(t.account_id)) {
      errors.push(`transactions[${idx}] (${tid}): dangling account_id "${String(t.account_id)}".`);
    }

    if (t.kind === 'transfer') {
      if (!isNonEmptyString(t.to_account_id) || !accountIds.has(t.to_account_id)) {
        errors.push(`transactions[${idx}] (${tid}): transfer has missing/dangling to_account_id "${String(t.to_account_id)}".`);
      } else if (t.to_account_id === t.account_id) {
        errors.push(`transactions[${idx}] (${tid}): transfer to_account_id cannot equal account_id.`);
      }
      if (t.category_id !== null && t.category_id !== undefined) {
        errors.push(`transactions[${idx}] (${tid}): transfer must not carry category_id.`);
      }
      if (t.to_amount_minor !== null && t.to_amount_minor !== undefined && !isPositiveInt(t.to_amount_minor)) {
        errors.push(`transactions[${idx}] (${tid}): to_amount_minor must be positive integer.`);
      }
      if (t.fx_rate !== null && t.fx_rate !== undefined && !isPositiveDecimalString(String(t.fx_rate))) {
        errors.push(`transactions[${idx}] (${tid}): invalid fx_rate "${String(t.fx_rate)}".`);
      }
    } else {
      if (t.to_account_id !== null && t.to_account_id !== undefined) {
        errors.push(`transactions[${idx}] (${tid}): non-transfer must have null to_account_id.`);
      }
      if (t.to_amount_minor !== null && t.to_amount_minor !== undefined) {
        errors.push(`transactions[${idx}] (${tid}): non-transfer must have null to_amount_minor.`);
      }
    }

    if (t.category_id !== null && t.category_id !== undefined) {
      if (!isNonEmptyString(t.category_id) || !categoryIds.has(t.category_id)) {
        errors.push(`transactions[${idx}] (${tid}): dangling category_id "${String(t.category_id)}".`);
      }
    }

    if (t.refund_of_id !== null && t.refund_of_id !== undefined) {
      if (t.kind !== 'refund') {
        errors.push(`transactions[${idx}] (${tid}): only refunds may set refund_of_id.`);
      } else if (!isNonEmptyString(t.refund_of_id) || !txById.has(t.refund_of_id)) {
        errors.push(`transactions[${idx}] (${tid}): dangling refund_of_id "${String(t.refund_of_id)}".`);
      } else if (txById.get(t.refund_of_id)?.kind !== 'expense') {
        errors.push(`transactions[${idx}] (${tid}): refund_of_id "${t.refund_of_id}" does not reference an expense.`);
      }
    }

    if (t.recurring_id !== null && t.recurring_id !== undefined) {
      if (!isNonEmptyString(t.recurring_id) || !ruleIds.has(t.recurring_id)) {
        errors.push(`transactions[${idx}] (${tid}): dangling recurring_id "${String(t.recurring_id)}".`);
      }
    }

    if (t.note !== null && t.note !== undefined && (typeof t.note !== 'string' || t.note.length > 500)) {
      errors.push(`transactions[${idx}] (${tid}): note must be null or string <= 500 chars.`);
    }

    const catSource = (t.category_source ?? 'user') as CategorySource;
    if (!VALID_CATEGORY_SOURCES.has(catSource)) {
      errors.push(`transactions[${idx}] (${tid}): unknown category_source "${String(t.category_source)}".`);
    }

    if (!isPositiveInt(t.rev)) {
      errors.push(`transactions[${idx}] (${tid}): rev must be a positive integer.`);
    }
    if (!isSafeInt(t.created_at) || !isSafeInt(t.updated_at)) {
      errors.push(`transactions[${idx}] (${tid}): created_at/updated_at must be integers.`);
    }
    if (t.deleted_at !== null && t.deleted_at !== undefined && !isSafeInt(t.deleted_at)) {
      errors.push(`transactions[${idx}] (${tid}): deleted_at must be null or integer.`);
    }

    validTransactions.push({
      id: String(t.id),
      kind: t.kind as TransactionKind,
      status,
      account_id: String(t.account_id),
      to_account_id: t.to_account_id ? String(t.to_account_id) : null,
      amount_minor: Number(t.amount_minor),
      currency: String(t.currency),
      to_amount_minor:
        t.to_amount_minor !== null && t.to_amount_minor !== undefined
          ? Number(t.to_amount_minor)
          : null,
      fx_rate: t.fx_rate ? String(t.fx_rate) : null,
      category_id: t.category_id ? String(t.category_id) : null,
      refund_of_id: t.refund_of_id ? String(t.refund_of_id) : null,
      recurring_id: t.recurring_id ? String(t.recurring_id) : null,
      occurred_on: String(t.occurred_on),
      note: t.note !== null && t.note !== undefined ? String(t.note) : null,
      category_source: catSource,
      pending_categorisation: isZeroOrOne(t.pending_categorisation) ? t.pending_categorisation : 0,
      is_demo: isZeroOrOne(t.is_demo) ? t.is_demo : 0,
      rev: Number(t.rev),
      created_at: Number(t.created_at),
      updated_at: Number(t.updated_at),
      deleted_at:
        t.deleted_at !== null && t.deleted_at !== undefined ? Number(t.deleted_at) : null,
    });
  });

  // Validate transaction_splits
  const validSplits: TransactionSplitRow[] = [];
  const splitSumByTx = new Map<string, number>();
  rawSplits.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`transaction_splits[${idx}]: must be an object.`);
      return;
    }
    const s = item as Record<string, unknown>;
    if (!isNonEmptyString(s.id)) errors.push(`transaction_splits[${idx}]: missing id.`);
    if (!isNonEmptyString(s.transaction_id) || !txById.has(s.transaction_id)) {
      errors.push(`transaction_splits[${idx}] (${String(s.id)}): dangling transaction_id "${String(s.transaction_id)}".`);
    }
    if (!isNonEmptyString(s.category_id) || !categoryIds.has(s.category_id)) {
      errors.push(`transaction_splits[${idx}] (${String(s.id)}): dangling category_id "${String(s.category_id)}".`);
    }
    if (!isPositiveInt(s.amount_minor)) {
      errors.push(`transaction_splits[${idx}] (${String(s.id)}): amount_minor must be positive integer.`);
    }
    if (!isPositiveInt(s.rev)) {
      errors.push(`transaction_splits[${idx}] (${String(s.id)}): rev must be positive integer.`);
    }
    if (
      (s.deleted_at === null || s.deleted_at === undefined) &&
      isNonEmptyString(s.transaction_id) &&
      isPositiveInt(s.amount_minor)
    ) {
      const nextSum = (splitSumByTx.get(s.transaction_id) ?? 0) + s.amount_minor;
      splitSumByTx.set(s.transaction_id, nextSum);
      const parent = txById.get(s.transaction_id);
      if (parent && isPositiveInt(parent.amount_minor) && nextSum > parent.amount_minor) {
        errors.push(`transaction_splits[${idx}] (${String(s.id)}): splits exceed parent transaction amount.`);
      }
    }
    validSplits.push({
      id: String(s.id),
      transaction_id: String(s.transaction_id),
      category_id: String(s.category_id),
      amount_minor: Number(s.amount_minor),
      note: s.note !== null && s.note !== undefined ? String(s.note) : null,
      rev: Number(s.rev),
      updated_at: Number(s.updated_at),
      deleted_at:
        s.deleted_at !== null && s.deleted_at !== undefined ? Number(s.deleted_at) : null,
    });
  });

  // Validate instruments
  const validInstruments: InstrumentRow[] = [];
  rawInstruments.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`instruments[${idx}]: must be an object.`);
      return;
    }
    const inst = item as Record<string, unknown>;
    if (!isNonEmptyString(inst.id)) errors.push(`instruments[${idx}]: missing id.`);
    else instrumentIds.add(inst.id);
    if (!VALID_ASSET_CLASSES.has(inst.asset_class as AssetClass)) {
      errors.push(`instruments[${idx}] (${String(inst.id)}): unknown asset_class "${String(inst.asset_class)}".`);
    }
    if (!isNonEmptyString(inst.symbol)) errors.push(`instruments[${idx}] (${String(inst.id)}): missing symbol.`);
    if (!isNonEmptyString(inst.name)) errors.push(`instruments[${idx}] (${String(inst.id)}): missing name.`);
    if (typeof inst.currency !== 'string' || inst.currency.length !== 3) {
      errors.push(`instruments[${idx}] (${String(inst.id)}): invalid currency.`);
    }
    if (!isPositiveInt(inst.rev)) errors.push(`instruments[${idx}] (${String(inst.id)}): rev must be positive integer.`);
    validInstruments.push({
      id: String(inst.id),
      asset_class: inst.asset_class as AssetClass,
      symbol: String(inst.symbol),
      name: String(inst.name),
      currency: String(inst.currency),
      qty_decimals: isSafeInt(inst.qty_decimals) ? inst.qty_decimals : 4,
      rev: Number(inst.rev),
      created_at: Number(inst.created_at),
      updated_at: Number(inst.updated_at),
      deleted_at:
        inst.deleted_at !== null && inst.deleted_at !== undefined
          ? Number(inst.deleted_at)
          : null,
    });
  });

  // Validate portfolio_events
  const validEvents: PortfolioEventRow[] = [];
  rawEvents.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`portfolio_events[${idx}]: must be an object.`);
      return;
    }
    const ev = item as Record<string, unknown>;
    if (!isNonEmptyString(ev.id)) errors.push(`portfolio_events[${idx}]: missing id.`);
    if (!isNonEmptyString(ev.instrument_id) || !instrumentIds.has(ev.instrument_id)) {
      errors.push(`portfolio_events[${idx}] (${String(ev.id)}): dangling instrument_id "${String(ev.instrument_id)}".`);
    }
    if (!VALID_PE_KINDS.has(ev.kind as PortfolioEventKind)) {
      errors.push(`portfolio_events[${idx}] (${String(ev.id)}): unknown kind "${String(ev.kind)}".`);
    }
    if (!isNonEmptyString(ev.occurred_on) || !isValidIsoDate(ev.occurred_on)) {
      errors.push(`portfolio_events[${idx}] (${String(ev.id)}): invalid occurred_on "${String(ev.occurred_on)}".`);
    }
    if (['buy', 'sell', 'opening'].includes(String(ev.kind))) {
      if (!isNonEmptyString(ev.qty) || !isPositiveDecimalString(ev.qty)) {
        errors.push(`portfolio_events[${idx}] (${String(ev.id)}): invalid qty "${String(ev.qty)}".`);
      }
      if (!isNonEmptyString(ev.unit_price) || !isPositiveDecimalString(ev.unit_price)) {
        errors.push(`portfolio_events[${idx}] (${String(ev.id)}): invalid unit_price "${String(ev.unit_price)}".`);
      }
    }
    if (ev.cash_account_id !== null && ev.cash_account_id !== undefined) {
      if (!isNonEmptyString(ev.cash_account_id) || !accountIds.has(ev.cash_account_id)) {
        errors.push(`portfolio_events[${idx}] (${String(ev.id)}): dangling cash_account_id "${String(ev.cash_account_id)}".`);
      }
    }
    if (!isPositiveInt(ev.rev)) {
      errors.push(`portfolio_events[${idx}] (${String(ev.id)}): rev must be positive integer.`);
    }
    validEvents.push({
      id: String(ev.id),
      instrument_id: String(ev.instrument_id),
      kind: ev.kind as PortfolioEventKind,
      occurred_on: String(ev.occurred_on),
      qty: ev.qty ? String(ev.qty) : null,
      unit_price: ev.unit_price ? String(ev.unit_price) : null,
      fee_minor: isSafeInt(ev.fee_minor) ? ev.fee_minor : 0,
      split_num: isSafeInt(ev.split_num) ? ev.split_num : null,
      split_den: isSafeInt(ev.split_den) ? ev.split_den : null,
      cash_account_id: ev.cash_account_id ? String(ev.cash_account_id) : null,
      cost_basis_known: isZeroOrOne(ev.cost_basis_known) ? ev.cost_basis_known : 1,
      note: ev.note !== null && ev.note !== undefined ? String(ev.note) : null,
      rev: Number(ev.rev),
      created_at: Number(ev.created_at),
      updated_at: Number(ev.updated_at),
      deleted_at:
        ev.deleted_at !== null && ev.deleted_at !== undefined ? Number(ev.deleted_at) : null,
    });
  });

  // Validate settings
  const validSettings: SettingRow[] = [];
  rawSettings.forEach((item, idx) => {
    if (!item || typeof item !== 'object') {
      errors.push(`settings[${idx}]: must be an object.`);
      return;
    }
    const s = item as Record<string, unknown>;
    if (!isNonEmptyString(s.key) || typeof s.value !== 'string' || !isSafeInt(s.updated_at)) {
      errors.push(`settings[${idx}]: invalid key/value/updated_at.`);
      return;
    }
    validSettings.push({
      key: s.key,
      value: s.value,
      updated_at: s.updated_at,
    });
  });

  return {
    payload: {
      format: EXPORT_FORMAT_V2,
      version: EXPORT_VERSION_V2,
      exportedAt: typeof obj.exportedAt === 'string' ? obj.exportedAt : new Date().toISOString(),
      baseCurrency: typeof obj.baseCurrency === 'string' ? obj.baseCurrency : 'INR',
      encrypted: false,
      accounts: validAccounts,
      categories: validCategories,
      transactions: validTransactions,
      transaction_splits: validSplits,
      recurring_rules: validRules,
      instruments: validInstruments,
      portfolio_events: validEvents,
      settings: validSettings,
    },
    errors,
  };
}

/**
 * Validates and imports a JSON v2 export all-or-nothing inside one unit of work.
 * Merges by id where higher `rev` wins.
 * Never trusts or modifies `owner_user_id`.
 */
export function importJsonV2(
  db: SqlDatabase,
  rawJson: unknown,
  notifier: ChangeNotifier = defaultChangeNotifier
): ImportSummary {
  const { payload, errors } = validateImportPayloadV2(rawJson, db);
  if (errors.length > 0) {
    throw new ValidationError(errors);
  }

  let inserted = 0;
  let updated = 0;
  let skippedLowerOrEqualRev = 0;

  runInTransaction(
    db,
    (ctx) => {
      // 1. Accounts
      for (const acc of payload.accounts) {
        const existing = ctx.db.getFirstSync<AccountRow>(
          'SELECT * FROM accounts WHERE id = ?',
          [acc.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO accounts (id, name, kind, currency, opening_minor, archived, sort_order, rev, created_at, updated_at, deleted_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              acc.id,
              acc.name,
              acc.kind,
              acc.currency,
              acc.opening_minor,
              acc.archived,
              acc.sort_order,
              acc.rev,
              acc.created_at,
              acc.updated_at,
              acc.deleted_at,
            ],
            ['accounts']
          );
          ctx.enqueueOutbox({
            entity: 'accounts',
            entity_id: acc.id,
            op: acc.deleted_at !== null ? 'delete' : 'upsert',
            base_rev: 0,
            payload: acc,
          });
          inserted += 1;
        } else if (acc.rev > existing.rev) {
          ctx.runSql(
            `UPDATE accounts SET name=?, kind=?, currency=?, opening_minor=?, archived=?, sort_order=?, rev=?, created_at=?, updated_at=?, deleted_at=? WHERE id=?`,
            [
              acc.name,
              acc.kind,
              acc.currency,
              acc.opening_minor,
              acc.archived,
              acc.sort_order,
              acc.rev,
              acc.created_at,
              acc.updated_at,
              acc.deleted_at,
              acc.id,
            ],
            ['accounts']
          );
          ctx.enqueueOutbox({
            entity: 'accounts',
            entity_id: acc.id,
            op: acc.deleted_at !== null ? 'delete' : 'upsert',
            base_rev: existing.rev,
            payload: acc,
          });
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 2. Categories (parents before children)
      const catsOrdered = [
        ...payload.categories.filter((c) => c.parent_id === null),
        ...payload.categories.filter((c) => c.parent_id !== null),
      ];
      for (const cat of catsOrdered) {
        const existing = ctx.db.getFirstSync<CategoryRow>(
          'SELECT * FROM categories WHERE id = ?',
          [cat.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO categories (id, name, kind, parent_id, is_system, sort_order, rev, created_at, updated_at, deleted_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              cat.id,
              cat.name,
              cat.kind,
              cat.parent_id,
              cat.is_system,
              cat.sort_order,
              cat.rev,
              cat.created_at,
              cat.updated_at,
              cat.deleted_at,
            ],
            ['categories']
          );
          ctx.enqueueOutbox({
            entity: 'categories',
            entity_id: cat.id,
            op: cat.deleted_at !== null ? 'delete' : 'upsert',
            base_rev: 0,
            payload: cat,
          });
          inserted += 1;
        } else if (cat.rev > existing.rev) {
          ctx.runSql(
            `UPDATE categories SET name=?, kind=?, parent_id=?, is_system=?, sort_order=?, rev=?, created_at=?, updated_at=?, deleted_at=? WHERE id=?`,
            [
              cat.name,
              cat.kind,
              cat.parent_id,
              cat.is_system,
              cat.sort_order,
              cat.rev,
              cat.created_at,
              cat.updated_at,
              cat.deleted_at,
              cat.id,
            ],
            ['categories']
          );
          ctx.enqueueOutbox({
            entity: 'categories',
            entity_id: cat.id,
            op: cat.deleted_at !== null ? 'delete' : 'upsert',
            base_rev: existing.rev,
            payload: cat,
          });
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 3. Recurring rules
      for (const rule of payload.recurring_rules) {
        const existing = ctx.db.getFirstSync<RecurringRuleRow>(
          'SELECT * FROM recurring_rules WHERE id = ?',
          [rule.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO recurring_rules (id, template_json, cadence, day_anchor, next_due_on, ends_on, active, rev, created_at, updated_at, deleted_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              rule.id,
              rule.template_json,
              rule.cadence,
              rule.day_anchor,
              rule.next_due_on,
              rule.ends_on,
              rule.active,
              rule.rev,
              rule.created_at,
              rule.updated_at,
              rule.deleted_at,
            ],
            ['recurring_rules']
          );
          inserted += 1;
        } else if (rule.rev > existing.rev) {
          ctx.runSql(
            `UPDATE recurring_rules SET template_json=?, cadence=?, day_anchor=?, next_due_on=?, ends_on=?, active=?, rev=?, created_at=?, updated_at=?, deleted_at=? WHERE id=?`,
            [
              rule.template_json,
              rule.cadence,
              rule.day_anchor,
              rule.next_due_on,
              rule.ends_on,
              rule.active,
              rule.rev,
              rule.created_at,
              rule.updated_at,
              rule.deleted_at,
              rule.id,
            ],
            ['recurring_rules']
          );
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 4. Transactions (non-refunds first so refund_of_id trigger finds referenced expense)
      const txOrdered = [
        ...payload.transactions.filter((t) => t.kind !== 'refund'),
        ...payload.transactions.filter((t) => t.kind === 'refund'),
      ];
      for (const tx of txOrdered) {
        const existing = ctx.db.getFirstSync<TransactionRow>(
          'SELECT * FROM transactions WHERE id = ?',
          [tx.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO transactions (
              id, kind, status, account_id, to_account_id, amount_minor, currency,
              to_amount_minor, fx_rate, category_id, refund_of_id, recurring_id,
              occurred_on, note, category_source, pending_categorisation, is_demo,
              rev, created_at, updated_at, deleted_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              tx.id,
              tx.kind,
              tx.status,
              tx.account_id,
              tx.to_account_id,
              tx.amount_minor,
              tx.currency,
              tx.to_amount_minor,
              tx.fx_rate,
              tx.category_id,
              tx.refund_of_id,
              tx.recurring_id,
              tx.occurred_on,
              tx.note,
              tx.category_source,
              tx.pending_categorisation,
              tx.is_demo,
              tx.rev,
              tx.created_at,
              tx.updated_at,
              tx.deleted_at,
            ],
            ['transactions']
          );
          ctx.recordTransactionChange({
            action: tx.deleted_at !== null ? 'delete' : 'create',
            row: tx,
            baseRev: 0,
          });
          inserted += 1;
        } else if (tx.rev > existing.rev) {
          ctx.runSql(
            `UPDATE transactions SET
              kind=?, status=?, account_id=?, to_account_id=?, amount_minor=?, currency=?,
              to_amount_minor=?, fx_rate=?, category_id=?, refund_of_id=?, recurring_id=?,
              occurred_on=?, note=?, category_source=?, pending_categorisation=?, is_demo=?,
              rev=?, created_at=?, updated_at=?, deleted_at=?
             WHERE id=?`,
            [
              tx.kind,
              tx.status,
              tx.account_id,
              tx.to_account_id,
              tx.amount_minor,
              tx.currency,
              tx.to_amount_minor,
              tx.fx_rate,
              tx.category_id,
              tx.refund_of_id,
              tx.recurring_id,
              tx.occurred_on,
              tx.note,
              tx.category_source,
              tx.pending_categorisation,
              tx.is_demo,
              tx.rev,
              tx.created_at,
              tx.updated_at,
              tx.deleted_at,
              tx.id,
            ],
            ['transactions']
          );
          const action =
            existing.deleted_at === null && tx.deleted_at !== null
              ? 'delete'
              : existing.deleted_at !== null && tx.deleted_at === null
              ? 'restore'
              : 'update';
          ctx.recordTransactionChange({
            action,
            row: tx,
            baseRev: existing.rev,
          });
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 5. Splits
      for (const split of payload.transaction_splits) {
        const existing = ctx.db.getFirstSync<TransactionSplitRow>(
          'SELECT * FROM transaction_splits WHERE id = ?',
          [split.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO transaction_splits (id, transaction_id, category_id, amount_minor, note, rev, updated_at, deleted_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              split.id,
              split.transaction_id,
              split.category_id,
              split.amount_minor,
              split.note,
              split.rev,
              split.updated_at,
              split.deleted_at,
            ],
            ['transaction_splits']
          );
          inserted += 1;
        } else if (split.rev > existing.rev) {
          ctx.runSql(
            `UPDATE transaction_splits SET transaction_id=?, category_id=?, amount_minor=?, note=?, rev=?, updated_at=?, deleted_at=? WHERE id=?`,
            [
              split.transaction_id,
              split.category_id,
              split.amount_minor,
              split.note,
              split.rev,
              split.updated_at,
              split.deleted_at,
              split.id,
            ],
            ['transaction_splits']
          );
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 6. Instruments
      for (const inst of payload.instruments) {
        const existing = ctx.db.getFirstSync<InstrumentRow>(
          'SELECT * FROM instruments WHERE id = ?',
          [inst.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO instruments (id, asset_class, symbol, name, currency, qty_decimals, rev, created_at, updated_at, deleted_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              inst.id,
              inst.asset_class,
              inst.symbol,
              inst.name,
              inst.currency,
              inst.qty_decimals,
              inst.rev,
              inst.created_at,
              inst.updated_at,
              inst.deleted_at,
            ],
            ['instruments']
          );
          inserted += 1;
        } else if (inst.rev > existing.rev) {
          ctx.runSql(
            `UPDATE instruments SET asset_class=?, symbol=?, name=?, currency=?, qty_decimals=?, rev=?, created_at=?, updated_at=?, deleted_at=? WHERE id=?`,
            [
              inst.asset_class,
              inst.symbol,
              inst.name,
              inst.currency,
              inst.qty_decimals,
              inst.rev,
              inst.created_at,
              inst.updated_at,
              inst.deleted_at,
              inst.id,
            ],
            ['instruments']
          );
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 7. Portfolio events
      for (const ev of payload.portfolio_events) {
        const existing = ctx.db.getFirstSync<PortfolioEventRow>(
          'SELECT * FROM portfolio_events WHERE id = ?',
          [ev.id]
        );
        if (!existing) {
          ctx.runSql(
            `INSERT INTO portfolio_events (id, instrument_id, kind, occurred_on, qty, unit_price, fee_minor, split_num, split_den, cash_account_id, cost_basis_known, note, rev, created_at, updated_at, deleted_at)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
            [
              ev.id,
              ev.instrument_id,
              ev.kind,
              ev.occurred_on,
              ev.qty,
              ev.unit_price,
              ev.fee_minor,
              ev.split_num,
              ev.split_den,
              ev.cash_account_id,
              ev.cost_basis_known,
              ev.note,
              ev.rev,
              ev.created_at,
              ev.updated_at,
              ev.deleted_at,
            ],
            ['portfolio_events']
          );
          inserted += 1;
        } else if (ev.rev > existing.rev) {
          ctx.runSql(
            `UPDATE portfolio_events SET instrument_id=?, kind=?, occurred_on=?, qty=?, unit_price=?, fee_minor=?, split_num=?, split_den=?, cash_account_id=?, cost_basis_known=?, note=?, rev=?, created_at=?, updated_at=?, deleted_at=? WHERE id=?`,
            [
              ev.instrument_id,
              ev.kind,
              ev.occurred_on,
              ev.qty,
              ev.unit_price,
              ev.fee_minor,
              ev.split_num,
              ev.split_den,
              ev.cash_account_id,
              ev.cost_basis_known,
              ev.note,
              ev.rev,
              ev.created_at,
              ev.updated_at,
              ev.deleted_at,
              ev.id,
            ],
            ['portfolio_events']
          );
          updated += 1;
        } else {
          skippedLowerOrEqualRev += 1;
        }
      }

      // 8. Settings
      for (const s of payload.settings) {
        const existing = ctx.db.getFirstSync<SettingRow>(
          'SELECT * FROM settings WHERE key = ?',
          [s.key]
        );
        if (!existing || s.updated_at > existing.updated_at) {
          ctx.runSql(
            `INSERT INTO settings (key, value, updated_at) VALUES (?, ?, ?)
             ON CONFLICT(key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at`,
            [s.key, s.value, s.updated_at],
            ['settings']
          );
        }
      }
    },
    notifier
  );

  return {
    inserted,
    updated,
    skippedLowerOrEqualRev,
  };
}
