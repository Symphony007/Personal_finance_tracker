"""API routes for transactions management."""
from datetime import datetime, timezone
from typing import List, Optional
import uuid
from fastapi import APIRouter, HTTPException, Query, status

from app.db import get_db
from app.models import (
    TransactionCreate,
    TransactionResponse,
    TransactionUpdate,
    UncategorizedMerchantResponse,
)
from app.pipeline import (
    categorize_merchant,
    check_is_transfer,
    normalize_merchant,
)

router = APIRouter(prefix="/transactions", tags=["Transactions"])


@router.post("", response_model=TransactionResponse, status_code=status.HTTP_201_CREATED)
def create_transaction(txn: TransactionCreate) -> TransactionResponse:
    """
    Create a new transaction (manual entry e.g. cash, or single API entry).
    Auto-normalizes merchant, categorizes via rules if not provided, and flags transfers.
    """
    with get_db() as conn:
        # Validate account exists
        acct = conn.execute("SELECT id, name FROM accounts WHERE id = ?", (txn.account_id,)).fetchone()
        if not acct:
            raise HTTPException(status_code=400, detail=f"Account '{txn.account_id}' does not exist")

        # Validate category if provided
        cat_name = None
        if txn.category_id:
            cat = conn.execute("SELECT id, name FROM categories WHERE id = ?", (txn.category_id,)).fetchone()
            if not cat:
                raise HTTPException(status_code=400, detail=f"Category '{txn.category_id}' does not exist")
            cat_name = cat["name"]

        # Ensure ID uniqueness
        txn_id = txn.id or str(uuid.uuid4())
        existing = conn.execute("SELECT id FROM transactions WHERE id = ?", (txn_id,)).fetchone()
        if existing:
            raise HTTPException(status_code=400, detail=f"Transaction with ID '{txn_id}' already exists")

        # Normalize merchant if not provided
        merchant_norm = txn.merchant_norm or normalize_merchant(txn.merchant_raw)

        # Categorize via rules if category_id not provided
        category_id = txn.category_id
        if not category_id:
            rules_cursor = conn.execute(
                "SELECT id, pattern, match_type, category_id, priority FROM merchant_rules ORDER BY priority ASC, id ASC"
            )
            rules = rules_cursor.fetchall()
            category_id = categorize_merchant(merchant_norm, rules)
            if category_id:
                cat_row = conn.execute("SELECT name FROM categories WHERE id = ?", (category_id,)).fetchone()
                if cat_row:
                    cat_name = cat_row["name"]

        # Check transfer status
        is_transfer = txn.is_transfer or check_is_transfer(txn.merchant_raw, category_id)

        now_iso = datetime.now(timezone.utc).isoformat()

        conn.execute(
            """
            INSERT INTO transactions (
                id, account_id, ts, amount_minor, currency, direction,
                merchant_raw, merchant_norm, category_id, source,
                external_ref, is_transfer, notes, created_at
            )
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                txn_id,
                txn.account_id,
                txn.ts,
                txn.amount_minor,
                txn.currency,
                txn.direction,
                txn.merchant_raw,
                merchant_norm,
                category_id,
                txn.source,
                txn.external_ref,
                1 if is_transfer else 0,
                txn.notes,
                now_iso,
            ),
        )

        return TransactionResponse(
            id=txn_id,
            account_id=txn.account_id,
            account_name=acct["name"],
            ts=txn.ts,
            amount_minor=txn.amount_minor,
            currency=txn.currency,
            direction=txn.direction,
            merchant_raw=txn.merchant_raw,
            merchant_norm=merchant_norm,
            category_id=category_id,
            category_name=cat_name,
            source=txn.source,
            external_ref=txn.external_ref,
            is_transfer=is_transfer,
            notes=txn.notes,
            created_at=now_iso,
        )


@router.get("", response_model=List[TransactionResponse])
def list_transactions(
    account_id: Optional[str] = None,
    category_id: Optional[str] = None,
    direction: Optional[str] = None,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
    is_transfer: Optional[bool] = None,
    uncategorized: Optional[bool] = None,
    limit: int = Query(default=100, ge=1, le=1000),
    offset: int = Query(default=0, ge=0),
) -> List[TransactionResponse]:
    """Retrieve transactions with comprehensive filters and pagination."""
    query = """
        SELECT
            t.id, t.account_id, a.name as account_name, t.ts, t.amount_minor,
            t.currency, t.direction, t.merchant_raw, t.merchant_norm,
            t.category_id, c.name as category_name, t.source,
            t.external_ref, t.is_transfer, t.notes, t.created_at
        FROM transactions t
        LEFT JOIN accounts a ON t.account_id = a.id
        LEFT JOIN categories c ON t.category_id = c.id
        WHERE 1=1
    """
    params: List[object] = []

    if account_id:
        query += " AND t.account_id = ?"
        params.append(account_id)

    if category_id:
        query += " AND t.category_id = ?"
        params.append(category_id)

    if direction:
        query += " AND t.direction = ?"
        params.append(direction.lower())

    if start_date:
        query += " AND t.ts >= ?"
        params.append(start_date)

    if end_date:
        query += " AND t.ts <= ?"
        params.append(end_date)

    if is_transfer is not None:
        query += " AND t.is_transfer = ?"
        params.append(1 if is_transfer else 0)

    if uncategorized is True:
        query += " AND t.category_id IS NULL"

    query += " ORDER BY t.ts DESC, t.created_at DESC LIMIT ? OFFSET ?"
    params.extend([limit, offset])

    with get_db() as conn:
        cursor = conn.execute(query, params)
        rows = cursor.fetchall()
        return [
            TransactionResponse(
                id=r["id"],
                account_id=r["account_id"],
                account_name=r["account_name"],
                ts=r["ts"],
                amount_minor=r["amount_minor"],
                currency=r["currency"],
                direction=r["direction"],
                merchant_raw=r["merchant_raw"],
                merchant_norm=r["merchant_norm"],
                category_id=r["category_id"],
                category_name=r["category_name"],
                source=r["source"],
                external_ref=r["external_ref"],
                is_transfer=bool(r["is_transfer"]),
                notes=r["notes"],
                created_at=r["created_at"],
            )
            for r in rows
        ]


@router.get("/uncategorized", response_model=List[UncategorizedMerchantResponse])
def list_uncategorized_merchants() -> List[UncategorizedMerchantResponse]:
    """
    List distinct uncategorized merchants aggregated by frequency and volume.
    Used for creating new rules and user review.
    """
    query = """
        SELECT
            merchant_norm,
            MAX(merchant_raw) as sample_raw,
            COUNT(*) as count,
            SUM(amount_minor) as total_amount_minor,
            MAX(ts) as latest_ts
        FROM transactions
        WHERE category_id IS NULL AND is_transfer = 0
        GROUP BY merchant_norm
        ORDER BY count DESC, total_amount_minor DESC
    """
    with get_db() as conn:
        cursor = conn.execute(query)
        rows = cursor.fetchall()
        return [
            UncategorizedMerchantResponse(
                merchant_norm=r["merchant_norm"],
                sample_raw=r["sample_raw"],
                count=r["count"],
                total_amount_minor=r["total_amount_minor"] or 0,
                latest_ts=r["latest_ts"],
            )
            for r in rows
        ]


@router.get("/{txn_id}", response_model=TransactionResponse)
def get_transaction(txn_id: str) -> TransactionResponse:
    """Get single transaction by ID."""
    query = """
        SELECT
            t.id, t.account_id, a.name as account_name, t.ts, t.amount_minor,
            t.currency, t.direction, t.merchant_raw, t.merchant_norm,
            t.category_id, c.name as category_name, t.source,
            t.external_ref, t.is_transfer, t.notes, t.created_at
        FROM transactions t
        LEFT JOIN accounts a ON t.account_id = a.id
        LEFT JOIN categories c ON t.category_id = c.id
        WHERE t.id = ?
    """
    with get_db() as conn:
        row = conn.execute(query, (txn_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Transaction not found")
        return TransactionResponse(
            id=row["id"],
            account_id=row["account_id"],
            account_name=row["account_name"],
            ts=row["ts"],
            amount_minor=row["amount_minor"],
            currency=row["currency"],
            direction=row["direction"],
            merchant_raw=row["merchant_raw"],
            merchant_norm=row["merchant_norm"],
            category_id=row["category_id"],
            category_name=row["category_name"],
            source=row["source"],
            external_ref=row["external_ref"],
            is_transfer=bool(row["is_transfer"]),
            notes=row["notes"],
            created_at=row["created_at"],
        )


@router.put("/{txn_id}", response_model=TransactionResponse)
def update_transaction(txn_id: str, updates: TransactionUpdate) -> TransactionResponse:
    """
    Update a transaction (e.g. categorize, toggle transfer flag, edit notes).
    """
    with get_db() as conn:
        row = conn.execute("SELECT * FROM transactions WHERE id = ?", (txn_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Transaction not found")

        curr = dict(row)
        cat_id = updates.category_id if updates.category_id is not None else curr["category_id"]
        is_trf = updates.is_transfer if updates.is_transfer is not None else bool(curr["is_transfer"])
        notes = updates.notes if updates.notes is not None else curr["notes"]
        m_norm = updates.merchant_norm if updates.merchant_norm is not None else curr["merchant_norm"]

        if updates.category_id is not None and cat_id:
            cat = conn.execute("SELECT id FROM categories WHERE id = ?", (cat_id,)).fetchone()
            if not cat:
                raise HTTPException(status_code=400, detail=f"Category '{cat_id}' does not exist")

        conn.execute(
            """
            UPDATE transactions
            SET category_id = ?, is_transfer = ?, notes = ?, merchant_norm = ?
            WHERE id = ?
            """,
            (cat_id, 1 if is_trf else 0, notes, m_norm, txn_id),
        )

        # Rule creation from an edit if requested
        if updates.always_categorize_merchant and cat_id and m_norm:
            existing_rule = conn.execute(
                "SELECT id FROM merchant_rules WHERE pattern = ? AND match_type = 'contains'",
                (m_norm,),
            ).fetchone()
            if existing_rule:
                conn.execute(
                    "UPDATE merchant_rules SET category_id = ?, priority = 50 WHERE id = ?",
                    (cat_id, existing_rule["id"]),
                )
            else:
                new_rule_id = f"rule_{uuid.uuid4().hex[:12]}"
                conn.execute(
                    """
                    INSERT INTO merchant_rules (id, pattern, match_type, category_id, priority)
                    VALUES (?, ?, ?, ?, ?)
                    """,
                    (new_rule_id, m_norm, "contains", cat_id, 50),
                )

    return get_transaction(txn_id)


@router.delete("/{txn_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_transaction(txn_id: str) -> None:
    """Delete a transaction."""
    with get_db() as conn:
        row = conn.execute("SELECT id FROM transactions WHERE id = ?", (txn_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Transaction not found")
        conn.execute("DELETE FROM transactions WHERE id = ?", (txn_id,))
