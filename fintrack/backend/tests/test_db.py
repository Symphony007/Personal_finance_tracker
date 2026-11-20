"""Tests for database initialization, schema integrity, and seeding."""
import sqlite3
import pytest
from app.db import get_connection, init_db


def test_schema_and_defaults_seeded(setup_test_env):
    """Verify that init_db creates all tables and seeds default account & categories."""
    conn = get_connection(setup_test_env)

    # 1. Cash account exists
    cash_acct = conn.execute("SELECT * FROM accounts WHERE id = 'acc_cash_default'").fetchone()
    assert cash_acct is not None
    assert cash_acct["name"] == "Cash Wallet"
    assert cash_acct["type"] == "cash"
    assert cash_acct["currency"] == "INR"

    # 2. Categories seeded
    categories = conn.execute("SELECT COUNT(*) as count FROM categories").fetchone()["count"]
    assert categories > 10

    # Check parent-child hierarchy
    subcat = conn.execute("SELECT * FROM categories WHERE id = 'cat_food_delivery'").fetchone()
    assert subcat is not None
    assert subcat["parent_id"] == "cat_food"

    # 3. Rules seeded
    rules_count = conn.execute("SELECT COUNT(*) as count FROM merchant_rules").fetchone()["count"]
    assert rules_count >= 10

    conn.close()


def test_foreign_key_enforcement(setup_test_env):
    """Verify that foreign key constraints are strictly enforced."""
    conn = get_connection(setup_test_env)

    # Inserting transaction with non-existent account must fail
    with pytest.raises(sqlite3.IntegrityError):
        conn.execute(
            """
            INSERT INTO transactions (
                id, account_id, ts, amount_minor, currency, direction,
                merchant_raw, merchant_norm, source, created_at
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                "txn_invalid",
                "non_existent_account",
                "2026-11-20T10:00:00Z",
                5000,
                "INR",
                "debit",
                "TEST",
                "TEST",
                "manual",
                "2026-11-20T10:00:00Z",
            ),
        )
    conn.close()


def test_idempotent_init(setup_test_env):
    """Calling init_db multiple times must not crash or duplicate seeded entries."""
    init_db(setup_test_env)
    conn = get_connection(setup_test_env)
    cash_accounts = conn.execute("SELECT COUNT(*) as count FROM accounts WHERE id = 'acc_cash_default'").fetchone()["count"]
    assert cash_accounts == 1
    conn.close()
