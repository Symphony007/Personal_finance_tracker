import { sqliteTable, text, integer, primaryKey } from 'drizzle-orm/sqlite-core';

/**
 * Drizzle ORM schema definition matching koshya_sqlite_v2.sql.
 * Note: Table creation, STRICT, WITHOUT ROWID, CHECKs, partial indexes,
 * and triggers are executed verbatim via migration 0001_v2.
 */

export const meta = sqliteTable('meta', {
  key: text('key').primaryKey(),
  value: text('value').notNull(),
});

export const accounts = sqliteTable('accounts', {
  id: text('id').primaryKey(),
  name: text('name').notNull(),
  kind: text('kind').notNull(),
  currency: text('currency').notNull(),
  opening_minor: integer('opening_minor').notNull().default(0),
  archived: integer('archived').notNull().default(0),
  sort_order: integer('sort_order').notNull().default(0),
  rev: integer('rev').notNull().default(1),
  created_at: integer('created_at').notNull(),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const categories = sqliteTable('categories', {
  id: text('id').primaryKey(),
  name: text('name').notNull(),
  kind: text('kind').notNull(),
  parent_id: text('parent_id'),
  is_system: integer('is_system').notNull().default(0),
  sort_order: integer('sort_order').notNull().default(0),
  rev: integer('rev').notNull().default(1),
  created_at: integer('created_at').notNull(),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const recurringRules = sqliteTable('recurring_rules', {
  id: text('id').primaryKey(),
  template_json: text('template_json').notNull(),
  cadence: text('cadence').notNull(),
  day_anchor: integer('day_anchor').notNull(),
  next_due_on: text('next_due_on').notNull(),
  ends_on: text('ends_on'),
  active: integer('active').notNull().default(1),
  rev: integer('rev').notNull().default(1),
  created_at: integer('created_at').notNull(),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const transactions = sqliteTable('transactions', {
  id: text('id').primaryKey(),
  kind: text('kind').notNull(),
  status: text('status').notNull().default('posted'),
  account_id: text('account_id').notNull(),
  to_account_id: text('to_account_id'),
  amount_minor: integer('amount_minor').notNull(),
  currency: text('currency').notNull(),
  to_amount_minor: integer('to_amount_minor'),
  fx_rate: text('fx_rate'),
  category_id: text('category_id'),
  refund_of_id: text('refund_of_id'),
  recurring_id: text('recurring_id'),
  occurred_on: text('occurred_on').notNull(),
  note: text('note'),
  category_source: text('category_source').notNull().default('user'),
  pending_categorisation: integer('pending_categorisation').notNull().default(0),
  is_demo: integer('is_demo').notNull().default(0),
  rev: integer('rev').notNull().default(1),
  created_at: integer('created_at').notNull(),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const transactionSplits = sqliteTable('transaction_splits', {
  id: text('id').primaryKey(),
  transaction_id: text('transaction_id').notNull(),
  category_id: text('category_id').notNull(),
  amount_minor: integer('amount_minor').notNull(),
  note: text('note'),
  rev: integer('rev').notNull().default(1),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const transactionRevisions = sqliteTable('transaction_revisions', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  transaction_id: text('transaction_id').notNull(),
  rev: integer('rev').notNull(),
  action: text('action').notNull(),
  snapshot_json: text('snapshot_json').notNull(),
  at: integer('at').notNull(),
});

export const instruments = sqliteTable('instruments', {
  id: text('id').primaryKey(),
  asset_class: text('asset_class').notNull(),
  symbol: text('symbol').notNull().unique(),
  name: text('name').notNull(),
  currency: text('currency').notNull(),
  qty_decimals: integer('qty_decimals').notNull().default(4),
  rev: integer('rev').notNull().default(1),
  created_at: integer('created_at').notNull(),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const portfolioEvents = sqliteTable('portfolio_events', {
  id: text('id').primaryKey(),
  instrument_id: text('instrument_id').notNull(),
  kind: text('kind').notNull(),
  occurred_on: text('occurred_on').notNull(),
  qty: text('qty'),
  unit_price: text('unit_price'),
  fee_minor: integer('fee_minor').notNull().default(0),
  split_num: integer('split_num'),
  split_den: integer('split_den'),
  cash_account_id: text('cash_account_id'),
  cost_basis_known: integer('cost_basis_known').notNull().default(1),
  note: text('note'),
  rev: integer('rev').notNull().default(1),
  created_at: integer('created_at').notNull(),
  updated_at: integer('updated_at').notNull(),
  deleted_at: integer('deleted_at'),
});

export const lotsCache = sqliteTable('lots_cache', {
  lot_event_id: text('lot_event_id').primaryKey(),
  instrument_id: text('instrument_id').notNull(),
  remaining_qty: text('remaining_qty').notNull(),
  unit_cost: text('unit_cost').notNull(),
  opened_on: text('opened_on').notNull(),
});

export const priceHistory = sqliteTable(
  'price_history',
  {
    instrument_id: text('instrument_id').notNull(),
    on_date: text('on_date').notNull(),
    close: text('close').notNull(),
    source: text('source').notNull(),
    fetched_at: integer('fetched_at').notNull(),
  },
  (table) => [primaryKey({ columns: [table.instrument_id, table.on_date] })]
);

export const fxRates = sqliteTable(
  'fx_rates',
  {
    base: text('base').notNull(),
    quote: text('quote').notNull(),
    on_date: text('on_date').notNull(),
    rate: text('rate').notNull(),
    source: text('source').notNull(),
  },
  (table) => [primaryKey({ columns: [table.base, table.quote, table.on_date] })]
);

export const settings = sqliteTable('settings', {
  key: text('key').primaryKey(),
  value: text('value').notNull(),
  updated_at: integer('updated_at').notNull(),
});

export const outbox = sqliteTable('outbox', {
  seq: integer('seq').primaryKey({ autoIncrement: true }),
  op_id: text('op_id').notNull().unique(),
  entity: text('entity').notNull(),
  entity_id: text('entity_id').notNull(),
  op: text('op').notNull(),
  base_rev: integer('base_rev').notNull(),
  payload_json: text('payload_json'),
  created_at: integer('created_at').notNull(),
  attempts: integer('attempts').notNull().default(0),
  last_error: text('last_error'),
  state: text('state').notNull().default('pending'),
});

export const syncConflicts = sqliteTable('sync_conflicts', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  entity: text('entity').notNull(),
  entity_id: text('entity_id').notNull(),
  local_json: text('local_json').notNull(),
  remote_json: text('remote_json').notNull(),
  at: integer('at').notNull(),
  resolved: integer('resolved').notNull().default(0),
});
