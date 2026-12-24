-- Koshya schema v1 fixture (mirrors lib/data/drift/tables.dart).
-- Used by the migration harness to verify pre-migration safety copies and
-- v1 -> v2 upgrade integrity on real encrypted SQLite3 Multiple Ciphers files.

CREATE TABLE account (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL,
  opening_paise INTEGER NOT NULL,
  archived_at TEXT NULL,
  CHECK (kind IN ('cash', 'upi'))
);

CREATE TABLE category (
  id TEXT NOT NULL PRIMARY KEY,
  kind TEXT NOT NULL,
  name TEXT NOT NULL,
  name_key TEXT NOT NULL,
  icon_key TEXT NULL,
  created_at TEXT NOT NULL,
  archived_at TEXT NULL,
  UNIQUE (kind, name_key),
  CHECK (kind IN ('expense', 'income'))
);

CREATE TABLE transactions (
  id TEXT NOT NULL PRIMARY KEY,
  type TEXT NOT NULL,
  status TEXT NOT NULL,
  amount_paise INTEGER NOT NULL,
  occurred_on TEXT NOT NULL,
  occurred_time TEXT NULL,
  account_id TEXT NOT NULL REFERENCES account(id),
  to_account_id TEXT NULL REFERENCES account(id),
  category_id TEXT NULL REFERENCES category(id),
  refund_of_id TEXT NULL REFERENCES transactions(id),
  note TEXT NOT NULL DEFAULT '',
  source TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  deleted_at TEXT NULL,
  CHECK (amount_paise > 0),
  CHECK (type IN ('expense', 'income', 'transfer', 'refund')),
  CHECK (status IN ('confirmed', 'voided')),
  CHECK (source IN ('manual', 'detected')),
  CHECK ((type = 'transfer' AND to_account_id IS NOT NULL AND to_account_id != account_id AND category_id IS NULL) OR (type != 'transfer' AND to_account_id IS NULL)),
  CHECK ((type = 'refund' AND refund_of_id IS NOT NULL) OR (type != 'refund' AND refund_of_id IS NULL))
);

CREATE TABLE keyword_hint (
  token TEXT NOT NULL,
  category_id TEXT NOT NULL REFERENCES category(id) ON DELETE CASCADE,
  hits INTEGER NOT NULL,
  PRIMARY KEY (token, category_id),
  CHECK (hits >= 0)
);

CREATE TABLE pending_detection (
  id TEXT NOT NULL PRIMARY KEY,
  amount_paise INTEGER NOT NULL,
  direction TEXT NOT NULL,
  occurred_on TEXT NOT NULL,
  counterparty TEXT NOT NULL,
  reference TEXT NOT NULL,
  state TEXT NOT NULL,
  CHECK (amount_paise > 0),
  CHECK (direction IN ('debit', 'credit')),
  CHECK (state IN ('pending', 'postponed', 'dismissed'))
);

CREATE INDEX idx_transactions_occurred_on ON transactions (occurred_on);
CREATE INDEX idx_transactions_active_occurred_on ON transactions (deleted_at, occurred_on);
CREATE INDEX idx_transactions_category_id ON transactions (category_id);
CREATE INDEX idx_transactions_active_category_id ON transactions (deleted_at, category_id);
CREATE INDEX idx_transactions_account_id ON transactions (account_id);
CREATE INDEX idx_transactions_deleted_at ON transactions (deleted_at);
CREATE INDEX idx_transactions_refund_of_id ON transactions (refund_of_id);
CREATE INDEX idx_transactions_type_status_occurred ON transactions (type, status, occurred_on);

PRAGMA user_version = 1;

INSERT INTO account (id, name, kind, opening_paise, archived_at) VALUES
  ('acc-cash', 'Cash', 'cash', 100000, NULL),
  ('acc-upi', 'UPI', 'upi', 500000, NULL);

INSERT INTO category (id, kind, name, name_key, icon_key, created_at, archived_at) VALUES
  ('cat-food', 'expense', 'Food & Dining', 'food and dining', 'food_dining', '2026-12-01T10:00:00.000Z', NULL);

INSERT INTO transactions (
  id, type, status, amount_paise, occurred_on, occurred_time,
  account_id, to_account_id, category_id, refund_of_id,
  note, source, created_at, updated_at, deleted_at
) VALUES
  ('tx-1', 'expense', 'confirmed', 45000, '2026-12-05', '12:30',
   'acc-upi', NULL, 'cat-food', NULL, 'Lunch', 'manual',
   '2026-12-05T07:00:00.000Z', '2026-12-05T07:00:00.000Z', NULL),
  ('tx-2', 'income', 'confirmed', 250000, '2026-12-01', '09:00',
   'acc-upi', NULL, NULL, NULL, 'Stipend', 'manual',
   '2026-12-01T03:30:00.000Z', '2026-12-01T03:30:00.000Z', NULL);
