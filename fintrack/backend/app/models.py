"""Pydantic data models for API requests and responses."""
from __future__ import annotations

from datetime import datetime
from typing import List, Literal, Optional
import uuid
from pydantic import BaseModel, Field, field_validator


AccountType = Literal["bank", "cash", "card", "wallet", "broker", "crypto"]
TransactionDirection = Literal["debit", "credit"]
RuleMatchType = Literal["exact", "contains", "regex"]


# ============================================================================
# Account Models
# ============================================================================
class AccountBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    type: AccountType
    currency: str = Field(default="INR", max_length=10)


class AccountCreate(AccountBase):
    id: str = Field(default_factory=lambda: f"acc_{uuid.uuid4().hex[:12]}", description="Client-generated ID or slug")

    @field_validator("id", mode="before")
    @classmethod
    def set_id_if_empty(cls, v: Optional[str]) -> str:
        return v if (v and str(v).strip()) else f"acc_{uuid.uuid4().hex[:12]}"


class AccountUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    type: Optional[AccountType] = None
    currency: Optional[str] = None


class AccountResponse(AccountBase):
    id: str
    created_at: str


# ============================================================================
# Category Models
# ============================================================================
class CategoryBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=100)
    parent_id: Optional[str] = None
    is_income: bool = False


class CategoryCreate(CategoryBase):
    id: str = Field(default_factory=lambda: f"cat_{uuid.uuid4().hex[:12]}")

    @field_validator("id", mode="before")
    @classmethod
    def set_id_if_empty(cls, v: Optional[str]) -> str:
        return v if (v and str(v).strip()) else f"cat_{uuid.uuid4().hex[:12]}"


class CategoryUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    parent_id: Optional[str] = None
    is_income: Optional[bool] = None


class CategoryResponse(CategoryBase):
    id: str


# ============================================================================
# Merchant Rule Models
# ============================================================================
class MerchantRuleBase(BaseModel):
    pattern: str = Field(..., min_length=1)
    match_type: RuleMatchType = "contains"
    category_id: str
    priority: int = 100


class MerchantRuleCreate(MerchantRuleBase):
    id: str = Field(default_factory=lambda: f"rule_{uuid.uuid4().hex[:12]}")

    @field_validator("id", mode="before")
    @classmethod
    def set_id_if_empty(cls, v: Optional[str]) -> str:
        return v if (v and str(v).strip()) else f"rule_{uuid.uuid4().hex[:12]}"


class MerchantRuleUpdate(BaseModel):
    pattern: Optional[str] = None
    match_type: Optional[RuleMatchType] = None
    category_id: Optional[str] = None
    priority: Optional[int] = None


class MerchantRuleResponse(MerchantRuleBase):
    id: str


# ============================================================================
# Transaction Models
# ============================================================================
class TransactionBase(BaseModel):
    account_id: str
    ts: str = Field(..., description="ISO 8601 timestamp (e.g. 2026-11-20T10:30:00Z)")
    amount_minor: int = Field(..., ge=0, description="Amount in minor units (paise/cents)")
    currency: str = "INR"
    direction: TransactionDirection
    merchant_raw: str
    merchant_norm: Optional[str] = None
    category_id: Optional[str] = None
    source: str = "manual"
    external_ref: Optional[str] = None
    is_transfer: bool = False
    notes: Optional[str] = None


class TransactionCreate(TransactionBase):
    id: str = Field(default_factory=lambda: str(uuid.uuid4()), description="Client-generated UUID")

    @field_validator("id", mode="before")
    @classmethod
    def set_uuid_if_empty(cls, v: Optional[str]) -> str:
        return v if (v and str(v).strip()) else str(uuid.uuid4())


class TransactionUpdate(BaseModel):
    category_id: Optional[str] = None
    is_transfer: Optional[bool] = None
    notes: Optional[str] = None
    merchant_norm: Optional[str] = None
    always_categorize_merchant: Optional[bool] = False


class TransactionResponse(TransactionBase):
    id: str
    merchant_norm: str
    created_at: str
    category_name: Optional[str] = None
    account_name: Optional[str] = None


# ============================================================================
# Summary & Analytics Models
# ============================================================================
class CategorySpendBreakdown(BaseModel):
    category_id: Optional[str]
    category_name: str
    total_minor: int
    count: int
    percentage: float


class PaymentTypeBreakdown(BaseModel):
    account_type: str
    total_expense_minor: int
    count: int


class DailySpendItem(BaseModel):
    day: int
    date: str
    total_minor: int


class MerchantSpendItem(BaseModel):
    merchant_norm: str
    total_minor: int
    count: int


class MonthlySummaryResponse(BaseModel):
    year: int
    month: int
    currency: str = "INR"
    total_income_minor: int
    total_expense_minor: int
    net_savings_minor: int
    savings_rate_pct: float
    transfers_total_minor: int
    prev_month_expense_minor: int = 0
    prev_month_income_minor: int = 0
    prev_month_name: str = ""
    spending_by_category: List[CategorySpendBreakdown]
    spending_by_payment_type: List[PaymentTypeBreakdown]
    daily_spending: List[DailySpendItem] = []
    top_merchants: List[MerchantSpendItem] = []
    total_transactions_count: int


class UncategorizedMerchantResponse(BaseModel):
    merchant_norm: str
    sample_raw: str
    count: int
    total_amount_minor: int
    latest_ts: str


class ImportSummaryResponse(BaseModel):
    account_id: str
    filename: str
    total_rows: int
    imported_count: int
    duplicate_count: int
    categorized_count: int
    uncategorized_count: int
    file_saved_path: str
