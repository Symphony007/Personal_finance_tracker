# Personal Finance Tracker (v1)

A simple, local, single-user personal finance tracker.

## Overview
- **Backend:** Python 3.11+, FastAPI, SQLite3 (`data/fintrack.db`), pytest.
- **Frontend:** React, TypeScript, Vite, plain CSS (no UI or chart libraries). Slices are drawn using custom hand-crafted SVG.
- **Single Process:** FastAPI serves the built frontend on `127.0.0.1:8000`.

## Architecture & Design Rules
- **Paise Precision:** All currency amounts are stored and processed as integer paise (never floating-point numbers). Displayed with rupee symbol (`₹`) and Indian digit grouping (`en-IN`).
- **Design Tokens:** All colors, font settings, spacing, radii, and shadows reside in `frontend/src/tokens.css`.
- **Category Palette:** Categories store a palette key (`cat-1` to `cat-10`) in the database, mapping cleanly to CSS variables in `tokens.css`.
- **Integrity:** Categories with associated transactions cannot be deleted.

## Setup & Running

### Requirements
- Python 3.11+
- Node.js 18+ and npm
- Windows PowerShell 5.1 (or modern PowerShell)

### Quick Start (One Command)
Run the PowerShell script:
```powershell
.\run.ps1
```
This script builds the frontend assets and starts the FastAPI server at [http://127.0.0.1:8000](http://127.0.0.1:8000).

### Manual Setup & Run

#### 1. Backend Setup
Install Python dependencies (if not already installed in your Python environment):
```bash
pip install fastapi uvicorn pytest httpx
```

#### 2. Frontend Setup & Build
```bash
cd frontend
npm install
npm run build
cd ..
```

#### 3. Start Backend Server
```bash
python -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8000
```
Open [http://127.0.0.1:8000](http://127.0.0.1:8000) in your browser.

#### 4. Frontend Development Mode (Optional)
If you want live hot-reloading for frontend development:
```bash
# Terminal 1: Backend
python -m uvicorn backend.app.main:app --host 127.0.0.1 --port 8000

# Terminal 2: Frontend dev server (proxies /api to port 8000)
cd frontend
npm run dev
```
Open [http://localhost:5173](http://localhost:5173).

## Running Tests

Run the backend test suite:
```bash
python -m pytest backend/tests -v
```

## Project Structure
```
backend/
  app/
    __init__.py
    main.py           # FastAPI entrypoint & static mounting
    db.py             # SQLite connection & schema initialization
    models.py         # Pydantic request/response schemas
    routes/
      categories.py   # Category management endpoints
      transactions.py # Transaction CRUD & date filtering
      summary.py      # Monthly totals & breakdown
  tests/
    conftest.py       # Isolated test database fixture
    test_categories.py
    test_transactions.py
    test_summary.py
frontend/
  src/
    components/
      MonthSwitcher.tsx
      MonthSummary.tsx
      DoughnutChart.tsx
      TransactionList.tsx
      TransactionFormModal.tsx
      CategoryManagerModal.tsx
    api.ts            # Typed API client & paise math helpers
    tokens.css        # CSS variables for colors, typography, spacing
    styles.css        # Plain CSS layout & component styling
    App.tsx
    main.tsx
  package.json
  vite.config.ts
design-taste/         # Design taste profile export directory
run.ps1               # Startup script for Windows PowerShell 5.1
.gitignore
README.md
```
