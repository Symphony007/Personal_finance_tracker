"""Pytest fixtures for backend tests."""

import gc
import os
import tempfile
from pathlib import Path
from typing import Generator
import pytest
from fastapi.testclient import TestClient

from backend.app.db import init_db
from backend.app.main import app


@pytest.fixture
def test_db() -> Generator[Path, None, None]:
    """Create a temporary SQLite database for test isolation."""
    fd, tmp_path_str = tempfile.mkstemp(suffix=".db")
    os.close(fd)
    tmp_path = Path(tmp_path_str)

    os.environ["FINTRACK_DB_PATH"] = str(tmp_path)
    init_db(tmp_path)

    yield tmp_path

    os.environ.pop("FINTRACK_DB_PATH", None)
    gc.collect()
    try:
        if tmp_path.exists():
            tmp_path.unlink()
    except PermissionError:
        pass


@pytest.fixture
def client(test_db: Path) -> Generator[TestClient, None, None]:
    """Return a TestClient bound to the temporary database."""
    with TestClient(app) as test_client:
        yield test_client
