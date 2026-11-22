"""Tests for transaction API endpoints."""

from fastapi.testclient import TestClient


def _get_category_id(client: TestClient, name: str) -> str:
    res = client.get("/api/categories")
    for cat in res.json():
        if cat["name"].lower() == name.lower():
            return cat["id"]
    raise ValueError(f"Category {name} not found")


def test_create_and_list_transactions(client: TestClient):
    food_id = _get_category_id(client, "Food")
    salary_id = _get_category_id(client, "Salary")

    # Add expense
    res_exp = client.post(
        "/api/transactions",
        json={
            "amount": 45050,  # ₹450.50
            "type": "expense",
            "category_id": food_id,
            "date": "2026-11-15",
            "payment_method": "UPI",
            "note": "Lunch with friends",
        },
    )
    assert res_exp.status_code == 201
    exp_data = res_exp.json()
    assert exp_data["amount"] == 45050
    assert exp_data["category_name"] == "Food"
    assert exp_data["category_color_key"] == "cat-1"

    # Add income
    res_inc = client.post(
        "/api/transactions",
        json={
            "amount": 5000000,  # ₹50,000.00
            "type": "income",
            "category_id": salary_id,
            "date": "2026-11-01",
            "payment_method": "UPI",
            "note": "November Salary",
        },
    )
    assert res_inc.status_code == 201

    # List transactions for November 2026
    res_list = client.get("/api/transactions?month=2026-11")
    assert res_list.status_code == 200
    items = res_list.json()
    assert len(items) == 2
    # Verify newest first (2026-11-15 before 2026-11-01)
    assert items[0]["date"] == "2026-11-15"
    assert items[1]["date"] == "2026-11-01"


def test_transaction_validation(client: TestClient):
    food_id = _get_category_id(client, "Food")
    salary_id = _get_category_id(client, "Salary")

    # Amount <= 0 rejected
    res_zero = client.post(
        "/api/transactions",
        json={
            "amount": 0,
            "type": "expense",
            "category_id": food_id,
            "date": "2026-11-10",
            "payment_method": "Cash",
        },
    )
    assert res_zero.status_code == 422

    # Non-existent category
    res_bad_cat = client.post(
        "/api/transactions",
        json={
            "amount": 1000,
            "type": "expense",
            "category_id": "non-existent-uuid",
            "date": "2026-11-10",
            "payment_method": "Cash",
        },
    )
    assert res_bad_cat.status_code == 400

    # Type mismatch: using salary (income) for expense transaction
    res_mismatch = client.post(
        "/api/transactions",
        json={
            "amount": 1000,
            "type": "expense",
            "category_id": salary_id,
            "date": "2026-11-10",
            "payment_method": "Cash",
        },
    )
    assert res_mismatch.status_code == 400
    assert "cannot be used for expense" in res_mismatch.json()["detail"]


def test_update_and_delete_transaction(client: TestClient):
    food_id = _get_category_id(client, "Food")
    groceries_id = _get_category_id(client, "Groceries")

    # Create transaction
    create_res = client.post(
        "/api/transactions",
        json={
            "amount": 20000,
            "type": "expense",
            "category_id": food_id,
            "date": "2026-11-05",
            "payment_method": "Cash",
            "note": "Snacks",
        },
    )
    tx_id = create_res.json()["id"]

    # Update transaction
    update_res = client.put(
        f"/api/transactions/{tx_id}",
        json={
            "amount": 35000,  # updated to 350.00
            "type": "expense",
            "category_id": groceries_id,
            "date": "2026-11-06",
            "payment_method": "UPI",
            "note": "Supermarket snacks",
        },
    )
    assert update_res.status_code == 200
    updated_data = update_res.json()
    assert updated_data["amount"] == 35000
    assert updated_data["category_name"] == "Groceries"
    assert updated_data["note"] == "Supermarket snacks"
    assert updated_data["date"] == "2026-11-06"
    assert updated_data["payment_method"] == "UPI"

    # Delete transaction
    del_res = client.delete(f"/api/transactions/{tx_id}")
    assert del_res.status_code == 204

    # Verify gone from list
    list_res = client.get("/api/transactions?month=2026-11")
    assert len(list_res.json()) == 0
