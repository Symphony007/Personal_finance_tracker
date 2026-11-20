"""API routes for monthly summary and spending analysis."""
from typing import List, Optional
from fastapi import APIRouter, Query

from app.db import get_db
from app.models import (
    CategorySpendBreakdown,
    MonthlySummaryResponse,
    PaymentTypeBreakdown,
)

router = APIRouter(prefix="/summary", tags=["Summary"])


@router.get("/monthly", response_model=MonthlySummaryResponse)
def get_monthly_summary(
    year: int = Query(..., ge=2000, le=2100),
    month: int = Query(..., ge=1, le=12),
    account_id: Optional[str] = None,
) -> MonthlySummaryResponse:
    """
    Generate monthly financial summary:
    - Total income, total spending (excluding transfers)
    - Net savings and savings rate percentage
    - Total transfers tracked separately
    - Spending broken down by category
    - Spending split by payment method (cash vs bank/card/wallet)
    """
    month_prefix = f"{year:04d}-{month:02d}"

    with get_db() as conn:
        # Base filter params
        params: List[object] = [f"{month_prefix}%"]
        account_clause = ""
        if account_id:
            account_clause = " AND t.account_id = ?"
            params.append(account_id)

        # 1. Total Income (Credits that are not transfers)
        income_query = f"""
            SELECT COALESCE(SUM(amount_minor), 0) as total_income
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'credit' AND t.is_transfer = 0
            {account_clause}
        """
        income_row = conn.execute(income_query, params).fetchone()
        total_income = income_row["total_income"] if income_row else 0

        # 2. Total Expense (Debits that are not transfers)
        expense_query = f"""
            SELECT COALESCE(SUM(amount_minor), 0) as total_expense
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 0
            {account_clause}
        """
        expense_row = conn.execute(expense_query, params).fetchone()
        total_expense = expense_row["total_expense"] if expense_row else 0

        # 3. Total Transfers (Debits flagged as transfer)
        transfer_query = f"""
            SELECT COALESCE(SUM(amount_minor), 0) as total_transfers
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 1
            {account_clause}
        """
        transfer_row = conn.execute(transfer_query, params).fetchone()
        total_transfers = transfer_row["total_transfers"] if transfer_row else 0

        # 4. Total count of transactions
        count_query = f"""
            SELECT COUNT(*) as txn_count
            FROM transactions t
            WHERE t.ts LIKE ?
            {account_clause}
        """
        count_row = conn.execute(count_query, params).fetchone()
        total_count = count_row["txn_count"] if count_row else 0

        # 5. Spending by category (non-transfer debits)
        cat_query = f"""
            SELECT
                t.category_id,
                COALESCE(c.name, 'Uncategorized') as category_name,
                SUM(t.amount_minor) as cat_total,
                COUNT(*) as cat_count
            FROM transactions t
            LEFT JOIN categories c ON t.category_id = c.id
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 0
            {account_clause}
            GROUP BY t.category_id, c.name
            ORDER BY cat_total DESC
        """
        cat_rows = conn.execute(cat_query, params).fetchall()
        spending_by_cat: List[CategorySpendBreakdown] = []
        for r in cat_rows:
            cat_tot = r["cat_total"]
            pct = round((cat_tot / total_expense * 100), 2) if total_expense > 0 else 0.0
            spending_by_cat.append(
                CategorySpendBreakdown(
                    category_id=r["category_id"],
                    category_name=r["category_name"],
                    total_minor=cat_tot,
                    count=r["cat_count"],
                    percentage=pct,
                )
            )

        # 6. Spending by payment account type (non-transfer debits)
        pay_query = f"""
            SELECT
                COALESCE(a.type, 'unknown') as account_type,
                SUM(t.amount_minor) as type_total,
                COUNT(*) as type_count
            FROM transactions t
            LEFT JOIN accounts a ON t.account_id = a.id
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 0
            {account_clause}
            GROUP BY a.type
            ORDER BY type_total DESC
        """
        pay_rows = conn.execute(pay_query, params).fetchall()
        spending_by_pay: List[PaymentTypeBreakdown] = [
            PaymentTypeBreakdown(
                account_type=r["account_type"],
                total_expense_minor=r["type_total"],
                count=r["type_count"],
            )
            for r in pay_rows
        ]

        net_savings = total_income - total_expense
        savings_rate = round((net_savings / total_income * 100), 2) if total_income > 0 else 0.0

        return MonthlySummaryResponse(
            year=year,
            month=month,
            currency="INR",
            total_income_minor=total_income,
            total_expense_minor=total_expense,
            net_savings_minor=net_savings,
            savings_rate_pct=savings_rate,
            transfers_total_minor=total_transfers,
            spending_by_category=spending_by_cat,
            spending_by_payment_type=spending_by_pay,
            total_transactions_count=total_count,
        )
