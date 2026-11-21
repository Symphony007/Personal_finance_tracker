"""Main FastAPI application entry point."""
from contextlib import asynccontextmanager
from typing import AsyncGenerator
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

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

# CORS configuration strictly for local frontend
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:5173",
        "http://127.0.0.1:5173",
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


# Mount frontend static assets and SPA fallback
assets_dir = config.FRONTEND_DIST_DIR / "assets"
assets_dir.mkdir(parents=True, exist_ok=True)
app.mount("/assets", StaticFiles(directory=str(assets_dir)), name="assets")


@app.get("/{full_path:path}", include_in_schema=False)
async def serve_spa(full_path: str):
    """Serve built frontend files with SPA fallback to index.html for client routes."""
    if full_path.startswith("api/") or full_path == "api":
        raise HTTPException(status_code=404, detail="API route not found")

    if config.FRONTEND_DIST_DIR.exists():
        candidate = config.FRONTEND_DIST_DIR / full_path
        if full_path and candidate.is_file():
            return FileResponse(candidate)
        index_file = config.FRONTEND_DIST_DIR / "index.html"
        if index_file.is_file():
            return FileResponse(index_file)

    raise HTTPException(
        status_code=404,
        detail="Frontend not built. Run 'npm run build' in fintrack/frontend or use build_and_run.ps1.",
    )


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host=config.HOST, port=config.PORT, reload=True)
