"""Integration tests for all REST API endpoints and Phase 1 acceptance criteria."""
from pathlib import Path
from fastapi.testclient import TestClient


def test_health_check(client: TestClient):
    response = client.get("/api/health")
    assert response.status_code == 200
    assert response.json()["status"] == "ok"


def test_manual_cash_transaction_and_monthly_summary(client: TestClient):
    """
    Acceptance Criterion:
    I can add a manual cash transaction via the API and see it in a monthly summary.
    """
    # 1. Add a manual cash transaction (e.g. Chai / snacks for 50 INR = 5000 paise)
    cash_txn_payload = {
        "account_id": "acc_cash_default",
        "ts": "2026-11-15T15:30:00Z",
        "amount_minor": 5000,
        "currency": "INR",
        "direction": "debit",
        "merchant_raw": "Chai and Samosa Tapri",
        "notes": "Evening snack with friends",
    }
    create_resp = client.post("/api/transactions", json=cash_txn_payload)
    assert create_resp.status_code == 201
    created_data = create_resp.json()
    assert created_data["id"] is not None
    assert created_data["amount_minor"] == 5000
    assert created_data["direction"] == "debit"

    # 2. Add an income transaction for November 2026 (e.g. Freelance stipend 20,000 INR = 2,000,000 paise)
    income_payload = {
        "account_id": "acc_cash_default",
        "ts": "2026-11-01T10:00:00Z",
        "amount_minor": 2000000,
        "currency": "INR",
        "direction": "credit",
        "merchant_raw": "Freelance Web Project Stipend",
        "category_id": "cat_freelance",
    }
    client.post("/api/transactions", json=income_payload)

    # 3. Request monthly summary for November 2026
    summary_resp = client.get("/api/summary/monthly?year=2026&month=11")
    assert summary_resp.status_code == 200
    summary = summary_resp.json()

    assert summary["year"] == 2026
    assert summary["month"] == 11
    assert summary["total_income_minor"] == 2000000
    assert summary["total_expense_minor"] == 5000
    assert summary["net_savings_minor"] == 2000000 - 5000
    assert summary["savings_rate_pct"] > 99.0

    # Verify spending by payment type shows cash
    cash_type = next((p for p in summary["spending_by_payment_type"] if p["account_type"] == "cash"), None)
    assert cash_type is not None
    assert cash_type["total_expense_minor"] == 5000


def test_csv_import_and_idempotency(client: TestClient, sample_csv_path: Path):
    """
    Acceptance Criteria:
    - Importing sample CSV creates normalized transactions.
    - Importing it a second time creates no duplicates (idempotent).
    - Known merchants are auto-categorized by rules; unknown ones are left uncategorized.
    - Transfers are flagged and excluded from spending totals.
    """
    # 1. Create a bank account to receive imports
    bank_account_payload = {
        "id": "acc_hdfc_salary",
        "name": "HDFC Salary Account",
        "type": "bank",
        "currency": "INR",
    }
    acct_resp = client.post("/api/accounts", json=bank_account_payload)
    assert acct_resp.status_code == 201

    # 2. First Import
    with open(sample_csv_path, "rb") as f:
        files = {"file": ("sample_statement.csv", f, "text/csv")}
        data = {"account_id": "acc_hdfc_salary", "bank_preset": "generic"}
        import_resp_1 = client.post("/api/imports/csv", files=files, data=data)

    assert import_resp_1.status_code == 200
    res1 = import_resp_1.json()
    assert res1["total_rows"] == 10
    assert res1["imported_count"] == 10
    assert res1["duplicate_count"] == 0
    assert res1["categorized_count"] > 0
    assert res1["uncategorized_count"] > 0

    # 3. Second Import with the exact same file -> must be idempotent!
    with open(sample_csv_path, "rb") as f:
        files = {"file": ("sample_statement.csv", f, "text/csv")}
        data = {"account_id": "acc_hdfc_salary", "bank_preset": "generic"}
        import_resp_2 = client.post("/api/imports/csv", files=files, data=data)

    assert import_resp_2.status_code == 200
    res2 = import_resp_2.json()
    assert res2["total_rows"] == 10
    assert res2["imported_count"] == 0  # 0 new rows
    assert res2["duplicate_count"] == 10  # All detected as duplicates!

    # 4. Check Uncategorized Merchants endpoint
    uncat_resp = client.get("/api/transactions/uncategorized")
    assert uncat_resp.status_code == 200
    uncat_list = uncat_resp.json()
    # "UNKNOWN CORNER STORE 12345" and "LOCAL CHAI TAPRI" should be listed
    uncat_merchants = [m["merchant_norm"] for m in uncat_list]
    assert any("UNKNOWN CORNER STORE" in m for m in uncat_merchants)

    # 5. Verify Monthly Summary excludes transfers
    summary_resp = client.get("/api/summary/monthly?year=2026&month=11&account_id=acc_hdfc_salary")
    assert summary_resp.status_code == 200
    summary = summary_resp.json()

    # In sample_statement.csv:
    # Salary = 75,000 INR (credit, not transfer)
    # Transfers in sample:
    # 1. CC bill payment = 15,000 INR (1500000 paise)
    # 2. Transfer to Zerodha = 10,000 INR (1000000 paise)
    # Total transfers = 25,000 INR (2500000 paise)
    assert summary["transfers_total_minor"] == 2500000

    # Total expense should exclude the 25,000 transfers:
    # Debits: Swiggy (450), Zomato (320.50), Dmart (2450), Uber (350), Chai Tapri (500), Unknown store (180), Netflix (649)
    # Total expense = 450 + 320.50 + 2450 + 350 + 500 + 180 + 649 = 4899.50 INR = 489950 paise
    assert summary["total_expense_minor"] == 489950
    assert summary["total_income_minor"] == 7500000


def test_accounts_and_categories_crud(client: TestClient):
    """Test CRUD operations on accounts and categories."""
    # Create category
    cat_payload = {"name": "Gaming", "parent_id": "cat_entertainment"}
    cat_resp = client.post("/api/categories", json=cat_payload)
    assert cat_resp.status_code == 201
    cat_id = cat_resp.json()["id"]

    # Read category
    get_cat = client.get(f"/api/categories/{cat_id}")
    assert get_cat.status_code == 200
    assert get_cat.json()["name"] == "Gaming"

    # Create Rule for new category
    rule_payload = {
        "pattern": "STEAM",
        "match_type": "contains",
        "category_id": cat_id,
        "priority": 10,
    }
    rule_resp = client.post("/api/rules", json=rule_payload)
    assert rule_resp.status_code == 201
    rule_id = rule_resp.json()["id"]

    # Add transaction with 'STEAM' and verify it auto-categorizes
    txn_payload = {
        "account_id": "acc_cash_default",
        "ts": "2026-11-18T12:00:00Z",
        "amount_minor": 149900,
        "currency": "INR",
        "direction": "debit",
        "merchant_raw": "STEAM GAMES PURCHASE",
    }
    txn_resp = client.post("/api/transactions", json=txn_payload)
    assert txn_resp.status_code == 201
    assert txn_resp.json()["category_id"] == cat_id
    assert txn_resp.json()["category_name"] == "Gaming"


def test_transaction_crud_and_filters(client: TestClient):
    """Test updating, filtering, and deleting transactions."""
    # 1. Create a transaction
    create_resp = client.post(
        "/api/transactions",
        json={
            "account_id": "acc_cash_default",
            "ts": "2026-11-10T14:00:00Z",
            "amount_minor": 30000,
            "currency": "INR",
            "direction": "debit",
            "merchant_raw": "Local Book Store",
        },
    )
    assert create_resp.status_code == 201
    txn = create_resp.json()
    txn_id = txn["id"]
    assert txn["category_id"] is None  # Uncategorized initially

    # 2. Update category and notes
    update_resp = client.put(
        f"/api/transactions/{txn_id}",
        json={
            "category_id": "cat_courses_books",
            "notes": "Algorithms textbook",
            "is_transfer": False,
        },
    )
    assert update_resp.status_code == 200
    updated = update_resp.json()
    assert updated["category_id"] == "cat_courses_books"
    assert updated["notes"] == "Algorithms textbook"

    # 3. List with filters
    list_resp = client.get("/api/transactions?category_id=cat_courses_books&direction=debit")
    assert list_resp.status_code == 200
    txns = list_resp.json()
    assert any(t["id"] == txn_id for t in txns)

    # 4. Delete transaction
    del_resp = client.delete(f"/api/transactions/{txn_id}")
    assert del_resp.status_code == 204

    # 5. Verify deletion
    get_resp = client.get(f"/api/transactions/{txn_id}")
    assert get_resp.status_code == 404


def test_always_categorize_merchant_creates_rule(client: TestClient):
    """
    Acceptance Criterion (Phase 2):
    Changing a category with "Always use this for [merchant]" categorizes future imports of that merchant.
    """
    # 1. Create a transaction for an unknown merchant
    create_resp = client.post(
        "/api/transactions",
        json={
            "account_id": "acc_cash_default",
            "ts": "2026-11-20T10:00:00Z",
            "amount_minor": 18000,
            "currency": "INR",
            "direction": "debit",
            "merchant_raw": "MYSTERIOUS CAFE AND BAKERY",
            "merchant_norm": "MYSTERIOUS CAFE",
        },
    )
    assert create_resp.status_code == 201
    txn_id = create_resp.json()["id"]

    # 2. Update transaction with category and always_categorize_merchant = True
    update_resp = client.put(
        f"/api/transactions/{txn_id}",
        json={
            "category_id": "cat_restaurants",
            "always_categorize_merchant": True,
        },
    )
    assert update_resp.status_code == 200
    assert update_resp.json()["category_id"] == "cat_restaurants"

    # 3. Verify rule was created
    rules_resp = client.get("/api/rules")
    assert rules_resp.status_code == 200
    rules = rules_resp.json()
    rule = next((r for r in rules if r["pattern"] == "MYSTERIOUS CAFE"), None)
    assert rule is not None
    assert rule["category_id"] == "cat_restaurants"

    # 4. Create another transaction with the same merchant without specifying category -> auto-categorized!
    new_txn_resp = client.post(
        "/api/transactions",
        json={
            "account_id": "acc_cash_default",
            "ts": "2026-11-21T12:00:00Z",
            "amount_minor": 22000,
            "currency": "INR",
            "direction": "debit",
            "merchant_raw": "MYSTERIOUS CAFE DOWNTOWN",
        },
    )
    assert new_txn_resp.status_code == 201
    assert new_txn_resp.json()["category_id"] == "cat_restaurants"


def test_monthly_summary_extended_features(client: TestClient):
    """
    Test extended summary: previous month comparison, daily distribution, and top 8 merchants.
    """
    # Add an expense in October
    client.post(
        "/api/transactions",
        json={
            "account_id": "acc_cash_default",
            "ts": "2026-10-15T10:00:00Z",
            "amount_minor": 450000,
            "currency": "INR",
            "direction": "debit",
            "merchant_raw": "OCTOBER FEST SHOPPING",
            "category_id": "cat_shopping",
        },
    )

    # Add 2 expenses on specific days in November
    client.post(
        "/api/transactions",
        json={
            "account_id": "acc_cash_default",
            "ts": "2026-11-05T10:00:00Z",
            "amount_minor": 120000,
            "currency": "INR",
            "direction": "debit",
            "merchant_raw": "TOP MERCHANT A",
            "merchant_norm": "TOP MERCHANT A",
            "category_id": "cat_shopping",
        },
    )
    client.post(
        "/api/transactions",
        json={
            "account_id": "acc_cash_default",
            "ts": "2026-11-05T12:00:00Z",
            "amount_minor": 80000,
            "currency": "INR",
            "direction": "debit",
            "merchant_raw": "TOP MERCHANT B",
            "merchant_norm": "TOP MERCHANT B",
            "category_id": "cat_food",
        },
    )

    summary_resp = client.get("/api/summary/monthly?year=2026&month=11")
    assert summary_resp.status_code == 200
    data = summary_resp.json()

    # Check previous month totals
    assert data["prev_month_expense_minor"] == 450000
    assert data["prev_month_name"] == "October"

    # Check daily spending array
    assert len(data["daily_spending"]) == 30  # November has 30 days
    day_5 = next(d for d in data["daily_spending"] if d["day"] == 5)
    assert day_5["total_minor"] == 200000  # 120,000 + 80,000

    # Check top merchants list
    top_merchants = data["top_merchants"]
    assert len(top_merchants) >= 2
    assert top_merchants[0]["merchant_norm"] == "TOP MERCHANT A"
    assert top_merchants[0]["total_minor"] == 120000


def test_spa_frontend_serving_and_fallback(client: TestClient):
    """
    Verify single-process frontend serving:
    - Root / serves index.html
    - Client routes like /transactions and /import fall back to index.html
    - Root static files like /favicon.svg are served directly
    - Unmatched /api routes return 404 JSON, not HTML
    """
    # 1. Root /
    root_resp = client.get("/")
    assert root_resp.status_code == 200
    assert "<html" in root_resp.text.lower()

    # 2. Client-side route fallback (/transactions)
    txn_route_resp = client.get("/transactions")
    assert txn_route_resp.status_code == 200
    assert "<html" in txn_route_resp.text.lower()

    # 3. Client-side route fallback (/import)
    import_route_resp = client.get("/import")
    assert import_route_resp.status_code == 200
    assert "<html" in import_route_resp.text.lower()

    # 4. Static file directly (/favicon.svg)
    fav_resp = client.get("/favicon.svg")
    assert fav_resp.status_code == 200
    assert "svg" in fav_resp.headers.get("content-type", "")

    # 5. Non-existent API route must NOT return HTML fallback; it should 404
    api_404_resp = client.get("/api/unknown_endpoint_xyz")
    assert api_404_resp.status_code == 404
    assert api_404_resp.json()["detail"] == "API route not found"
