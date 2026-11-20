"""Seed script wrapper located inside fintrack/backend/scripts."""
import sys
from pathlib import Path

ROOT_SCRIPT = Path(__file__).resolve().parent.parent.parent.parent / "scripts" / "seed_demo.py"
if ROOT_SCRIPT.exists():
    import runpy
    runpy.run_path(str(ROOT_SCRIPT), run_name="__main__")
