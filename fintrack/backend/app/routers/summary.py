"""API routes for monthly summary and spending analysis."""
import calendar
from datetime import datetime
from typing import Dict, List, Optional
from fastapi import APIRouter, Query

from app.db import get_db
from app.models import (
    CategorySpendBreakdown,
    DailySpendItem,
    MerchantSpendItem,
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
    - Comparison with previous month
    - Daily spending distribution for the month
    - Top 8 merchants by spend (transfers excluded)
    - Spending broken down by category & payment method
    """
    month_prefix = f"{year:04d}-{month:02d}"

    # Calculate previous month year & month
    if month == 1:
        prev_year = year - 1
        prev_month = 12
    else:
        prev_year = year
        prev_month = month - 1
    prev_month_prefix = f"{prev_year:04d}-{prev_month:02d}"
    prev_month_name = calendar.month_name[prev_month]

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

        # 5. Previous month figures
        prev_params: List[object] = [f"{prev_month_prefix}%"]
        if account_id:
            prev_params.append(account_id)

        prev_income_row = conn.execute(
            f"""
            SELECT COALESCE(SUM(amount_minor), 0) as total_income
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'credit' AND t.is_transfer = 0
            {account_clause}
            """,
            prev_params,
        ).fetchone()
        prev_income = prev_income_row["total_income"] if prev_income_row else 0

        prev_expense_row = conn.execute(
            f"""
            SELECT COALESCE(SUM(amount_minor), 0) as total_expense
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 0
            {account_clause}
            """,
            prev_params,
        ).fetchone()
        prev_expense = prev_expense_row["total_expense"] if prev_expense_row else 0

        # 6. Spending by category (non-transfer debits)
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

        # 7. Spending by payment account type (non-transfer debits)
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

        # 8. Daily spending distribution for the month
        daily_query = f"""
            SELECT
                substr(t.ts, 1, 10) as txn_date,
                SUM(t.amount_minor) as day_total
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 0
            {account_clause}
            GROUP BY substr(t.ts, 1, 10)
        """
        daily_rows = conn.execute(daily_query, params).fetchall()
        daily_map: Dict[str, int] = {r["txn_date"]: r["day_total"] for r in daily_rows}

        _, num_days = calendar.monthrange(year, month)
        daily_spending: List[DailySpendItem] = []
        for day in range(1, num_days + 1):
            date_str = f"{year:04d}-{month:02d}-{day:02d}"
            daily_spending.append(
                DailySpendItem(
                    day=day,
                    date=date_str,
                    total_minor=daily_map.get(date_str, 0),
                )
            )

        # 9. Top 8 merchants by spend (transfers excluded)
        merchant_query = f"""
            SELECT
                t.merchant_norm,
                SUM(t.amount_minor) as m_total,
                COUNT(*) as m_count
            FROM transactions t
            WHERE t.ts LIKE ? AND t.direction = 'debit' AND t.is_transfer = 0
            {account_clause}
            GROUP BY t.merchant_norm
            ORDER BY m_total DESC
            LIMIT 8
        """
        merchant_rows = conn.execute(merchant_query, params).fetchall()
        top_merchants: List[MerchantSpendItem] = [
            MerchantSpendItem(
                merchant_norm=r["merchant_norm"],
                total_minor=r["m_total"],
                count=r["m_count"],
            )
            for r in merchant_rows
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
            prev_month_expense_minor=prev_expense,
            prev_month_income_minor=prev_income,
            prev_month_name=prev_month_name,
            spending_by_category=spending_by_cat,
            spending_by_payment_type=spending_by_pay,
            daily_spending=daily_spending,
            top_merchants=top_merchants,
            total_transactions_count=total_count,
        )
