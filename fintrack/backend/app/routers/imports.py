"""API routes for statement file uploads and imports."""
from datetime import datetime, timezone
import hashlib
from pathlib import Path
import re
from fastapi import APIRouter, File, Form, HTTPException, UploadFile, status

from app import config
from app.db import get_db
from app.importers import get_importer_for_preset
from app.models import ImportSummaryResponse
from app.pipeline import process_transactions_pipeline

router = APIRouter(prefix="/imports", tags=["Imports"])


@router.post("/csv", response_model=ImportSummaryResponse, status_code=status.HTTP_200_OK)
async def import_csv_statement(
    file: UploadFile = File(...),
    account_id: str = Form(...),
    bank_preset: str = Form(default="generic"),
) -> ImportSummaryResponse:
    """
    Import a bank statement CSV file.
    - Saves original file unchanged to data/imports/
    - Normalizes transactions and extracts external references (UTR)
    - Deduplicates against existing DB records (idempotent: re-importing creates no duplicates)
    - Applies merchant rules for categorization
    - Auto-flags transfers
    - Inserts new unique transactions
    """
    # 1. Read file bytes
    content = await file.read()
    if not content:
        raise HTTPException(status_code=400, detail="Uploaded file is empty")

    # 2. Check account existence
    with get_db() as conn:
        acct = conn.execute("SELECT id FROM accounts WHERE id = ?", (account_id,)).fetchone()
        if not acct:
            raise HTTPException(status_code=400, detail=f"Account '{account_id}' does not exist")

    # 3. Save original file unchanged
    # Use content sha256 to ensure idempotent file storage
    content_hash = hashlib.sha256(content).hexdigest()[:12]
    clean_filename = re.sub(r"[^\w.-]", "_", file.filename or "statement.csv")
    saved_filename = f"{content_hash}_{clean_filename}"
    saved_path = config.IMPORTS_DIR / saved_filename

    if not saved_path.exists():
        with open(saved_path, "wb") as f:
            f.write(content)

    # 4. Parse CSV according to bank preset
    try:
        importer = get_importer_for_preset(bank_preset)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))

    try:
        parsed_txns = importer.parse(content, account_id=account_id)
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"Failed to parse CSV statement: {str(e)}")

    if not parsed_txns:
        return ImportSummaryResponse(
            account_id=account_id,
            filename=file.filename or "",
            total_rows=0,
            imported_count=0,
            duplicate_count=0,
            categorized_count=0,
            uncategorized_count=0,
            file_saved_path=str(saved_path),
        )

    # 5. Process through pipeline (categorize, flag transfers, dedupe)
    with get_db() as conn:
        unique_txns, duplicates = process_transactions_pipeline(parsed_txns, conn)

        # 6. Insert unique transactions
        now_iso = datetime.now(timezone.utc).isoformat()
        categorized_count = 0
        uncategorized_count = 0

        for txn in unique_txns:
            if txn.category_id:
                categorized_count += 1
            else:
                uncategorized_count += 1

            conn.execute(
                """
                INSERT INTO transactions (
                    id, account_id, ts, amount_minor, currency, direction,
                    merchant_raw, merchant_norm, category_id, source,
                    external_ref, is_transfer, notes, created_at
                )
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    txn.id,
                    txn.account_id,
                    txn.ts.isoformat(),
                    txn.amount_minor,
                    txn.currency,
                    txn.direction,
                    txn.merchant_raw,
                    txn.merchant_norm,
                    txn.category_id,
                    txn.source,
                    txn.external_ref,
                    1 if txn.is_transfer else 0,
                    txn.notes,
                    now_iso,
                ),
            )

    return ImportSummaryResponse(
        account_id=account_id,
        filename=file.filename or "",
        total_rows=len(parsed_txns),
        imported_count=len(unique_txns),
        duplicate_count=len(duplicates),
        categorized_count=categorized_count,
        uncategorized_count=uncategorized_count,
        file_saved_path=str(saved_path),
    )
