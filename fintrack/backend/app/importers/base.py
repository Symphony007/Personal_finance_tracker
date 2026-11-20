"""Base importer interface and normalized transaction definition."""
from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime
from typing import Optional, Protocol
import uuid


@dataclass
class NormalizedTransaction:
    """Normalized representation of a transaction parsed from any statement source."""
    account_id: str
    ts: datetime
    amount_minor: int
    direction: str  # 'debit' or 'credit'
    merchant_raw: str
    currency: str = "INR"
    id: Optional[str] = None
    merchant_norm: Optional[str] = None
    external_ref: Optional[str] = None
    category_id: Optional[str] = None
    is_transfer: bool = False
    source: str = "csv"
    notes: Optional[str] = None

    def __post_init__(self) -> None:
        if not self.id:
            self.id = str(uuid.uuid4())
        if self.merchant_norm is None:
            self.merchant_norm = self.merchant_raw.strip()


class StatementImporter(Protocol):
    """Protocol for statement importers."""
    def parse(self, file_content: bytes, account_id: str) -> list[NormalizedTransaction]:
        """Parse raw statement bytes into a list of NormalizedTransaction objects."""
        ...
