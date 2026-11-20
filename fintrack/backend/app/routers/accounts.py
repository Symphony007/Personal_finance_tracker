"""API routes for account management."""
from datetime import datetime, timezone
from typing import List
import uuid
from fastapi import APIRouter, HTTPException, status

from app.db import get_db
from app.models import AccountCreate, AccountResponse, AccountUpdate

router = APIRouter(prefix="/accounts", tags=["Accounts"])


@router.get("", response_model=List[AccountResponse])
def list_accounts() -> List[AccountResponse]:
    """Retrieve all financial accounts."""
    with get_db() as conn:
        cursor = conn.execute("SELECT id, name, type, currency, created_at FROM accounts ORDER BY name ASC")
        rows = cursor.fetchall()
        return [AccountResponse(**dict(r)) for r in rows]


@router.post("", response_model=AccountResponse, status_code=status.HTTP_201_CREATED)
def create_account(account: AccountCreate) -> AccountResponse:
    """Create a new account (bank, cash, card, wallet, broker, crypto)."""
    with get_db() as conn:
        acct_id = account.id or f"acc_{uuid.uuid4().hex[:12]}"
        # Check if ID exists
        existing = conn.execute("SELECT id FROM accounts WHERE id = ?", (acct_id,)).fetchone()
        if existing:
            raise HTTPException(status_code=400, detail=f"Account with ID '{acct_id}' already exists")

        now_iso = datetime.now(timezone.utc).isoformat()
        conn.execute(
            """
            INSERT INTO accounts (id, name, type, currency, created_at)
            VALUES (?, ?, ?, ?, ?)
            """,
            (acct_id, account.name, account.type, account.currency, now_iso),
        )
        return AccountResponse(
            id=acct_id,
            name=account.name,
            type=account.type,
            currency=account.currency,
            created_at=now_iso,
        )


@router.get("/{account_id}", response_model=AccountResponse)
def get_account(account_id: str) -> AccountResponse:
    """Get single account by ID."""
    with get_db() as conn:
        row = conn.execute("SELECT id, name, type, currency, created_at FROM accounts WHERE id = ?", (account_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Account not found")
        return AccountResponse(**dict(row))


@router.put("/{account_id}", response_model=AccountResponse)
def update_account(account_id: str, updates: AccountUpdate) -> AccountResponse:
    """Update account details."""
    with get_db() as conn:
        row = conn.execute("SELECT id, name, type, currency, created_at FROM accounts WHERE id = ?", (account_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Account not found")

        current = dict(row)
        new_name = updates.name if updates.name is not None else current["name"]
        new_type = updates.type if updates.type is not None else current["type"]
        new_currency = updates.currency if updates.currency is not None else current["currency"]

        conn.execute(
            "UPDATE accounts SET name = ?, type = ?, currency = ? WHERE id = ?",
            (new_name, new_type, new_currency, account_id),
        )

        return AccountResponse(
            id=account_id,
            name=new_name,
            type=new_type,
            currency=new_currency,
            created_at=current["created_at"],
        )


@router.delete("/{account_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_account(account_id: str) -> None:
    """Delete an account and cascade delete its transactions."""
    with get_db() as conn:
        row = conn.execute("SELECT id FROM accounts WHERE id = ?", (account_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Account not found")
        conn.execute("DELETE FROM accounts WHERE id = ?", (account_id,))
