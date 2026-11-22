"""Tests for category API endpoints."""

from fastapi.testclient import TestClient


def test_seed_categories(client: TestClient):
    """Verify that default categories are seeded properly."""
    res = client.get("/api/categories")
    assert res.status_code == 200
    cats = res.json()
    names = {c["name"] for c in cats}
    # Expected expense categories
    assert "Food" in names
    assert "Groceries" in names
    assert "Transport" in names
    assert "Bills" in names
    assert "Rent" in names
    assert "Shopping" in names
    assert "Health" in names
    assert "Entertainment" in names
    assert "Other" in names
    # Expected income categories
    assert "Salary" in names
    assert "Other income" in names


def test_create_category(client: TestClient):
    """Test creating a new valid category and rejecting duplicates."""
    payload = {"name": "Freelance", "type": "income", "color_key": "cat-3"}
    res = client.post("/api/categories", json=payload)
    assert res.status_code == 201
    data = res.json()
    assert data["name"] == "Freelance"
    assert data["type"] == "income"
    assert data["color_key"] == "cat-3"
    assert data["transaction_count"] == 0

    # Duplicate should fail
    res_dup = client.post("/api/categories", json=payload)
    assert res_dup.status_code == 400
    assert "already exists" in res_dup.json()["detail"]


def test_delete_category_rule(client: TestClient):
    """A category with no transactions can be deleted, but one with transactions cannot."""
    # Create a fresh category
    res_cat = client.post(
        "/api/categories",
        json={"name": "Investment", "type": "income", "color_key": "cat-4"},
    )
    cat_id = res_cat.json()["id"]

    # Delete without transactions: should succeed
    res_del = client.delete(f"/api/categories/{cat_id}")
    assert res_del.status_code == 204

    # Now create another category and link a transaction
    res_cat2 = client.post(
        "/api/categories",
        json={"name": "Gym", "type": "expense", "color_key": "cat-5"},
    )
    cat2_id = res_cat2.json()["id"]

    tx_res = client.post(
        "/api/transactions",
        json={
            "amount": 250000,  # 2500.00
            "type": "expense",
            "category_id": cat2_id,
            "date": "2026-11-01",
            "payment_method": "UPI",
            "note": "Gym membership",
        },
    )
    assert tx_res.status_code == 201

    # Attempting to delete category that has transactions must fail with 400
    res_del_fail = client.delete(f"/api/categories/{cat2_id}")
    assert res_del_fail.status_code == 400
    assert "Cannot delete category" in res_del_fail.json()["detail"]
