# Fintrack — Personal Finance + Investment Tracker

A private, single-user finance and investment tracker built from scratch with Python, FastAPI, and SQLite (no ORM). Designed for full control, privacy, and future mobile sync capability.

---

## Architecture & Tech Stack
- **Backend**: Python 3.11+, FastAPI, Pydantic v2
- **Database**: Pure SQLite via Python standard library `sqlite3` (WAL mode enabled, foreign keys enabled, row factory dictionary support, zero ORM)
- **Frontend**: React 19, Vite, TypeScript, React Router, plain CSS with CSS variables (no Tailwind, no component library).
- **Icons & Fonts**: `lucide-react` at 1.5px stroke, self-hosted `Geist` via `@fontsource/geist-sans` (no external CDNs).
- **Storage Location**: `fintrack/backend/data/fintrack.db` (gitignored), or `data/demo.db` when running demo mode.
- **Raw File Retention**: `fintrack/backend/data/imports/` (stores raw, unmodified statement files).
- **Binding**: Strictly bound to `127.0.0.1:8000` by default; CORS restricted strictly to `http://localhost:5173` and `http://127.0.0.1:5173`.
- **Testing**: `pytest`, `httpx` (24 passing test cases).

---

## Core Design Rules Enforced
1. **Integer Minor Units**: Monetary values are stored as integers representing paise/cents (e.g., ₹12.50 = 1250 paise). Floating-point arithmetic for currency is strictly prohibited to eliminate rounding drift.
2. **Client-Generated IDs**: Every transaction, account, category, and rule has a client-generated UUID/slug so future offline-first mobile sync is supported without migration.
3. **Idempotent Imports**: Original files are saved byte-for-byte in `data/imports/`. Re-importing the same CSV statement skips existing records and creates zero duplicates.
4. **Deduplication Engine (Refined)**:
   - Rows within the same import file are never matched against each other; only against records that existed before the import started.
   - Each existing record can be matched by at most one incoming row (one-to-one).
   - Micro-transactions (e.g., two identical ₹20 chai on the same day in one statement) are preserved.
   - Primary matching: external reference (UTR / cheque / transaction ref).
   - Secondary Fallback: `(account_id, amount_minor, direction, ±2 day window, fuzzy merchant name similarity >= 0.85)`.
5. **Transfers Excluded from Spending**: Credit card payments, investment transfers (e.g. Zerodha, Groww), and self-transfers between accounts are flagged with `is_transfer = 1` and excluded from expense/income totals in monthly summaries.
6. **Rules-First Categorization**: Merchant rules table is matched first (`exact`, `contains`, `regex`). Unmatched merchants are left uncategorized and exposed via an endpoint for easy user review.
7. **Rule Creation from Edits**: Categorizing an uncategorized transaction with "Always use this for [merchant]" automatically creates a merchant rule for future transactions.

---

## Project Structure
```
fintrack/
  backend/
    app/
      __init__.py
      main.py            # FastAPI entry point, lifecycle, CORS
      config.py          # App configuration, paths, local host binding
      db.py              # Pure sqlite3 schema DDL, WAL pragma, seed data
      models.py          # Pydantic v2 schemas for requests & responses
      pipeline.py        # Normalization, categorization, transfer detection, dedupe
      holdings.py        # Positions, avg cost, P&L (Phase 3 placeholder)
      prices.py          # Price/FX fetchers (Phase 3 placeholder)
      analysis.py        # Analysis & budget projections (Phase 4 placeholder)
      ai.py              # Gemini interface placeholder (Phase 5)
      importers/
        __init__.py
        base.py          # NormalizedTransaction dataclass & protocol
        configs.py       # Bank CSV column mapping configurations
        csv_importer.py  # Config-driven statement parser
      routers/
        __init__.py
        accounts.py      # /api/accounts CRUD
        categories.py    # /api/categories CRUD
        rules.py         # /api/rules CRUD
        transactions.py  # /api/transactions CRUD & /uncategorized
        imports.py       # /api/imports/csv file upload endpoint
        summary.py       # /api/summary/monthly spending breakdown
    data/
      imports/           # Raw imported files
    tests/
      conftest.py        # Isolated test environment fixtures
      fixtures/          # Sample statement CSV fixtures
      test_money.py      # Minor unit integer parsing & precision tests
      test_db.py         # Schema, constraints, seeding tests
      test_importers.py  # CSV parsing for generic & HDFC presets
      test_pipeline.py   # Normalization, rules, transfer flags, dedupe
      test_api.py        # REST API integration & acceptance criteria tests
    requirements.txt
README.md
.gitignore
```

---

## Quickstart & Setup

### 1. Prerequisites
- Python 3.11 or higher
- Node.js 18+ and npm
- Git

### 2. Backend Setup & Dependencies

**Windows (PowerShell):**
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r fintrack/backend/requirements.txt
```

**Linux / macOS:**
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r fintrack/backend/requirements.txt
```

### 3. Seed Demo Data (3 Months of Realistic Indian Spending)
```powershell
python scripts/seed_demo.py
```
This initializes `data/demo.db` with 172 realistic transactions across September, October, and November 2026 (chai micro-transactions, salary, rent, SIP, Swiggy, DMart, Blinkit, Uber, and subscriptions).

### 4. Running the App

#### Option A: Single-Process Mode (Daily Use)
Builds the frontend and runs FastAPI as a single process serving both the web UI and API at `http://127.0.0.1:8000`:
```powershell
.\build_and_run.ps1
```
To run against the demo database:
```powershell
.\build_and_run.ps1 -Demo
```
Once started, open **[http://127.0.0.1:8000/](http://127.0.0.1:8000/)** in your browser. Client-side navigation (`/`, `/transactions`, `/import`) is seamlessly handled with fallback to `index.html`.

#### Option B: Two-Process Mode (UI Development with Hot Reload)
Keeps Vite's instant Hot Module Replacement (HMR) active:

**Terminal 1 — Backend:**
```powershell
uvicorn app.main:app --app-dir fintrack/backend --reload --host 127.0.0.1 --port 8000
```
*(Or with `$env:FINTRACK_DB="demo"` for demo data)*

**Terminal 2 — Frontend:**
```powershell
cd fintrack/frontend
npm run dev
```
Open **[http://127.0.0.1:5173/](http://127.0.0.1:5173/)** (API calls are automatically proxied to port 8000).

---

## Keyboard Shortcuts
- Press **`N`** anywhere to open the **Quick Add** sheet.
- In Quick Add: type amount, hit **`Enter`** to save instantly, or **`Esc`** to dismiss. Adding consecutive cash transactions takes under 5 seconds.

---

## Running the Backend Test Suite
Run the full pytest suite (24 passing tests covering deduplication, one-to-one matching, rule creation from edit, extended summary, CSV imports, and integer minor units):
```bash
pytest -v fintrack/backend/tests
```

---

## How to Add a New Bank CSV Importer

All bank statement parsing is config-driven. To add support for another bank:

1. Open `fintrack/backend/app/importers/configs.py`.
2. Define a new `BankCSVConfig` with the bank's column headers and date formats:

```python
PRESET_CONFIGS["axis"] = BankCSVConfig(
    name="Axis Bank",
    skip_rows=0,
    delimiter=",",
    date_col="Tran Date",
    date_formats=["%d-%m-%Y", "%d/%m/%Y"],
    narration_col="Particulars",
    ref_col="Chq No",
    debit_col="Debit",
    credit_col="Credit",
    currency="INR",
    ref_regex=r"(?:UPI|UTR|REF|IMPS)[\s/:-]*([A-Za-z0-9]{8,22})",
)
```

3. Call the import endpoint passing `bank_preset="axis"`:
```bash
curl -X POST "http://127.0.0.1:8000/api/imports/csv" \
  -F "file=@path/to/statement.csv" \
  -F "account_id=acc_your_account_id" \
  -F "bank_preset=axis"
```

### Supported Pre-configured Presets
- `generic`: Standard columns (`Date`, `Description`, `Debit`, `Credit`, `Reference`)
- `hdfc`: HDFC Bank format (`Date`, `Narration`, `Withdrawal Amt.`, `Deposit Amt.`, `Chq./Ref.No.`)
- `sbi`: State Bank of India format (`Txn Date`, `Description`, `Debit`, `Credit`, `Ref No./Cheque No.`)
- `icici`: ICICI Bank format (`Transaction Date`, `Transaction Remarks`, `Withdrawal Amount (INR)`, `Deposit Amount (INR)`, `Cheque Number`)

---

## API Summary

| Endpoint | Method | Description |
|---|---|---|
| `/api/health` | GET | Health check status |
| `/api/accounts` | GET, POST | List and create financial accounts |
| `/api/accounts/{id}` | GET, PUT, DELETE | Read, update, and delete account |
| `/api/categories` | GET, POST | List and create hierarchical categories |
| `/api/categories/{id}` | GET, PUT, DELETE | Read, update, and delete category |
| `/api/rules` | GET, POST | List and create merchant categorization rules |
| `/api/rules/{id}` | GET, PUT, DELETE | Read, update, and delete merchant rule |
| `/api/transactions` | GET, POST | List (with filters & pagination) and create transactions |
| `/api/transactions/{id}` | GET, PUT, DELETE | Read, update (e.g. categorize/transfer flag), and delete transaction |
| `/api/transactions/uncategorized` | GET | List distinct uncategorized merchants aggregated by frequency and volume |
| `/api/imports/csv` | POST | Upload CSV statement; deduplicates and auto-categorizes |
| `/api/summary/monthly` | GET | Monthly financial summary (income, expense, savings, transfers, category split) |
