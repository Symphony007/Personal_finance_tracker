"""Tests for CSV statement importers."""
from pathlib import Path
from app.importers import CSVImporter, get_importer_for_preset
from app.importers.configs import BankCSVConfig


def test_generic_csv_import(sample_csv_path: Path):
    """Test parsing generic statement CSV."""
    importer = get_importer_for_preset("generic")
    content = sample_csv_path.read_bytes()

    txns = importer.parse(content, account_id="acc_cash_default")

    assert len(txns) == 10

    # 1. Salary credit
    sal = txns[0]
    assert sal.direction == "credit"
    assert sal.amount_minor == 7500000  # 75,000 INR = 7,500,000 paise
    assert sal.external_ref == "SAL20261101001"
    assert sal.id is not None  # Client UUID generated

    # 2. Swiggy debit
    swiggy = txns[1]
    assert swiggy.direction == "debit"
    assert swiggy.amount_minor == 45000  # 450.00 = 45,000 paise
    assert swiggy.external_ref == "UPI431256789012"


def test_hdfc_preset_import(hdfc_csv_path: Path):
    """Test parsing HDFC statement CSV preset."""
    importer = get_importer_for_preset("hdfc")
    content = hdfc_csv_path.read_bytes()

    txns = importer.parse(content, account_id="acc_cash_default")

    assert len(txns) == 5

    # Check credit interest
    int_txn = txns[0]
    assert int_txn.direction == "credit"
    assert int_txn.amount_minor == 12000

    # Check withdrawal
    swiggy_txn = txns[1]
    assert swiggy_txn.direction == "debit"
    assert swiggy_txn.amount_minor == 38000
    assert swiggy_txn.external_ref == "UPI123456789012"


def test_single_amount_col_with_dr_cr():
    """Test custom bank config with single signed or DR/CR amount column."""
    csv_data = """Date;Narration;Amount;Type;Ref
2026-11-01;Salary;50000;CR;REF1
2026-11-02;Coffee;150;DR;REF2
""".encode("utf-8")

    config = BankCSVConfig(
        name="Custom Bank",
        delimiter=";",
        date_col="Date",
        narration_col="Narration",
        amount_col="Amount",
        type_col="Type",
        ref_col="Ref",
    )

    importer = CSVImporter(config)
    txns = importer.parse(csv_data, account_id="acc_cash_default")

    assert len(txns) == 2
    assert txns[0].direction == "credit"
    assert txns[0].amount_minor == 5000000
    assert txns[1].direction == "debit"
    assert txns[1].amount_minor == 15000
