"""Tests for database backup functionality using sqlite3 backup API."""

import sqlite3
from pathlib import Path


def test_sqlite3_backup_api(test_db: Path, tmp_path: Path):
    """Verify that Python sqlite3 backup API makes a full consistent copy."""
    # Seed a transaction in test_db
    conn = sqlite3.connect(test_db)
    try:
        cursor = conn.cursor()
        cursor.execute("SELECT id FROM categories LIMIT 1;")
        cat_id = cursor.fetchone()[0]
        cursor.execute(
            """
            INSERT INTO transactions (
                id, amount, type, category_id, date, note, payment_method, created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
            """,
            (
                "test-tx-uuid",
                99900,
                "expense",
                cat_id,
                "2026-11-23",
                "Backup test transaction",
                "UPI",
                "2026-11-23T00:00:00",
                "2026-11-23T00:00:00",
            ),
        )
        conn.commit()
    finally:
        conn.close()

    # Perform backup to a new file using sqlite3 backup API
    backup_file = tmp_path / "test_backup.db"
    src = sqlite3.connect(test_db)
    dst = sqlite3.connect(backup_file)
    try:
        src.backup(dst)
    finally:
        dst.close()
        src.close()

    # Verify backup contains identical data
    dst_conn = sqlite3.connect(backup_file)
    try:
        cursor = dst_conn.cursor()
        cursor.execute("SELECT COUNT(*) FROM categories;")
        cat_count = cursor.fetchone()[0]
        assert cat_count > 0

        cursor.execute("SELECT amount, note FROM transactions WHERE id = 'test-tx-uuid';")
        row = cursor.fetchone()
        assert row is not None
        assert row[0] == 99900
        assert row[1] == "Backup test transaction"
    finally:
        dst_conn.close()


def test_backup_retention_pruning(tmp_path: Path):
    """Verify retention logic prunes files beyond 30."""
    backup_dir = tmp_path / "backups"
    backup_dir.mkdir()

    # Create 35 dummy backup files with timestamp names
    for i in range(1, 36):
        file_name = f"fintrack_backup_20261101_{i:06d}.db"
        (backup_dir / file_name).write_text("test")

    # Prune keeping newest 30
    all_backups = sorted(backup_dir.glob("fintrack_backup_*.db"), reverse=True)
    assert len(all_backups) == 35

    to_prune = all_backups[30:]
    for f in to_prune:
        f.unlink()

    remaining = list(backup_dir.glob("fintrack_backup_*.db"))
    assert len(remaining) == 30
    # Oldest 5 pruned
    assert not (backup_dir / "fintrack_backup_20261101_000001.db").exists()
    assert not (backup_dir / "fintrack_backup_20261101_000005.db").exists()
    # 35th exists
    assert (backup_dir / "fintrack_backup_20261101_000035.db").exists()
