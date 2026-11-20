"""Data processing pipeline: normalize, categorize, flag transfers, and deduplicate."""
from __future__ import annotations

from datetime import datetime, timezone
import difflib
import re
import sqlite3
from typing import Dict, List, Optional, Sequence, Tuple

from app.config import DEDUPE_WINDOW_DAYS, FUZZY_MERCHANT_THRESHOLD
from app.importers.base import NormalizedTransaction


def normalize_merchant(raw: str) -> str:
    """
    Clean and extract normalized merchant / payee name from messy bank narrations.
    Handles UPI strings, POS transactions, NEFT/IMPS prefixes.
    """
    if not raw or not raw.strip():
        return "UNKNOWN"

    text = raw.strip().upper()

    # 1. UPI patterns: UPI/CR/123456/MERCHANT/BANK/... or UPI-MERCHANT-id@bank
    upi_slash = re.search(r"UPI/(?:CR|DR)/[0-9]+/([^/]+)", text)
    if upi_slash:
        cand = upi_slash.group(1).strip()
        if cand:
            return _clean_merchant_token(cand)

    upi_hyphen = re.search(r"UPI-([^-/]+)-", text)
    if upi_hyphen:
        cand = upi_hyphen.group(1).strip()
        if cand:
            return _clean_merchant_token(cand)

    # 2. POS patterns: POS XXXXXX MERCHANT NAME LOCATION
    pos_match = re.search(r"POS\s+(?:[0-9X*]+\s+)?([A-Z0-9\s&.-]+?)(?:\s+(?:MUMBAI|PUNE|BANGALORE|DELHI|HYDERABAD|KOLKATA|IN|IND))?$", text)
    if pos_match:
        cand = pos_match.group(1).strip()
        if len(cand) > 2:
            return _clean_merchant_token(cand)

    # 3. NEFT / IMPS patterns: NEFT DR-BANKCODE-MERCHANT...
    trf_match = re.search(r"(?:NEFT|IMPS|RTGS|ACH|NACH)\s*(?:DR|CR)?[-/:\s]*[A-Z0-9]*[-/:\s]*([A-Z0-9\s&.-]+)", text)
    if trf_match:
        cand = trf_match.group(1).strip()
        if len(cand) > 2:
            return _clean_merchant_token(cand)

    # Fallback cleanup
    return _clean_merchant_token(text)


def _clean_merchant_token(token: str) -> str:
    """Strip common boilerplate prefixes/suffixes and noise."""
    # Remove trailing account numbers, reference numbers or dates
    cleaned = re.sub(r"\b\d{8,}\b", "", token)
    cleaned = re.sub(r"[@/].*$", "", cleaned)  # remove VPA suffix like @okhdfcbank
    cleaned = re.sub(r"[^\w\s&.-]", " ", cleaned)
    cleaned = re.sub(r"\s+", " ", cleaned).strip()
    return cleaned if cleaned else token.strip()


def check_is_transfer(merchant_raw: str, category_id: Optional[str]) -> bool:
    """
    Check if a transaction is a self-transfer, CC payment, or investment transfer.
    Transfers are excluded from personal spending calculations.
    """
    # Category checks
    transfer_categories = {
        "cat_transfers",
        "cat_cc_bill",
        "cat_self_transfer",
        "cat_investment_funding",
        "cat_bank_charges",
    }
    if category_id in transfer_categories:
        return True

    # Keyword checks on raw description
    text = merchant_raw.upper()
    transfer_keywords = [
        "CREDIT CARD",
        "CC PAYMENT",
        "CC BILL",
        "SELF TRANSFER",
        "OWN ACC",
        "FUNDS TRF",
        "TRANSFER TO",
        "TRANSFER FROM",
        "ZERODHA",
        "GROWW",
        "INDMONEY",
        "MUTUAL FUND",
        "SIP PURCHASE",
    ]
    return any(kw in text for kw in transfer_keywords)


def categorize_merchant(merchant_norm: str, rules: Sequence[dict | sqlite3.Row]) -> Optional[str]:
    """
    Match normalized merchant against ordered rules list.
    Rules must be ordered by priority ASC.
    """
    merchant_upper = merchant_norm.upper()

    for rule in rules:
        pattern = rule["pattern"].upper()
        match_type = rule["match_type"].lower()
        category_id = rule["category_id"]

        if match_type == "exact":
            if merchant_upper == pattern:
                return category_id
        elif match_type == "contains":
            if pattern in merchant_upper:
                return category_id
        elif match_type == "regex":
            try:
                if re.search(pattern, merchant_upper, re.IGNORECASE):
                    return category_id
            except re.error:
                continue

    return None


def calculate_similarity(a: str, b: str) -> float:
    """Calculate string similarity ratio between 0.0 and 1.0."""
    return difflib.SequenceMatcher(None, a.upper(), b.upper()).ratio()


def deduplicate_transactions(
    candidates: Sequence[NormalizedTransaction],
    existing_records: Sequence[dict | sqlite3.Row],
    window_days: int = DEDUPE_WINDOW_DAYS,
    fuzzy_threshold: float = FUZZY_MERCHANT_THRESHOLD,
) -> Tuple[List[NormalizedTransaction], List[Tuple[NormalizedTransaction, str]]]:
    """
    Separate candidates into unique vs duplicate transactions.
    
    Rules (Phase 2):
    1. Rows within the same import file are NEVER matched against each other;
       only against records that existed before the import started.
    2. Each existing record can be matched by at most one incoming row (one-to-one).
    3. Matching priority:
       - External ref (UTR/cheque) first
       - Fallback to (account, amount, direction, date within window_days, fuzzy merchant >= threshold)
    
    Returns:
        (unique_candidates, list_of_(duplicate_candidate, duplicate_reason))
    """
    # Track existing record IDs that have already been matched to an incoming row (1-to-1)
    matched_existing_ids: set[str] = set()

    # Pre-parse existing records
    parsed_existing: List[dict] = []
    for r in existing_records:
        rec = dict(r)
        rec_dt = datetime.fromisoformat(rec["ts"].replace("Z", "+00:00"))
        rec["_dt"] = rec_dt
        parsed_existing.append(rec)

    unique: List[NormalizedTransaction] = []
    duplicates: List[Tuple[NormalizedTransaction, str]] = []

    for txn in candidates:
        is_dup = False
        dup_reason = ""

        # Step 1: External ref matching (UTR / Reference number) against unmatched existing records
        if txn.external_ref and txn.external_ref.strip():
            target_ref = txn.external_ref.strip()
            for rec in parsed_existing:
                if rec["id"] in matched_existing_ids:
                    continue
                if rec["account_id"] == txn.account_id and rec.get("external_ref"):
                    if rec["external_ref"].strip() == target_ref:
                        is_dup = True
                        dup_reason = f"Duplicate external_ref '{txn.external_ref}' in DB (id={rec['id']})"
                        matched_existing_ids.add(rec["id"])
                        break

        # Step 2: Fallback matching (account, amount, direction, date window, fuzzy merchant)
        if not is_dup:
            for rec in parsed_existing:
                if rec["id"] in matched_existing_ids:
                    continue

                # If both have different non-empty external references, they are distinct
                if (
                    txn.external_ref
                    and txn.external_ref.strip()
                    and rec.get("external_ref")
                    and rec["external_ref"].strip()
                    and txn.external_ref.strip() != rec["external_ref"].strip()
                ):
                    continue

                if rec["account_id"] == txn.account_id and rec["amount_minor"] == txn.amount_minor and rec["direction"] == txn.direction:
                    diff_seconds = abs((txn.ts - rec["_dt"]).total_seconds())
                    if diff_seconds <= window_days * 86400:
                        sim = calculate_similarity(txn.merchant_norm or "", rec.get("merchant_norm", ""))
                        if sim >= fuzzy_threshold:
                            is_dup = True
                            dup_reason = (
                                f"Fuzzy match with DB (id={rec['id']}, amount={rec['amount_minor']}, "
                                f"similarity={sim:.2f}, days_diff={diff_seconds/86400:.1f})"
                            )
                            matched_existing_ids.add(rec["id"])
                            break

        if is_dup:
            duplicates.append((txn, dup_reason))
        else:
            unique.append(txn)

    return unique, duplicates


def process_transactions_pipeline(
    raw_txns: Sequence[NormalizedTransaction],
    conn: sqlite3.Connection,
) -> Tuple[List[NormalizedTransaction], List[Tuple[NormalizedTransaction, str]]]:
    """
    Run full pipeline on parsed transactions:
    1. Normalize merchant name
    2. Categorize via merchant rules
    3. Detect / flag transfers
    4. Deduplicate against existing DB records
    """
    # Fetch active rules ordered by priority
    rules_cursor = conn.execute(
        "SELECT id, pattern, match_type, category_id, priority FROM merchant_rules ORDER BY priority ASC, id ASC"
    )
    rules = [dict(r) for r in rules_cursor.fetchall()]

    # Normalize, categorize, flag transfers
    for txn in raw_txns:
        txn.merchant_norm = normalize_merchant(txn.merchant_raw)
        txn.category_id = categorize_merchant(txn.merchant_norm, rules)
        txn.is_transfer = check_is_transfer(txn.merchant_raw, txn.category_id)

    # Fetch existing transactions for dedupe
    existing_cursor = conn.execute(
        "SELECT id, account_id, ts, amount_minor, direction, merchant_norm, external_ref FROM transactions"
    )
    existing_records = existing_cursor.fetchall()

    unique_txns, duplicates = deduplicate_transactions(raw_txns, existing_records)
    return unique_txns, duplicates
