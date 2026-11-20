"""API Routers package."""
from app.routers.accounts import router as accounts_router
from app.routers.categories import router as categories_router
from app.routers.rules import router as rules_router
from app.routers.transactions import router as transactions_router
from app.routers.imports import router as imports_router
from app.routers.summary import router as summary_router

__all__ = [
    "accounts_router",
    "categories_router",
    "rules_router",
    "transactions_router",
    "imports_router",
    "summary_router",
]
