"""Monthly summary and expense breakdown endpoint."""

import re
from datetime import datetime, timezone
from fastapi import APIRouter, HTTPException, Query, status

from ..db import get_connection
from ..models import CategoryBreakdownItem, MonthSummaryResponse

router = APIRouter(prefix="/api/summary", tags=["summary"])


def _validate_month(month: str) -> None:
    if not re.match(r"^\d{4}-\d{2}$", month):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Month must be in YYYY-MM format",
        )


@router.get("", response_model=MonthSummaryResponse)
def get_month_summary(
    month: str = Query(default_factory=lambda: datetime.now(timezone.utc).strftime("%Y-%m"))
) -> MonthSummaryResponse:
    """Calculate totals and category breakdown for the given month."""
    _validate_month(month)

    with get_connection() as conn:
        cursor = conn.cursor()

        # Total expenses and income
        cursor.execute(
            """
            SELECT 
                COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense,
                COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income
            FROM transactions
            WHERE date LIKE ? || '%';
            """,
            (month,),
        )
        row = cursor.fetchone()
        total_expense = row["total_expense"] if row else 0
        total_income = row["total_income"] if row else 0
        net = total_income - total_expense

        # Expense category breakdown
        cursor.execute(
            """
            SELECT 
                c.id as category_id,
                c.name as category_name,
                c.color_key,
                SUM(t.amount) as total
            FROM transactions t
            JOIN categories c ON t.category_id = c.id
            WHERE t.type = 'expense' AND t.date LIKE ? || '%'
            GROUP BY c.id
            ORDER BY total DESC;
            """,
            (month,),
        )
        cat_rows = cursor.fetchall()

        breakdown: list[CategoryBreakdownItem] = []
        for cat in cat_rows:
            cat_total = cat["total"]
            percentage = round((cat_total / total_expense) * 100.0, 1) if total_expense > 0 else 0.0
            breakdown.append(
                CategoryBreakdownItem(
                    category_id=cat["category_id"],
                    category_name=cat["category_name"],
                    color_key=cat["color_key"],
                    total=cat_total,
                    percentage=percentage,
                )
            )

        return MonthSummaryResponse(
            month=month,
            total_expense=total_expense,
            total_income=total_income,
            net=net,
            category_breakdown=breakdown,
        )
