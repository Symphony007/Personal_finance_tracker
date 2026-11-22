"""Category management endpoints."""

import uuid
from datetime import datetime, timezone
import sqlite3
from fastapi import APIRouter, HTTPException, status

from ..db import get_connection
from ..models import CategoryCreate, CategoryResponse

router = APIRouter(prefix="/api/categories", tags=["categories"])


@router.get("", response_model=list[CategoryResponse])
def list_categories() -> list[CategoryResponse]:
    """Return all categories with transaction counts, sorted by type and name."""
    with get_connection() as conn:
        cursor = conn.cursor()
        cursor.execute(
            """
            SELECT 
                c.id, c.name, c.type, c.color_key, c.created_at,
                COUNT(t.id) as transaction_count
            FROM categories c
            LEFT JOIN transactions t ON c.id = t.category_id
            GROUP BY c.id
            ORDER BY c.type ASC, c.name ASC;
            """
        )
        rows = cursor.fetchall()
        return [
            CategoryResponse(
                id=row["id"],
                name=row["name"],
                type=row["type"],
                color_key=row["color_key"],
                created_at=row["created_at"],
                transaction_count=row["transaction_count"],
            )
            for row in rows
        ]


@router.post("", response_model=CategoryResponse, status_code=status.HTTP_201_CREATED)
def create_category(payload: CategoryCreate) -> CategoryResponse:
    """Add a new category."""
    with get_connection() as conn:
        cursor = conn.cursor()

        # Check for duplicate name
        cursor.execute("SELECT id FROM categories WHERE name = ?;", (payload.name,))
        if cursor.fetchone():
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Category '{payload.name}' already exists",
            )

        cat_id = str(uuid.uuid4())
        created_at = datetime.now(timezone.utc).isoformat()

        cursor.execute(
            """
            INSERT INTO categories (id, name, type, color_key, created_at)
            VALUES (?, ?, ?, ?, ?);
            """,
            (cat_id, payload.name, payload.type, payload.color_key, created_at),
        )

        return CategoryResponse(
            id=cat_id,
            name=payload.name,
            type=payload.type,
            color_key=payload.color_key,
            created_at=created_at,
            transaction_count=0,
        )


@router.delete("/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_category(category_id: str) -> None:
    """Delete a category if it has no associated transactions."""
    with get_connection() as conn:
        cursor = conn.cursor()

        # Check if category exists
        cursor.execute("SELECT id, name FROM categories WHERE id = ?;", (category_id,))
        cat = cursor.fetchone()
        if not cat:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Category not found",
            )

        # Check for transactions referencing this category
        cursor.execute("SELECT COUNT(*) FROM transactions WHERE category_id = ?;", (category_id,))
        count = cursor.fetchone()[0]
        if count > 0:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Cannot delete category '{cat['name']}': it is used by {count} transaction(s)",
            )

        cursor.execute("DELETE FROM categories WHERE id = ?;", (category_id,))
