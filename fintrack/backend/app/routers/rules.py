"""API routes for merchant categorization rules."""
from typing import List
import uuid
from fastapi import APIRouter, HTTPException, status

from app.db import get_db
from app.models import MerchantRuleCreate, MerchantRuleResponse, MerchantRuleUpdate

router = APIRouter(prefix="/rules", tags=["Merchant Rules"])


@router.get("", response_model=List[MerchantRuleResponse])
def list_rules() -> List[MerchantRuleResponse]:
    """List all merchant categorization rules ordered by priority."""
    with get_db() as conn:
        cursor = conn.execute(
            "SELECT id, pattern, match_type, category_id, priority FROM merchant_rules ORDER BY priority ASC, id ASC"
        )
        rows = cursor.fetchall()
        return [MerchantRuleResponse(**dict(r)) for r in rows]


@router.post("", response_model=MerchantRuleResponse, status_code=status.HTTP_201_CREATED)
def create_rule(rule: MerchantRuleCreate) -> MerchantRuleResponse:
    """Create a new merchant categorization rule."""
    with get_db() as conn:
        rule_id = rule.id or f"rule_{uuid.uuid4().hex[:12]}"
        # Validate category exists
        cat = conn.execute("SELECT id FROM categories WHERE id = ?", (rule.category_id,)).fetchone()
        if not cat:
            raise HTTPException(status_code=400, detail=f"Category '{rule.category_id}' does not exist")

        existing = conn.execute("SELECT id FROM merchant_rules WHERE id = ?", (rule_id,)).fetchone()
        if existing:
            raise HTTPException(status_code=400, detail=f"Rule with ID '{rule_id}' already exists")

        conn.execute(
            """
            INSERT INTO merchant_rules (id, pattern, match_type, category_id, priority)
            VALUES (?, ?, ?, ?, ?)
            """,
            (rule_id, rule.pattern, rule.match_type, rule.category_id, rule.priority),
        )

        return MerchantRuleResponse(
            id=rule_id,
            pattern=rule.pattern,
            match_type=rule.match_type,
            category_id=rule.category_id,
            priority=rule.priority,
        )


@router.get("/{rule_id}", response_model=MerchantRuleResponse)
def get_rule(rule_id: str) -> MerchantRuleResponse:
    """Get single rule by ID."""
    with get_db() as conn:
        row = conn.execute(
            "SELECT id, pattern, match_type, category_id, priority FROM merchant_rules WHERE id = ?",
            (rule_id,),
        ).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Rule not found")
        return MerchantRuleResponse(**dict(row))


@router.put("/{rule_id}", response_model=MerchantRuleResponse)
def update_rule(rule_id: str, updates: MerchantRuleUpdate) -> MerchantRuleResponse:
    """Update an existing rule."""
    with get_db() as conn:
        row = conn.execute(
            "SELECT id, pattern, match_type, category_id, priority FROM merchant_rules WHERE id = ?",
            (rule_id,),
        ).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Rule not found")

        curr = dict(row)
        new_pattern = updates.pattern if updates.pattern is not None else curr["pattern"]
        new_match_type = updates.match_type if updates.match_type is not None else curr["match_type"]
        new_cat_id = updates.category_id if updates.category_id is not None else curr["category_id"]
        new_priority = updates.priority if updates.priority is not None else curr["priority"]

        if updates.category_id is not None:
            cat = conn.execute("SELECT id FROM categories WHERE id = ?", (new_cat_id,)).fetchone()
            if not cat:
                raise HTTPException(status_code=400, detail=f"Category '{new_cat_id}' does not exist")

        conn.execute(
            """
            UPDATE merchant_rules
            SET pattern = ?, match_type = ?, category_id = ?, priority = ?
            WHERE id = ?
            """,
            (new_pattern, new_match_type, new_cat_id, new_priority, rule_id),
        )

        return MerchantRuleResponse(
            id=rule_id,
            pattern=new_pattern,
            match_type=new_match_type,
            category_id=new_cat_id,
            priority=new_priority,
        )


@router.delete("/{rule_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_rule(rule_id: str) -> None:
    """Delete a merchant rule."""
    with get_db() as conn:
        row = conn.execute("SELECT id FROM merchant_rules WHERE id = ?", (rule_id,)).fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Rule not found")
        conn.execute("DELETE FROM merchant_rules WHERE id = ?", (rule_id,))
