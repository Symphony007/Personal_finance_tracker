"""Transaction endpoints: create, read, update, delete."""

import re
import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, HTTPException, Query, status

from ..db import get_connection
from ..models import (
    TransactionCreate,
    TransactionResponse,
    TransactionUpdate,
)

router = APIRouter(prefix="/api/transactions", tags=["transactions"])


def _validate_month(month: str) -> None:
    if not re.match(r"^\d{4}-\d{2}$", month):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Month must be in YYYY-MM format",
        )


@router.get("", response_model=list[TransactionResponse])
def list_transactions(
    month: str = Query(default_factory=lambda: datetime.now(timezone.utc).strftime("%Y-%m"))
) -> list[TransactionResponse]:
    """Return transactions for the given month, sorted by date DESC, created_at DESC."""
    _validate_month(month)

    with get_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(
            """
            SELECT 
                t.id, t.amount, t.type, t.category_id, t.date, t.note,
                t.payment_method, t.created_at, t.updated_at,
                c.name as category_name, c.color_key as category_color_key
            FROM transactions t
            JOIN categories c ON t.category_id = c.id
            WHERE t.date LIKE ? || '%'
            ORDER BY t.date DESC, t.created_at DESC;
            """,
            (month,),
        )
        rows = cursor.fetchall()
        return [
            TransactionResponse(
                id=row["id"],
                amount=row["amount"],
                type=row["type"],
                category_id=row["category_id"],
                date=row["date"],
                note=row["note"] or "",
                payment_method=row["payment_method"],
                created_at=row["created_at"],
                updated_at=row["updated_at"],
                category_name=row["category_name"],
                category_color_key=row["category_color_key"],
            )
            for row in rows
        ]


@router.post("", response_model=TransactionResponse, status_code=status.HTTP_201_CREATED)
def create_transaction(payload: TransactionCreate) -> TransactionResponse:
    """Record a new transaction."""
    with get_connection() as conn:
        cursor = conn.cursor()

        # Validate category exists and matches transaction type
        cursor.execute(
            "SELECT id, name, type, color_key FROM categories WHERE id = ?;",
            (payload.category_id,),
        )
        cat = cursor.fetchone()
        if not cat:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Category with id '{payload.category_id}' does not exist",
            )
        if cat["type"] != payload.type:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Category '{cat['name']}' is an {cat['type']} category, cannot be used for {payload.type}",
            )

        tx_id = payload.id if payload.id else str(uuid.uuid4())
        now_iso = datetime.now(timezone.utc).isoformat()

        cursor.execute(
            """
            INSERT INTO transactions (
                id, amount, type, category_id, date, note, payment_method, created_at, updated_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
            """,
            (
                tx_id,
                payload.amount,
                payload.type,
                payload.category_id,
                payload.date,
                payload.note.strip(),
                payload.payment_method,
                now_iso,
                now_iso,
            ),
        )

        return TransactionResponse(
            id=tx_id,
            amount=payload.amount,
            type=payload.type,
            category_id=payload.category_id,
            category_name=cat["name"],
            category_color_key=cat["color_key"],
            date=payload.date,
            note=payload.note.strip(),
            payment_method=payload.payment_method,
            created_at=now_iso,
            updated_at=now_iso,
        )


@router.put("/{tx_id}", response_model=TransactionResponse)
def update_transaction(tx_id: str, payload: TransactionUpdate) -> TransactionResponse:
    """Update an existing transaction."""
    with get_connection() as conn:
        cursor = conn.cursor()

        # Check existing transaction
        cursor.execute("SELECT id, created_at FROM transactions WHERE id = ?;", (tx_id,))
        existing = cursor.fetchone()
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Transaction not found",
            )

        # Validate category
        cursor.execute(
            "SELECT id, name, type, color_key FROM categories WHERE id = ?;",
            (payload.category_id,),
        )
        cat = cursor.fetchone()
        if not cat:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Category with id '{payload.category_id}' does not exist",
            )
        if cat["type"] != payload.type:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Category '{cat['name']}' is an {cat['type']} category, cannot be used for {payload.type}",
            )

        now_iso = datetime.now(timezone.utc).isoformat()
        cursor.execute(
            """
            UPDATE transactions
            SET amount = ?, type = ?, category_id = ?, date = ?, note = ?,
                payment_method = ?, updated_at = ?
            WHERE id = ?;
            """,
            (
                payload.amount,
                payload.type,
                payload.category_id,
                payload.date,
                payload.note.strip(),
                payload.payment_method,
                now_iso,
                tx_id,
            ),
        )

        return TransactionResponse(
            id=tx_id,
            amount=payload.amount,
            type=payload.type,
            category_id=payload.category_id,
            category_name=cat["name"],
            category_color_key=cat["color_key"],
            date=payload.date,
            note=payload.note.strip(),
            payment_method=payload.payment_method,
            created_at=existing["created_at"],
            updated_at=now_iso,
        )


@router.delete("/{tx_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_transaction(tx_id: str) -> None:
    """Delete a transaction."""
    with get_connection() as conn:
        cursor = conn.cursor()
        cursor.execute("SELECT id FROM transactions WHERE id = ?;", (tx_id,))
        if not cursor.fetchone():
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Transaction not found",
            )

        cursor.execute("DELETE FROM transactions WHERE id = ?;", (tx_id,))
