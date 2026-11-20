"""Bank CSV column mapping configurations."""
from __future__ import annotations

from typing import Dict, List, Optional
from pydantic import BaseModel, Field


class BankCSVConfig(BaseModel):
    """Configuration for parsing a specific bank's CSV statement format."""
    name: str
    skip_rows: int = Field(default=0, description="Number of header/metadata rows to skip before column header")
    delimiter: str = ","
    date_col: str
    date_formats: List[str] = Field(
        default_factory=lambda: ["%Y-%m-%d", "%d/%m/%Y", "%d-%m-%Y", "%d/%m/%y", "%d-%m-%y"]
    )
    narration_col: str
    ref_col: Optional[str] = None
    debit_col: Optional[str] = None
    credit_col: Optional[str] = None
    amount_col: Optional[str] = None  # If single amount column
    type_col: Optional[str] = None    # If single amount column with 'DR'/'CR' indicator
    currency: str = "INR"
    ref_regex: Optional[str] = r"(?:UPI|UTR|REF|IMPS|NEFT)[\s/:-]*([A-Za-z0-9]{8,22})"


# Standard predefined bank configurations
PRESET_CONFIGS: Dict[str, BankCSVConfig] = {
    "generic": BankCSVConfig(
        name="Generic CSV",
        skip_rows=0,
        delimiter=",",
        date_col="Date",
        narration_col="Description",
        ref_col="Reference",
        debit_col="Debit",
        credit_col="Credit",
    ),
    "hdfc": BankCSVConfig(
        name="HDFC Bank",
        skip_rows=0,
        delimiter=",",
        date_col="Date",
        date_formats=["%d/%m/%y", "%d/%m/%Y"],
        narration_col="Narration",
        ref_col="Chq./Ref.No.",
        debit_col="Withdrawal Amt.",
        credit_col="Deposit Amt.",
    ),
    "sbi": BankCSVConfig(
        name="State Bank of India",
        skip_rows=0,
        delimiter=",",
        date_col="Txn Date",
        date_formats=["%d %b %Y", "%d/%m/%Y", "%d-%m-%Y"],
        narration_col="Description",
        ref_col="Ref No./Cheque No.",
        debit_col="Debit",
        credit_col="Credit",
    ),
    "icici": BankCSVConfig(
        name="ICICI Bank",
        skip_rows=0,
        delimiter=",",
        date_col="Transaction Date",
        date_formats=["%d/%m/%Y", "%Y-%m-%d"],
        narration_col="Transaction Remarks",
        ref_col="Cheque Number",
        debit_col="Withdrawal Amount (INR)",
        credit_col="Deposit Amount (INR)",
    ),
}
