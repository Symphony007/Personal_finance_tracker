/**
 * Schema v2 baseline migration (0001).
 * Copied verbatim from docs/koshya_sqlite_v2.sql (all tables, STRICT,
 * CHECK constraints, indexes, triggers, and initial schema_version=2).
 */

export const APP_SCHEMA_VERSION = 2;

export const MIGRATION_0001_V2_SQL = `-- Koshya local schema v2 (SQLite). One DB file per install; owner bound in meta.
-- Money: INTEGER minor units (paise/cents). Quantities/prices: TEXT decimal strings (exact), validated in app.
-- Dates: occurred_on 'YYYY-MM-DD' (user's local calendar day); timestamps: INTEGER unix ms UTC.
-- Run with: PRAGMA foreign_keys=ON; PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL;

CREATE TABLE meta (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL
) STRICT;
-- keys: schema_version, device_id, owner_user_id (null until sign-in), base_currency, last_pull_seq, install_id

CREATE TABLE accounts (
  id            TEXT PRIMARY KEY,                       -- uuid v7
  name          TEXT NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 60),
  kind          TEXT NOT NULL CHECK (kind IN ('cash','bank','wallet','credit_card','loan','brokerage')),
  currency      TEXT NOT NULL CHECK (length(currency)=3),
  opening_minor INTEGER NOT NULL DEFAULT 0,             -- signed; liabilities negative
  archived      INTEGER NOT NULL DEFAULT 0 CHECK (archived IN (0,1)),
  sort_order    INTEGER NOT NULL DEFAULT 0,
  rev           INTEGER NOT NULL DEFAULT 1,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL,
  deleted_at    INTEGER
) STRICT;

CREATE TABLE categories (
  id          TEXT PRIMARY KEY,
  name        TEXT NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 40),
  kind        TEXT NOT NULL CHECK (kind IN ('expense','income')),
  parent_id   TEXT REFERENCES categories(id) ON DELETE RESTRICT,
  is_system   INTEGER NOT NULL DEFAULT 0 CHECK (is_system IN (0,1)),
  sort_order  INTEGER NOT NULL DEFAULT 0,
  rev         INTEGER NOT NULL DEFAULT 1,
  created_at  INTEGER NOT NULL,
  updated_at  INTEGER NOT NULL,
  deleted_at  INTEGER
) STRICT;

-- One row per money movement. Transfers are ONE row with both accounts (never counted as spend/income).
CREATE TABLE transactions (
  id               TEXT PRIMARY KEY,
  kind             TEXT NOT NULL CHECK (kind IN ('expense','income','transfer','refund')),
  status           TEXT NOT NULL DEFAULT 'posted' CHECK (status IN ('pending','posted')),
  account_id       TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,   -- source (or the only account)
  to_account_id    TEXT REFERENCES accounts(id) ON DELETE RESTRICT,            -- transfers only
  amount_minor     INTEGER NOT NULL CHECK (amount_minor > 0),                  -- always positive; sign derives from kind
  currency         TEXT NOT NULL CHECK (length(currency)=3),
  to_amount_minor  INTEGER CHECK (to_amount_minor IS NULL OR to_amount_minor > 0), -- cross-currency transfer
  fx_rate          TEXT,                                                        -- decimal string, informational
  category_id      TEXT REFERENCES categories(id) ON DELETE RESTRICT,
  refund_of_id     TEXT REFERENCES transactions(id) ON DELETE RESTRICT,
  recurring_id     TEXT REFERENCES recurring_rules(id) ON DELETE SET NULL,
  occurred_on      TEXT NOT NULL CHECK (occurred_on GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]'),
  note             TEXT CHECK (note IS NULL OR length(note) <= 500),
  category_source  TEXT NOT NULL DEFAULT 'user' CHECK (category_source IN ('user','rule','ai','default')),
  pending_categorisation INTEGER NOT NULL DEFAULT 0 CHECK (pending_categorisation IN (0,1)),
  is_demo          INTEGER NOT NULL DEFAULT 0 CHECK (is_demo IN (0,1)),
  rev              INTEGER NOT NULL DEFAULT 1,
  created_at       INTEGER NOT NULL,
  updated_at       INTEGER NOT NULL,
  deleted_at       INTEGER,
  CHECK ((kind='transfer') = (to_account_id IS NOT NULL)),
  CHECK (kind <> 'transfer' OR to_account_id <> account_id),
  CHECK (kind <> 'transfer' OR category_id IS NULL),
  CHECK (kind = 'refund' OR refund_of_id IS NULL),
  CHECK (to_amount_minor IS NULL OR kind = 'transfer')
) STRICT;
CREATE INDEX idx_tx_day      ON transactions(occurred_on DESC, id) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_account  ON transactions(account_id, occurred_on DESC) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_category ON transactions(category_id, occurred_on) WHERE deleted_at IS NULL;
CREATE INDEX idx_tx_pending  ON transactions(id) WHERE pending_categorisation = 1 AND deleted_at IS NULL;

-- Optional splits: sum(amount_minor) must equal parent amount (enforced by trigger below + app tests).
CREATE TABLE transaction_splits (
  id             TEXT PRIMARY KEY,
  transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
  category_id    TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
  amount_minor   INTEGER NOT NULL CHECK (amount_minor > 0),
  note           TEXT,
  rev INTEGER NOT NULL DEFAULT 1, updated_at INTEGER NOT NULL, deleted_at INTEGER
) STRICT;
CREATE INDEX idx_split_tx ON transaction_splits(transaction_id) WHERE deleted_at IS NULL;

CREATE TABLE recurring_rules (
  id            TEXT PRIMARY KEY,
  template_json TEXT NOT NULL,                  -- kind/account/amount/category/note
  cadence       TEXT NOT NULL CHECK (cadence IN ('weekly','monthly','yearly')),
  day_anchor    INTEGER NOT NULL CHECK (day_anchor BETWEEN 1 AND 31),
  next_due_on   TEXT NOT NULL,
  ends_on       TEXT,
  active        INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0,1)),
  rev INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER
) STRICT;

-- Immutable audit trail of edits/deletes (local only in v1; synced as append-only in v1.5).
CREATE TABLE transaction_revisions (
  id             INTEGER PRIMARY KEY AUTOINCREMENT,
  transaction_id TEXT NOT NULL,
  rev            INTEGER NOT NULL,
  action         TEXT NOT NULL CHECK (action IN ('create','update','delete','restore')),
  snapshot_json  TEXT NOT NULL,
  at             INTEGER NOT NULL
) STRICT;
CREATE INDEX idx_rev_tx ON transaction_revisions(transaction_id, rev);

-- ---------- Portfolio ----------
CREATE TABLE instruments (
  id           TEXT PRIMARY KEY,
  asset_class  TEXT NOT NULL CHECK (asset_class IN ('equity','etf','mutual_fund','crypto','gold','other')),
  symbol       TEXT NOT NULL,                   -- provider-neutral canonical, e.g. NSE:RELIANCE, AMFI:120503, CG:bitcoin
  name         TEXT NOT NULL,
  currency     TEXT NOT NULL CHECK (length(currency)=3),
  qty_decimals INTEGER NOT NULL DEFAULT 4 CHECK (qty_decimals BETWEEN 0 AND 18),
  rev INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER,
  UNIQUE (symbol)
) STRICT;

-- Every holding change is an event. Positions and lots are DERIVED (can be rebuilt); events are the truth.
CREATE TABLE portfolio_events (
  id              TEXT PRIMARY KEY,
  instrument_id   TEXT NOT NULL REFERENCES instruments(id) ON DELETE RESTRICT,
  kind            TEXT NOT NULL CHECK (kind IN ('opening','buy','sell','split','dividend','fee')),
  occurred_on     TEXT NOT NULL CHECK (occurred_on GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]'),
  qty             TEXT,                          -- decimal string; buy/sell/opening
  unit_price      TEXT,                          -- decimal string in instrument currency
  fee_minor       INTEGER NOT NULL DEFAULT 0 CHECK (fee_minor >= 0),
  split_num       INTEGER CHECK (split_num IS NULL OR split_num > 0),
  split_den       INTEGER CHECK (split_den IS NULL OR split_den > 0),
  cash_account_id TEXT REFERENCES accounts(id) ON DELETE RESTRICT,   -- optional link to cash movement
  cost_basis_known INTEGER NOT NULL DEFAULT 1 CHECK (cost_basis_known IN (0,1)),
  note TEXT,
  rev INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER,
  CHECK (kind NOT IN ('buy','sell','opening') OR (qty IS NOT NULL AND unit_price IS NOT NULL)),
  CHECK (kind <> 'split' OR (split_num IS NOT NULL AND split_den IS NOT NULL))
) STRICT;
CREATE INDEX idx_pe_inst ON portfolio_events(instrument_id, occurred_on, id) WHERE deleted_at IS NULL;

-- Derived cache (rebuildable): FIFO lots after replaying events.
CREATE TABLE lots_cache (
  lot_event_id  TEXT NOT NULL REFERENCES portfolio_events(id) ON DELETE CASCADE,
  instrument_id TEXT NOT NULL REFERENCES instruments(id) ON DELETE CASCADE,
  remaining_qty TEXT NOT NULL,
  unit_cost     TEXT NOT NULL,
  opened_on     TEXT NOT NULL,
  PRIMARY KEY (lot_event_id)
) STRICT;

-- Prices cached on device for HELD instruments only; EOD close per day.
CREATE TABLE price_history (
  instrument_id TEXT NOT NULL REFERENCES instruments(id) ON DELETE CASCADE,
  on_date       TEXT NOT NULL,
  close         TEXT NOT NULL,
  source        TEXT NOT NULL,
  fetched_at    INTEGER NOT NULL,
  PRIMARY KEY (instrument_id, on_date)
) STRICT, WITHOUT ROWID;

CREATE TABLE fx_rates (
  base TEXT NOT NULL, quote TEXT NOT NULL, on_date TEXT NOT NULL, rate TEXT NOT NULL, source TEXT NOT NULL,
  PRIMARY KEY (base, quote, on_date)
) STRICT, WITHOUT ROWID;

CREATE TABLE settings (
  key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at INTEGER NOT NULL
) STRICT;

-- ---------- Sync ----------
-- Outbox: one row per pending change; written in the SAME transaction as the data change.
CREATE TABLE outbox (
  seq         INTEGER PRIMARY KEY AUTOINCREMENT,
  op_id       TEXT NOT NULL UNIQUE,             -- uuid; server idempotency key
  entity      TEXT NOT NULL,
  entity_id   TEXT NOT NULL,
  op          TEXT NOT NULL CHECK (op IN ('upsert','delete')),
  base_rev    INTEGER NOT NULL,                 -- rev the client edited from
  payload_json TEXT,
  created_at  INTEGER NOT NULL,
  attempts    INTEGER NOT NULL DEFAULT 0,
  last_error  TEXT,
  state       TEXT NOT NULL DEFAULT 'pending' CHECK (state IN ('pending','inflight','failed'))
) STRICT;
CREATE INDEX idx_outbox_state ON outbox(state, seq);

CREATE TABLE sync_conflicts (
  id INTEGER PRIMARY KEY AUTOINCREMENT, entity TEXT NOT NULL, entity_id TEXT NOT NULL,
  local_json TEXT NOT NULL, remote_json TEXT NOT NULL, at INTEGER NOT NULL, resolved INTEGER NOT NULL DEFAULT 0
) STRICT;

-- ---------- Integrity triggers ----------
CREATE TRIGGER trg_tx_refund_same_account_check
BEFORE INSERT ON transactions
WHEN NEW.kind='refund' AND NEW.refund_of_id IS NOT NULL
 AND (SELECT kind FROM transactions WHERE id=NEW.refund_of_id) <> 'expense'
BEGIN SELECT RAISE(ABORT,'refund must reference an expense'); END;

CREATE TRIGGER trg_tx_no_hard_delete
BEFORE DELETE ON transactions
BEGIN SELECT RAISE(ABORT,'transactions are soft-deleted only'); END;

CREATE TRIGGER trg_split_sum_ins
AFTER INSERT ON transaction_splits
WHEN (SELECT COALESCE(SUM(amount_minor),0) FROM transaction_splits WHERE transaction_id=NEW.transaction_id AND deleted_at IS NULL)
   > (SELECT amount_minor FROM transactions WHERE id=NEW.transaction_id)
BEGIN SELECT RAISE(ABORT,'splits exceed transaction amount'); END;

INSERT INTO meta(key,value) VALUES ('schema_version','2');`;

export interface Migration {
  version: number;
  name: string;
  sql: string;
}

export const MIGRATIONS: readonly Migration[] = [
  {
    version: 2,
    name: '0001_v2',
    sql: MIGRATION_0001_V2_SQL,
  },
];
