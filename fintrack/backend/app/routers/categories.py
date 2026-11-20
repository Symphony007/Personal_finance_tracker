"""API routes for category management."""
from typing import List
import uuid
from fastapi import APIRouter, HTTPException, status

from app.db import get_db
from app.models import CategoryCreate, CategoryResponse, CategoryUpdate

router = APIRouter(prefix="/categories", tags=["Categories"])


@router.get("", response_model=List[CategoryResponse])
def list_categories() -> List[CategoryResponse]:
    """Retrieve all categories."""
    with get_db() as conn:
        cursor = conn.execute("SELECT id, name, parent_id, is_income FROM categories ORDER BY name ASC")
        rows = cursor.fetchall()
        return [
            CategoryResponse(
                id=r["id"],
                name=r["name"],
                parent_id=r["parent_id"],
                is_income=bool(r["is_income"]),
            )
            for r in rows
        ]


@router.post("", response_model=CategoryResponse, status_code=status.HTTP_201_CREATED)
def create_category(cat: CategoryCreate) -> CategoryResponse:
    """Create a new category."""
    with get_db() as conn:
        cat_id = cat.id or f"cat_{uuid.uuid4().hex[:12]}"
        if cat.parent_id:
            parent = conn.execute("SELECT id FROM categories WHERE id = ?", (cat.parent_id,)).fetchone()
            if not parent:
                raise HTTPException(status_code=400, detail=f"Parent category '{cat.parent_id}' does not exist")

        existing = conn.execute("SELECT id FROM categories WHERE id = ?", (cat_id,)).fetchone()
        if existing:
            raise HTTPException(status_code=400, detail=f"Category with ID '{cat_id}' already exists")

        conn.execute(
            """
            INSERT INTO categories (id, name, parent_id, is_income)
            VALUES (?, ?, ?, ?)
            """,
            (cat_id, cat.name, cat.parent_id, 1 if cat.is_income else 0),
        )
        return CategoryResponse(
            id=cat_id,
            name=cat.name,
            parent_id=cat.parent_id,
            is_income=cat.is_income,
        )


@router.get("/{category_id}", response_model=CategoryResponse)
def get_category(category_id: str) -> CategoryResponse:
    """Get category by ID."""
    with get_db() as conn:
        row = conn.execute("SELECT id, name, parent_id, is_income FROM categories WHERE id = ?", (category_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Category not found")
        return CategoryResponse(
            id=row["id"],
            name=row["name"],
            parent_id=row["parent_id"],
            is_income=bool(row["is_income"]),
        )


@router.put("/{category_id}", response_model=CategoryResponse)
def update_category(category_id: str, updates: CategoryUpdate) -> CategoryResponse:
    """Update category."""
    with get_db() as conn:
        row = conn.execute("SELECT id, name, parent_id, is_income FROM categories WHERE id = ?", (category_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Category not found")

        curr = dict(row)
        new_name = updates.name if updates.name is not None else curr["name"]
        new_parent = updates.parent_id if updates.parent_id is not None else curr["parent_id"]
        new_is_income = updates.is_income if updates.is_income is not None else bool(curr["is_income"])

        if new_parent and new_parent == category_id:
            raise HTTPException(status_code=400, detail="Category cannot be its own parent")

        if new_parent:
            parent = conn.execute("SELECT id FROM categories WHERE id = ?", (new_parent,)).fetchone()
            if not parent:
                raise HTTPException(status_code=400, detail=f"Parent category '{new_parent}' does not exist")

        conn.execute(
            "UPDATE categories SET name = ?, parent_id = ?, is_income = ? WHERE id = ?",
            (new_name, new_parent, 1 if new_is_income else 0, category_id),
        )

        return CategoryResponse(
            id=category_id,
            name=new_name,
            parent_id=new_parent,
            is_income=new_is_income,
        )


@router.delete("/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_category(category_id: str) -> None:
    """Delete a category."""
    with get_db() as conn:
        row = conn.execute("SELECT id FROM categories WHERE id = ?", (category_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Category not found")
        conn.execute("DELETE FROM categories WHERE id = ?", (category_id,))
