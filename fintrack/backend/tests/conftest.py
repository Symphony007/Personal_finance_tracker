"""Pytest test configuration and fixtures."""
import os
import sys
from pathlib import Path
import pytest
from fastapi.testclient import TestClient

# Add app to Python path
BACKEND_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(BACKEND_DIR))


@pytest.fixture(autouse=True)
def setup_test_env(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    """Isolate DB and imports directory for each test run."""
    test_db = tmp_path / "test_fintrack.db"
    test_imports = tmp_path / "test_imports"
    test_imports.mkdir(parents=True, exist_ok=True)

    monkeypatch.setenv("FINTRACK_DB_PATH", str(test_db))
    monkeypatch.setenv("FINTRACK_IMPORTS_DIR", str(test_imports))

    # Also update app.config module globals
    import app.config as config
    monkeypatch.setattr(config, "DB_PATH", test_db)
    monkeypatch.setattr(config, "IMPORTS_DIR", test_imports)

    from app.db import init_db
    init_db(test_db)

    yield test_db


@pytest.fixture
def client(setup_test_env):
    """FastAPI TestClient fixture."""
    from app.main import app
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture
def sample_csv_path() -> Path:
    """Path to sample statement CSV fixture."""
    return Path(__file__).parent / "fixtures" / "sample_statement.csv"


@pytest.fixture
def hdfc_csv_path() -> Path:
    """Path to HDFC statement CSV fixture."""
    return Path(__file__).parent / "fixtures" / "hdfc_sample.csv"
