"""Main FastAPI application entry point."""
from contextlib import asynccontextmanager
from typing import AsyncGenerator
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app import config
from app.db import init_db
from app.routers import (
    accounts_router,
    categories_router,
    imports_router,
    rules_router,
    summary_router,
    transactions_router,
)


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator[None, None]:
    """Startup and shutdown lifecycle handler."""
    # Initialize DB schema and default seed data on startup
    init_db(config.DB_PATH)
    yield


app = FastAPI(
    title="Fintrack API",
    description="Personal Finance & Investment Tracker API (Single-user)",
    version="1.0.0",
    lifespan=lifespan,
)

# CORS configuration for local frontend development (Phase 2 readiness)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5173",
        "http://127.0.0.1:5173",
        "http://localhost:3000",
        "http://127.0.0.1:3000",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount all API routers
app.include_router(accounts_router, prefix="/api")
app.include_router(categories_router, prefix="/api")
app.include_router(rules_router, prefix="/api")
app.include_router(transactions_router, prefix="/api")
app.include_router(imports_router, prefix="/api")
app.include_router(summary_router, prefix="/api")


@app.get("/api/health", tags=["Health"])
def health_check() -> dict:
    """Health status endpoint."""
    return {"status": "ok", "service": "fintrack-backend", "version": "1.0.0"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host=HOST, port=PORT, reload=True)
