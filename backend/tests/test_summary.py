"""Tests for monthly summary and expense breakdown."""

from fastapi.testclient import TestClient


def _get_category_id(client: TestClient, name: str) -> str:
    res = client.get("/api/categories")
    for cat in res.json():
        if cat["name"].lower() == name.lower():
            return cat["id"]
    raise ValueError(f"Category {name} not found")


def test_empty_month_summary(client: TestClient):
    """Empty month returns 0 for totals and an empty category breakdown."""
    res = client.get("/api/summary?month=2026-01")
    assert res.status_code == 200
    data = res.json()
    assert data["month"] == "2026-01"
    assert data["total_expense"] == 0
    assert data["total_income"] == 0
    assert data["net"] == 0
    assert data["category_breakdown"] == []


def test_month_summary_calculations(client: TestClient):
    food_id = _get_category_id(client, "Food")
    rent_id = _get_category_id(client, "Rent")
    salary_id = _get_category_id(client, "Salary")

    # Add transactions in 2026-11
    # Food: 20000 paise (₹200)
    client.post(
        "/api/transactions",
        json={
            "amount": 20000,
            "type": "expense",
            "category_id": food_id,
            "date": "2026-11-05",
            "payment_method": "UPI",
        },
    )
    # Rent: 80000 paise (₹800)
    client.post(
        "/api/transactions",
        json={
            "amount": 80000,
            "type": "expense",
            "category_id": rent_id,
            "date": "2026-11-01",
            "payment_method": "UPI",
        },
    )
    # Salary: 150000 paise (₹1500)
    client.post(
        "/api/transactions",
        json={
            "amount": 150000,
            "type": "income",
            "category_id": salary_id,
            "date": "2026-11-01",
            "payment_method": "UPI",
        },
    )

    # Another transaction in 2026-12 (must NOT be included in 2026-11)
    client.post(
        "/api/transactions",
        json={
            "amount": 99999,
            "type": "expense",
            "category_id": food_id,
            "date": "2026-12-01",
            "payment_method": "Cash",
        },
    )

    res = client.get("/api/summary?month=2026-11")
    assert res.status_code == 200
    data = res.json()

    assert data["total_expense"] == 100000  # ₹1000.00
    assert data["total_income"] == 150000   # ₹1500.00
    assert data["net"] == 50000             # ₹500.00

    breakdown = data["category_breakdown"]
    assert len(breakdown) == 2
    # Rent is 80%, Food is 20%
    assert breakdown[0]["category_name"] == "Rent"
    assert breakdown[0]["total"] == 80000
    assert breakdown[0]["percentage"] == 80.0

    assert breakdown[1]["category_name"] == "Food"
    assert breakdown[1]["total"] == 20000
    assert breakdown[1]["percentage"] == 20.0
