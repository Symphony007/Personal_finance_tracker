"""Application configuration settings."""
from pathlib import Path
import os

# Project base paths
BACKEND_DIR = Path(__file__).resolve().parent.parent
DEFAULT_DATA_DIR = BACKEND_DIR / "data"
DEFAULT_DB_PATH = DEFAULT_DATA_DIR / "fintrack.db"
DEFAULT_IMPORTS_DIR = DEFAULT_DATA_DIR / "imports"

# Resolve paths with environment variable overrides
fintrack_db_env = os.getenv("FINTRACK_DB", "").lower().strip()
if fintrack_db_env == "demo":
    DEFAULT_DB_PATH = DEFAULT_DATA_DIR / "demo.db"

DB_PATH = Path(os.getenv("FINTRACK_DB_PATH", str(DEFAULT_DB_PATH)))
IMPORTS_DIR = Path(os.getenv("FINTRACK_IMPORTS_DIR", str(DEFAULT_IMPORTS_DIR)))

# Ensure directories exist
IMPORTS_DIR.mkdir(parents=True, exist_ok=True)
DB_PATH.parent.mkdir(parents=True, exist_ok=True)

# Frontend distribution directory
FRONTEND_DIST_DIR = Path(os.getenv("FINTRACK_FRONTEND_DIST", str(BACKEND_DIR.parent / "frontend" / "dist")))

# Server binding (strictly local for security)
HOST = os.getenv("FINTRACK_HOST", "127.0.0.1")
PORT = int(os.getenv("FINTRACK_PORT", "8000"))

# Pipeline and Dedupe settings
DEDUPE_WINDOW_DAYS = int(os.getenv("FINTRACK_DEDUPE_WINDOW_DAYS", "2"))
FUZZY_MERCHANT_THRESHOLD = float(os.getenv("FINTRACK_FUZZY_THRESHOLD", "0.85"))
DEFAULT_CURRENCY = "INR"
