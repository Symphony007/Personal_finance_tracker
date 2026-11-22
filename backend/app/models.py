"""Data schemas and models for requests and responses."""

import re
from typing import Literal
from pydantic import BaseModel, Field, field_validator

TransactionType = Literal["expense", "income"]
PaymentMethod = Literal["Cash", "UPI"]


class CategoryBase(BaseModel):
    name: str = Field(..., min_length=1, max_length=50)
    type: TransactionType
    color_key: str = Field(default="cat-1")

    @field_validator("name")
    @classmethod
    def clean_name(cls, v: str) -> str:
        trimmed = v.strip()
        if not trimmed:
            raise ValueError("Category name cannot be blank")
        return trimmed

    @field_validator("color_key")
    @classmethod
    def validate_color_key(cls, v: str) -> str:
        if not re.match(r"^cat-(?:[1-9]|10)$", v):
            raise ValueError("color_key must be in format cat-1 to cat-10")
        return v


class CategoryCreate(CategoryBase):
    pass


class CategoryResponse(CategoryBase):
    id: str
    created_at: str
    transaction_count: int = 0


class TransactionBase(BaseModel):
    amount: int = Field(..., gt=0, description="Amount in integer paise (e.g., 10000 = ₹100.00)")
    type: TransactionType
    category_id: str
    date: str = Field(..., description="Date formatted as YYYY-MM-DD")
    note: str = Field(default="", max_length=200)
    payment_method: PaymentMethod

    @field_validator("date")
    @classmethod
    def validate_date(cls, v: str) -> str:
        if not re.match(r"^\d{4}-\d{2}-\d{2}$", v):
            raise ValueError("Date must be in YYYY-MM-DD format")
        return v


class TransactionCreate(TransactionBase):
    id: str | None = None


class TransactionUpdate(TransactionBase):
    pass


class TransactionResponse(TransactionBase):
    id: str
    category_name: str
    category_color_key: str
    created_at: str
    updated_at: str


class CategoryBreakdownItem(BaseModel):
    category_id: str
    category_name: str
    color_key: str
    total: int  # in paise
    percentage: float  # 0.0 to 100.0


class MonthSummaryResponse(BaseModel):
    month: str  # YYYY-MM
    total_expense: int  # in paise
    total_income: int  # in paise
    net: int  # total_income - total_expense
    category_breakdown: list[CategoryBreakdownItem]
