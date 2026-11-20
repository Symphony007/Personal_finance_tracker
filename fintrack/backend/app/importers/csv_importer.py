"""Config-driven CSV statement importer."""
from __future__ import annotations

import csv
from datetime import datetime, timezone
from decimal import Decimal
import io
import re
from typing import List, Optional

from app.importers.base import NormalizedTransaction
from app.importers.configs import BankCSVConfig, PRESET_CONFIGS


def parse_minor_units(amount_str: str) -> int:
    """
    Parse an amount string into integer minor units (paise/cents).
    Uses Decimal to avoid floating point precision errors.
    e.g. '1,250.50' -> 125050
    """
    if not amount_str or not amount_str.strip():
        return 0
    # Clean commas, currency symbols, and whitespace
    cleaned = re.sub(r"[^\d.-]", "", amount_str.strip())
    if not cleaned or cleaned == "-":
        return 0
    dec = Decimal(cleaned)
    # Multiply by 100 and quantize to integer
    return int(dec.scaleb(2).to_integral_value())


def parse_date(date_str: str, formats: List[str]) -> datetime:
    """Parse date string using allowed formats."""
    cleaned = date_str.strip()
    for fmt in formats:
        try:
            dt = datetime.strptime(cleaned, fmt)
            return dt.replace(tzinfo=timezone.utc)
        except ValueError:
            continue
    # Fallback to dateutil if available or ISO
    from dateutil import parser
    dt = parser.parse(cleaned)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt


class CSVImporter:
    """Config-driven importer for bank statement CSVs."""

    def __init__(self, config: BankCSVConfig):
        self.config = config

    def parse(self, file_content: bytes, account_id: str) -> List[NormalizedTransaction]:
        """Parse raw CSV bytes into normalized transactions."""
        # Try decoding as UTF-8, fall back to latin-1
        try:
            text = file_content.decode("utf-8-sig")
        except UnicodeDecodeError:
            text = file_content.decode("latin-1")

        lines = text.splitlines()
        if len(lines) <= self.config.skip_rows:
            return []

        # Slice after skipped rows
        content_lines = lines[self.config.skip_rows :]
        reader = csv.DictReader(content_lines, delimiter=self.config.delimiter)

        transactions: List[NormalizedTransaction] = []

        for row in reader:
            # Strip whitespace from keys and values
            clean_row = {
                (k.strip() if k else ""): (v.strip() if v else "")
                for k, v in row.items()
                if k is not None
            }

            date_val = clean_row.get(self.config.date_col, "")
            if not date_val:
                continue

            try:
                txn_dt = parse_date(date_val, self.config.date_formats)
            except Exception:
                # Skip non-date rows (e.g. footer summary or empty rows)
                continue

            narration = clean_row.get(self.config.narration_col, "").strip()
            if not narration:
                continue

            # Reference / UTR
            ref: Optional[str] = None
            if self.config.ref_col and self.config.ref_col in clean_row:
                ref = clean_row[self.config.ref_col] or None

            # If no ref in dedicated column, attempt regex extraction from narration
            if not ref and self.config.ref_regex:
                match = re.search(self.config.ref_regex, narration, re.IGNORECASE)
                if match:
                    ref = match.group(1)

            # Determine amount and direction
            debit_minor = 0
            credit_minor = 0

            if self.config.debit_col and self.config.debit_col in clean_row:
                debit_minor = parse_minor_units(clean_row[self.config.debit_col])

            if self.config.credit_col and self.config.credit_col in clean_row:
                credit_minor = parse_minor_units(clean_row[self.config.credit_col])

            if debit_minor > 0:
                direction = "debit"
                amount_minor = debit_minor
            elif credit_minor > 0:
                direction = "credit"
                amount_minor = credit_minor
            elif self.config.amount_col and self.config.amount_col in clean_row:
                raw_amt = parse_minor_units(clean_row[self.config.amount_col])
                type_indicator = clean_row.get(self.config.type_col, "").upper() if self.config.type_col else ""
                if type_indicator in ("DR", "DEBIT") or raw_amt < 0:
                    direction = "debit"
                    amount_minor = abs(raw_amt)
                else:
                    direction = "credit"
                    amount_minor = raw_amt
            else:
                # No valid amount found
                continue

            if amount_minor == 0:
                continue

            txn = NormalizedTransaction(
                account_id=account_id,
                ts=txn_dt,
                amount_minor=amount_minor,
                currency=self.config.currency,
                direction=direction,
                merchant_raw=narration,
                external_ref=ref,
                source="csv",
            )
            transactions.append(txn)

        return transactions


def get_importer_for_preset(preset_name: str) -> CSVImporter:
    """Return CSVImporter for a given preset bank name."""
    preset_key = preset_name.lower().strip()
    if preset_key not in PRESET_CONFIGS:
        raise ValueError(f"Unknown bank preset: {preset_name}. Available presets: {list(PRESET_CONFIGS.keys())}")
    return CSVImporter(PRESET_CONFIGS[preset_key])
