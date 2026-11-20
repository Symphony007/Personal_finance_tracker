"""Database access module using plain sqlite3 without an ORM."""
from __future__ import annotations

import sqlite3
from contextlib import contextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Generator, Optional
import uuid

from app import config

SCHEMA_SQL = """
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS accounts (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('bank', 'cash', 'card', 'wallet', 'broker', 'crypto')),
    currency TEXT NOT NULL DEFAULT 'INR',
    created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS categories (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    parent_id TEXT REFERENCES categories(id) ON DELETE SET NULL,
    is_income INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS merchant_rules (
    id TEXT PRIMARY KEY,
    pattern TEXT NOT NULL,
    match_type TEXT NOT NULL CHECK (match_type IN ('exact', 'contains', 'regex')),
    category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
    priority INTEGER NOT NULL DEFAULT 100
);

CREATE TABLE IF NOT EXISTS transactions (
    id TEXT PRIMARY KEY,
    account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    ts TEXT NOT NULL,
    amount_minor INTEGER NOT NULL CHECK (amount_minor >= 0),
    currency TEXT NOT NULL DEFAULT 'INR',
    direction TEXT NOT NULL CHECK (direction IN ('debit', 'credit')),
    merchant_raw TEXT NOT NULL,
    merchant_norm TEXT NOT NULL,
    category_id TEXT REFERENCES categories(id) ON DELETE SET NULL,
    source TEXT NOT NULL,
    external_ref TEXT,
    is_transfer INTEGER NOT NULL DEFAULT 0,
    notes TEXT,
    created_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_transactions_ts ON transactions(ts);
CREATE INDEX IF NOT EXISTS idx_transactions_account ON transactions(account_id);
CREATE INDEX IF NOT EXISTS idx_transactions_category ON transactions(category_id);
CREATE INDEX IF NOT EXISTS idx_transactions_external_ref ON transactions(external_ref);
CREATE INDEX IF NOT EXISTS idx_transactions_amount ON transactions(amount_minor);

CREATE TABLE IF NOT EXISTS instruments (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL CHECK (type IN ('stock', 'mf', 'crypto')),
    symbol TEXT NOT NULL,
    exchange TEXT,
    currency TEXT NOT NULL DEFAULT 'INR',
    isin_or_scheme_code TEXT,
    name TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS trades (
    id TEXT PRIMARY KEY,
    instrument_id TEXT NOT NULL REFERENCES instruments(id),
    account_id TEXT NOT NULL REFERENCES accounts(id),
    ts TEXT NOT NULL,
    side TEXT NOT NULL CHECK (side IN ('buy', 'sell')),
    qty TEXT NOT NULL,
    price TEXT NOT NULL,
    fees_minor INTEGER NOT NULL DEFAULT 0,
    currency TEXT NOT NULL DEFAULT 'INR'
);

CREATE TABLE IF NOT EXISTS prices (
    instrument_id TEXT NOT NULL REFERENCES instruments(id),
    ts TEXT NOT NULL,
    price TEXT NOT NULL,
    source TEXT NOT NULL,
    PRIMARY KEY (instrument_id, ts)
);

CREATE TABLE IF NOT EXISTS fx_rates (
    pair TEXT NOT NULL,
    ts TEXT NOT NULL,
    rate TEXT NOT NULL,
    PRIMARY KEY (pair, ts)
);

CREATE TABLE IF NOT EXISTS budgets (
    category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
    month TEXT NOT NULL,
    limit_minor INTEGER NOT NULL,
    PRIMARY KEY (category_id, month)
);
"""


def get_connection(db_path: Optional[Path | str] = None) -> sqlite3.Connection:
    """Create and return a raw SQLite connection with proper PRAGMAs."""
    path = str(db_path or config.DB_PATH)
    conn = sqlite3.connect(path, timeout=10.0)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")
    conn.execute("PRAGMA journal_mode = WAL;")
    return conn


@contextmanager
def get_db(db_path: Optional[Path | str] = None) -> Generator[sqlite3.Connection, None, None]:
    """Context manager for SQLite connections handling commit and rollback."""
    conn = get_connection(db_path)
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def init_db(db_path: Optional[Path | str] = None) -> None:
    """Initialize SQLite database with schema and default seed data."""
    with get_db(db_path) as conn:
        conn.executescript(SCHEMA_SQL)
        seed_defaults(conn)


def seed_defaults(conn: sqlite3.Connection) -> None:
    """Seed initial cash account, categories, and standard merchant rules."""
    now_iso = datetime.now(timezone.utc).isoformat()

    # 1. Default Cash Account
    conn.execute(
        """
        INSERT OR IGNORE INTO accounts (id, name, type, currency, created_at)
        VALUES (?, ?, ?, ?, ?)
        """,
        ("acc_cash_default", "Cash Wallet", "cash", "INR", now_iso),
    )

    # 2. Categories hierarchy
    default_categories = [
        # (id, name, parent_id, is_income)
        # Income categories
        ("cat_income", "Income", None, 1),
        ("cat_salary", "Salary", "cat_income", 1),
        ("cat_freelance", "Freelance & Side Gigs", "cat_income", 1),
        ("cat_investment_returns", "Dividends & Returns", "cat_income", 1),
        ("cat_other_income", "Other Income", "cat_income", 1),

        # Expense categories
        ("cat_food", "Food & Dining", None, 0),
        ("cat_groceries", "Groceries", "cat_food", 0),
        ("cat_restaurants", "Restaurants & Cafes", "cat_food", 0),
        ("cat_food_delivery", "Food Delivery", "cat_food", 0),
        ("cat_snacks_coffee", "Snacks & Coffee", "cat_food", 0),

        ("cat_utilities", "Housing & Utilities", None, 0),
        ("cat_rent", "Rent", "cat_utilities", 0),
        ("cat_electricity", "Electricity", "cat_utilities", 0),
        ("cat_mobile_internet", "Mobile & Internet", "cat_utilities", 0),

        ("cat_transport", "Transportation", None, 0),
        ("cat_fuel", "Fuel", "cat_transport", 0),
        ("cat_public_transit", "Public Transit (Metro/Bus)", "cat_transport", 0),
        ("cat_cabs", "Cabs & Auto (Ola/Uber)", "cat_transport", 0),

        ("cat_shopping", "Shopping", None, 0),
        ("cat_clothing", "Clothing & Fashion", "cat_shopping", 0),
        ("cat_electronics", "Electronics & Gadgets", "cat_shopping", 0),
        ("cat_household", "Household & Daily Items", "cat_shopping", 0),

        ("cat_entertainment", "Entertainment & Leisure", None, 0),
        ("cat_movies", "Movies & Events", "cat_entertainment", 0),
        ("cat_subscriptions", "Streaming Subscriptions", "cat_entertainment", 0),

        ("cat_health", "Health & Fitness", None, 0),
        ("cat_medical", "Pharmacy & Medicine", "cat_health", 0),
        ("cat_doctor", "Doctor & Medical Visits", "cat_health", 0),
        ("cat_fitness", "Gym & Fitness", "cat_health", 0),

        ("cat_education", "Education & Books", None, 0),
        ("cat_courses_books", "Courses & Study Material", "cat_education", 0),

        ("cat_transfers", "Transfers & Financial", None, 0),
        ("cat_cc_bill", "Credit Card Payment", "cat_transfers", 0),
        ("cat_self_transfer", "Self Transfer", "cat_transfers", 0),
        ("cat_investment_funding", "Investment Funding", "cat_transfers", 0),
        ("cat_bank_charges", "Bank Fees & Charges", "cat_transfers", 0),

        ("cat_misc", "Miscellaneous", None, 0),
    ]

    for cat_id, name, parent_id, is_income in default_categories:
        conn.execute(
            """
            INSERT OR IGNORE INTO categories (id, name, parent_id, is_income)
            VALUES (?, ?, ?, ?)
            """,
            (cat_id, name, parent_id, is_income),
        )

    # 3. Seed common merchant rules (India UPI / Cards)
    default_rules = [
        # (id, pattern, match_type, category_id, priority)
        ("rule_swiggy", "SWIGGY", "contains", "cat_food_delivery", 10),
        ("rule_zomato", "ZOMATO", "contains", "cat_food_delivery", 10),
        ("rule_zepto", "ZEPTO", "contains", "cat_groceries", 10),
        ("rule_blinkit", "BLINKIT", "contains", "cat_groceries", 10),
        ("rule_instamart", "INSTAMART", "contains", "cat_groceries", 10),
        ("rule_dmart", "DMART", "contains", "cat_groceries", 10),
        ("rule_uber", "UBER", "contains", "cat_cabs", 10),
        ("rule_ola", "OLA", "contains", "cat_cabs", 10),
        ("rule_rapido", "RAPIDO", "contains", "cat_cabs", 10),
        ("rule_metro", "METRO", "contains", "cat_public_transit", 20),
        ("rule_netflix", "NETFLIX", "contains", "cat_subscriptions", 10),
        ("rule_spotify", "SPOTIFY", "contains", "cat_subscriptions", 10),
        ("rule_prime", "PRIME VIDEO", "contains", "cat_subscriptions", 10),
        ("rule_hotstar", "HOTSTAR", "contains", "cat_subscriptions", 10),
        ("rule_amazon", "AMAZON", "contains", "cat_shopping", 20),
        ("rule_flipkart", "FLIPKART", "contains", "cat_shopping", 20),
        ("rule_myntra", "MYNTRA", "contains", "cat_clothing", 10),
        ("rule_apollo", "APOLLO PHARMACY", "contains", "cat_medical", 10),
        ("rule_medplus", "MEDPLUS", "contains", "cat_medical", 10),
        ("rule_1mg", "1MG", "contains", "cat_medical", 10),
        ("rule_zerodha", "ZERODHA", "contains", "cat_investment_funding", 10),
        ("rule_groww", "GROWW", "contains", "cat_investment_funding", 10),
        ("rule_cred", "CRED", "contains", "cat_cc_bill", 10),
    ]

    for rule_id, pattern, match_type, cat_id, priority in default_rules:
        conn.execute(
            """
            INSERT OR IGNORE INTO merchant_rules (id, pattern, match_type, category_id, priority)
            VALUES (?, ?, ?, ?, ?)
            """,
            (rule_id, pattern, match_type, cat_id, priority),
        )
