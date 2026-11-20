"""Tests for pipeline stages: normalization, categorization, transfer detection, and dedupe."""
from datetime import datetime, timezone
import pytest

from app.importers.base import NormalizedTransaction
from app.pipeline import (
    categorize_merchant,
    check_is_transfer,
    deduplicate_transactions,
    normalize_merchant,
)


def test_merchant_normalization():
    # UPI standard
    assert normalize_merchant("UPI/CR/431256789012/SWIGGY/HDFC/paytm-123") == "SWIGGY"
    assert normalize_merchant("UPI-ZOMATO-order12345") == "ZOMATO"

    # POS
    assert normalize_merchant("POS 412345XXXXXX1234 DMART BANER PUNE") == "DMART BANER"

    # NEFT / IMPS
    assert "ZERODHA" in normalize_merchant("NEFT DR-HDFCN0001234-ZERODHA BROKING LTD")

    # Empty fallback
    assert normalize_merchant("") == "UNKNOWN"


def test_rule_categorization():
    rules = [
        {"pattern": "SWIGGY", "match_type": "contains", "category_id": "cat_food_delivery"},
        {"pattern": "^UBER.*", "match_type": "regex", "category_id": "cat_cabs"},
        {"pattern": "DMART", "match_type": "exact", "category_id": "cat_groceries"},
    ]

    assert categorize_merchant("SWIGGY BANGALORE", rules) == "cat_food_delivery"
    assert categorize_merchant("UBER RIDE 123", rules) == "cat_cabs"
    assert categorize_merchant("DMART", rules) == "cat_groceries"
    assert categorize_merchant("DMART SUPERMARKET", rules) is None  # exact match fails
    assert categorize_merchant("UNKNOWN SHOP", rules) is None


def test_transfer_detection():
    # Via transfer category
    assert check_is_transfer("Some narration", "cat_cc_bill") is True
    assert check_is_transfer("Some narration", "cat_food") is False

    # Via keywords in narration
    assert check_is_transfer("NEFT DR-HDFCN0001234-CREDIT CARD BILL PAYMENT", None) is True
    assert check_is_transfer("FUNDS TRF TO OWN ACC 12345678", None) is True
    assert check_is_transfer("TRANSFER TO ZERODHA BROKING LTD", None) is True
    assert check_is_transfer("UPI PAYMENT TO CHAI TAPRI", None) is False


def test_deduplication_by_external_ref():
    """Matching external_ref takes precedence and flags duplicate."""
    existing = [
        {
            "id": "txn_exist_1",
            "account_id": "acc_1",
            "ts": "2026-11-05T10:00:00+00:00",
            "amount_minor": 45000,
            "direction": "debit",
            "merchant_norm": "SWIGGY",
            "external_ref": "UPI_REF_12345",
        }
    ]

    candidate_dup = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 5, 12, 0, tzinfo=timezone.utc),
        amount_minor=45000,
        direction="debit",
        merchant_raw="SWIGGY FOOD",
        merchant_norm="SWIGGY",
        external_ref="UPI_REF_12345",
    )

    candidate_diff_ref = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 5, 12, 0, tzinfo=timezone.utc),
        amount_minor=45000,
        direction="debit",
        merchant_raw="SWIGGY FOOD",
        merchant_norm="SWIGGY",
        external_ref="UPI_REF_DIFFERENT",
    )

    unique, dups = deduplicate_transactions([candidate_dup, candidate_diff_ref], existing)

    assert len(unique) == 1
    assert unique[0].external_ref == "UPI_REF_DIFFERENT"
    assert len(dups) == 1
    assert dups[0][0].external_ref == "UPI_REF_12345"


def test_deduplication_fallback_window_and_fuzzy():
    """Fallback dedupe: same account, amount, direction, within window days, fuzzy merchant match."""
    existing = [
        {
            "id": "txn_exist_2",
            "account_id": "acc_1",
            "ts": "2026-11-05T10:00:00+00:00",
            "amount_minor": 125000,
            "direction": "debit",
            "merchant_norm": "DMART SUPERMARKET",
            "external_ref": None,
        }
    ]

    # Duplicate: within 1 day, fuzzy name matches > 0.85
    candidate_fuzzy_dup = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 6, 10, 0, tzinfo=timezone.utc),  # 1 day later
        amount_minor=125000,
        direction="debit",
        merchant_raw="DMART SUPERMARKET BANER",
        merchant_norm="DMART SUPERMARKET",
        external_ref=None,
    )

    # Unique: different amount
    candidate_diff_amt = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 6, 10, 0, tzinfo=timezone.utc),
        amount_minor=150000,
        direction="debit",
        merchant_raw="DMART SUPERMARKET",
        merchant_norm="DMART SUPERMARKET",
        external_ref=None,
    )

    # Unique: outside window (5 days later)
    candidate_diff_date = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 15, 10, 0, tzinfo=timezone.utc),
        amount_minor=125000,
        direction="debit",
        merchant_raw="DMART SUPERMARKET",
        merchant_norm="DMART SUPERMARKET",
        external_ref=None,
    )

    unique, dups = deduplicate_transactions(
        [candidate_fuzzy_dup, candidate_diff_amt, candidate_diff_date],
        existing,
        window_days=2,
    )

    assert len(unique) == 2
    assert len(dups) == 1
    assert dups[0][0].amount_minor == 125000


def test_deduplication_two_identical_rows_without_reference_kept():
    """
    Acceptance Criterion (Phase 2):
    Rows within the same import file are never matched against each other;
    two identical rows (same account, amount, merchant, date, no reference number) in one file are both kept.
    """
    existing = []  # No prior DB records

    row1 = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 10, 10, 0, tzinfo=timezone.utc),
        amount_minor=2000,  # ₹20 chai
        direction="debit",
        merchant_raw="LOCAL CHAI TAPRI",
        merchant_norm="CHAI TAPRI",
        external_ref=None,
    )
    row2 = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 10, 10, 0, tzinfo=timezone.utc),
        amount_minor=2000,  # Another ₹20 chai on same day
        direction="debit",
        merchant_raw="LOCAL CHAI TAPRI",
        merchant_norm="CHAI TAPRI",
        external_ref=None,
    )

    unique, duplicates = deduplicate_transactions([row1, row2], existing)
    assert len(unique) == 2
    assert len(duplicates) == 0


def test_deduplication_one_to_one_matching():
    """
    Each existing record can be matched by at most one incoming row (one-to-one).
    If DB has 1 matching record, only ONE incoming identical row is flagged duplicate;
    the second row is preserved.
    """
    existing = [
        {
            "id": "existing_chai_1",
            "account_id": "acc_1",
            "ts": "2026-11-10T10:00:00+00:00",
            "amount_minor": 2000,
            "direction": "debit",
            "merchant_norm": "CHAI TAPRI",
            "external_ref": None,
        }
    ]
    row1 = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 10, 10, 0, tzinfo=timezone.utc),
        amount_minor=2000,
        direction="debit",
        merchant_raw="LOCAL CHAI TAPRI",
        merchant_norm="CHAI TAPRI",
        external_ref=None,
    )
    row2 = NormalizedTransaction(
        account_id="acc_1",
        ts=datetime(2026, 11, 10, 10, 0, tzinfo=timezone.utc),
        amount_minor=2000,
        direction="debit",
        merchant_raw="LOCAL CHAI TAPRI",
        merchant_norm="CHAI TAPRI",
        external_ref=None,
    )
    unique, duplicates = deduplicate_transactions([row1, row2], existing)
    assert len(unique) == 1
    assert len(duplicates) == 1
