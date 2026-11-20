"""Tests for monetary values and minor units parsing (Core Design Rule 1)."""
from app.importers.csv_importer import parse_minor_units


def test_parse_minor_units_standard():
    assert parse_minor_units("100.00") == 10000
    assert parse_minor_units("0.50") == 50
    assert parse_minor_units("0.05") == 5
    assert parse_minor_units("1250.75") == 125075


def test_parse_minor_units_with_commas_and_spaces():
    assert parse_minor_units(" 1,250.50 ") == 125050
    assert parse_minor_units("10,00,000.00") == 100000000
    assert parse_minor_units("₹ 450.00") == 45000


def test_parse_minor_units_zero_and_empty():
    assert parse_minor_units("") == 0
    assert parse_minor_units("  ") == 0
    assert parse_minor_units("-") == 0
    assert parse_minor_units("0.00") == 0


def test_precision_no_float_drift():
    # Common float drift: 0.10 + 0.20 != 0.30 in float arithmetic
    # Minor units (paise) are exact integers: 10 + 20 == 30
    p1 = parse_minor_units("0.10")  # 10
    p2 = parse_minor_units("0.20")  # 20
    assert p1 + p2 == 30
    assert p1 + p2 == parse_minor_units("0.30")
