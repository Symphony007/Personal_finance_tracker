"""Database connection and initialization module using plain sqlite3."""

import os
import sqlite3
import uuid
from contextlib import contextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Generator

# Default DB path is data/fintrack.db relative to repository root
DEFAULT_DB_PATH = Path(__file__).resolve().parent.parent.parent / "data" / "fintrack.db"

DEFAULT_CATEGORIES = [
    # Expense categories
    {"name": "Food", "type": "expense", "color_key": "cat-1"},
    {"name": "Groceries", "type": "expense", "color_key": "cat-2"},
    {"name": "Transport", "type": "expense", "color_key": "cat-3"},
    {"name": "Bills", "type": "expense", "color_key": "cat-4"},
    {"name": "Rent", "type": "expense", "color_key": "cat-5"},
    {"name": "Shopping", "type": "expense", "color_key": "cat-6"},
    {"name": "Health", "type": "expense", "color_key": "cat-7"},
    {"name": "Entertainment", "type": "expense", "color_key": "cat-8"},
    {"name": "Other", "type": "expense", "color_key": "cat-9"},
    # Income categories
    {"name": "Salary", "type": "income", "color_key": "cat-10"},
    {"name": "Other income", "type": "income", "color_key": "cat-1"},
]


def get_db_path() -> Path:
    """Return database file path from environment or default."""
    custom_path = os.getenv("FINTRACK_DB_PATH")
    if custom_path:
        return Path(custom_path)
    return DEFAULT_DB_PATH


@contextmanager
def get_connection(db_path: Path | None = None) -> Generator[sqlite3.Connection, None, None]:
    """Yield a SQLite connection with foreign keys and row factory enabled."""
    target_path = db_path or get_db_path()
    target_path.parent.mkdir(parents=True, exist_ok=True)

    conn = sqlite3.connect(str(target_path))
    conn.execute("PRAGMA foreign_keys = ON;")
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


def init_db(db_path: Path | None = None) -> None:
    """Initialize database tables and seed default categories if empty."""
    with get_connection(db_path) as conn:
        cursor = conn.cursor()

        # Categories table
        cursor.execute(
            """
            CREATE TABLE IF NOT EXISTS categories (
                id TEXT PRIMARY KEY,
                name TEXT NOT NULL COLLATE NOCASE UNIQUE,
                type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
                color_key TEXT NOT NULL,
                created_at TEXT NOT NULL
            );
            """
        )

        # Transactions table (money stored in integer paise)
        cursor.execute(
            """
            CREATE TABLE IF NOT EXISTS transactions (
                id TEXT PRIMARY KEY,
                amount INTEGER NOT NULL CHECK(amount > 0),
                type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
                category_id TEXT NOT NULL REFERENCES categories(id),
                date TEXT NOT NULL,
                note TEXT DEFAULT '',
                payment_method TEXT NOT NULL CHECK(payment_method IN ('Cash', 'UPI')),
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );
            """
        )

        # Create indexes for fast date queries and category joins
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_transactions_date ON transactions(date);"
        )
        cursor.execute(
            "CREATE INDEX IF NOT EXISTS idx_transactions_category_id ON transactions(category_id);"
        )

        # Seed categories if table is empty
        cursor.execute("SELECT COUNT(*) FROM categories;")
        count = cursor.fetchone()[0]
        if count == 0:
            now_iso = datetime.now(timezone.utc).isoformat()
            for cat in DEFAULT_CATEGORIES:
                cat_id = str(uuid.uuid4())
                cursor.execute(
                    """
                    INSERT INTO categories (id, name, type, color_key, created_at)
                    VALUES (?, ?, ?, ?, ?);
                    """,
                    (cat_id, cat["name"], cat["type"], cat["color_key"], now_iso),
                )
