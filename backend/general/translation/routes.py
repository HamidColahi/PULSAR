# =============================================================
# File:
# Pulsar/backend/general/translation/routes.py
#
# Description:
# Translation API based on item_code and language metadata
#
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# =============================================================
import json
import psutil

from fastapi import (
    APIRouter,
    Depends,
    Query,
    HTTPException,
    Request,
)
from starlette.responses import StreamingResponse
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from core.audit_context import get_audited_session, set_audit_context
from general.auth.dependencies import get_current_user
from general.permissions.service import require_permission
from general.user.schemas.user import UserProfileResponse
from general.translation.models import (
    TranslationDictionary
)
from core.error_logging import log_runtime_error
from general.translation.source_label_sync import scan_and_register_independent_labels
from general.translation.pali_translation_service import (
    PaliTranslationService, PaliTranslationError,
    register_run, request_stop, finish_run,
)

router = APIRouter(
    prefix="/utils",
    tags=["translation"]
)

# =============================================================
# Translation Response
# =============================================================
class TranslationResponse(BaseModel):
    translated_text: str

# =============================================================
# Manual Translation Test
# =============================================================
@router.get(
    "/test-translation"
)
async def test_translation(
    db: AsyncSession = Depends(
        get_async_session
    )
):
    stmt = (
        select(
            TranslationDictionary.translated_text
        )
        .where(
            TranslationDictionary.item_code ==
            "login.title",
            TranslationDictionary.language_code ==
            "en"
        )
        .limit(1)
    )

    result = await db.execute(
        stmt
    )

    translated_text = (
        result.scalar_one_or_none()
    )

    return {
        "status":
            (
                "Found"
                if translated_text
                else "Not Found"
            ),
        "translated_text":
            translated_text or None
    }

# =============================================================
# Translation API
# =============================================================
@router.get(
    "/translate",
    response_model=TranslationResponse
)
async def get_translation(
    item_code: str = Query(
        ...,
        description="Translation item code"
    ),
    language_code: str = Query(
        "en",
        description="Language code"
    ),
    db: AsyncSession = Depends(
        get_async_session
    )
):
    stmt = (
        select(
            TranslationDictionary.translated_text
        )
        .where(
            TranslationDictionary.item_code ==
            item_code,
            TranslationDictionary.language_code ==
            language_code
        )
        .limit(1)
    )

    result = await db.execute(
        stmt
    )

    translated_text = result.scalar_one_or_none()

    if not translated_text:
        await log_runtime_error(
            error_code="TRANSLATION_NOT_FOUND",
            user_message="A translation entry is missing from the translation dictionary.",
            error_text=(
                f"Missing translation: item_code={item_code!r}, "
                f"language_code={language_code!r}"
            ),
            severity="WARNING",
            error_type="MISSING_TRANSLATION",
            user_action="Add the missing item_code and language_code entry to pulsar.translation_dictionary.",
            module_name="TRANSLATION",
            component_name="translation_dictionary",
            file_name="backend/general/translation/routes.py",
            function_name="get_translation",
            operation_name="LOOKUP",
            request_method="GET",
            request_path="/utils/translate",
            schema_name="pulsar",
            table_name="translation_dictionary",
            parameters={
                "item_code": item_code,
                "language_code": language_code,
            },
        )

    return {
        "translated_text": translated_text or item_code
    }

# =============================================================
# Important Learning Points
# =============================================================
# 1. Translation lookup is driven by item_code + language_code.
# 2. TranslationDictionary remains the source of translated text.
# 3. Language behavior is defined independently by language metadata.
# 4. Missing translations fall back to item_code.
# 5. No language-specific UI behavior is implemented here.
# 6. This route does not interpret primary_key.
# 7. This route does not interpret where_clause.
# 8. This route does not create or resolve parm[n].


# =============================================================
# Authorized Dictionary Management
# =============================================================
DICTIONARY_MANAGE_PERMISSION = "TRANSLATION.DICTIONARY.MANAGE"


class DictionaryEntryRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    item_code: str = Field(min_length=1, max_length=255)
    language_code: str = Field(min_length=2, max_length=10)
    translated_text: str = Field(min_length=1, max_length=100000)
    context_type: str | None = Field(default=None, max_length=50)
    owner_column_table: str | None = Field(default=None, max_length=50)
    form_name: str | None = Field(default=None, max_length=100)


class TranslationSuggestionDecisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    suggestion_id: int = Field(ge=1)
    item_code: str = Field(min_length=1, max_length=255)
    language_code: str = Field(min_length=2, max_length=10)
    action: str = Field(min_length=5, max_length=10)


async def _authorize_dictionary_manager(
    current_user: UserProfileResponse,
    session: AsyncSession,
) -> None:
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    await require_permission(
        session,
        str(current_user.id),
        DICTIONARY_MANAGE_PERMISSION,
    )


@router.get("/dictionary")
async def list_dictionary_entries(
    search: str = Query(default="", max_length=255),
    language_code: str | None = Query(default=None, max_length=10),
    context_type: str | None = Query(default=None, max_length=50),
    limit: int = Query(default=100, ge=1, le=500),
    offset: int = Query(default=0, ge=0),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return a bounded, searchable dictionary page for authorized administrators."""
    await _authorize_dictionary_manager(current_user, session)
    result = await session.execute(
        text("""
            SELECT id, item_code, language_code, translated_text,
                   context_type, owner_column_table, form_name
            FROM pulsar.translation_dictionary
            WHERE (:search = ''
                   OR item_code ILIKE '%' || :search || '%'
                   OR translated_text ILIKE '%' || :search || '%'
                   OR COALESCE(form_name, '') ILIKE '%' || :search || '%')
              AND (CAST(:language_code AS VARCHAR) IS NULL
                   OR language_code = CAST(:language_code AS VARCHAR))
              AND (CAST(:context_type AS VARCHAR) IS NULL
                   OR context_type = CAST(:context_type AS VARCHAR))
            ORDER BY item_code, language_code
            LIMIT :limit OFFSET :offset
        """),
        {
            "search": search.strip(),
            "language_code": language_code,
            "context_type": context_type,
            "limit": limit,
            "offset": offset,
        },
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/dictionary/count")
async def count_dictionary_entries(
    search: str = Query(default="", max_length=255),
    language_code: str | None = Query(default=None, max_length=10),
    context_type: str | None = Query(default=None, max_length=50),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return the total number of dictionary entries matching the active filters."""
    await _authorize_dictionary_manager(current_user, session)
    result = await session.execute(
        text("""
            SELECT COUNT(*)
            FROM pulsar.translation_dictionary
            WHERE (:search = ''
                   OR item_code ILIKE '%' || :search || '%'
                   OR translated_text ILIKE '%' || :search || '%'
                   OR COALESCE(form_name, '') ILIKE '%' || :search || '%')
              AND (CAST(:language_code AS VARCHAR) IS NULL
                   OR language_code = CAST(:language_code AS VARCHAR))
              AND (CAST(:context_type AS VARCHAR) IS NULL
                   OR context_type = CAST(:context_type AS VARCHAR))
        """),
        {
            "search": search.strip(),
            "language_code": language_code,
            "context_type": context_type,
        },
    )
    return {"total": int(result.scalar_one() or 0)}


@router.get("/dictionary/languages")
async def list_dictionary_languages(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return registered language codes already represented in the dictionary."""
    await _authorize_dictionary_manager(current_user, session)
    result = await session.execute(text("""
        SELECT DISTINCT language_code
        FROM pulsar.translation_dictionary
        ORDER BY language_code
    """))
    return [row[0] for row in result.all()]


@router.get("/dictionary/target-languages")
async def list_pali_target_languages(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return active non-English target languages available to Pali."""
    await _authorize_dictionary_manager(current_user, session)
    result = await session.execute(text("""
        SELECT language_code, language_name, native_name, is_rtl
        FROM pulsar.t_language
        WHERE is_active IS TRUE AND lower(language_code) <> 'en'
        ORDER BY display_order, language_code
    """))
    return [dict(row) for row in result.mappings().all()]


@router.put("/dictionary")
async def save_dictionary_entry(
    payload: DictionaryEntryRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Upsert one language-specific content item without changing other languages."""
    await _authorize_dictionary_manager(current_user, session)
    language = payload.language_code.strip().lower()
    language_result = await session.execute(
        text("SELECT 1 FROM pulsar.t_language WHERE language_code = :code LIMIT 1"),
        {"code": language},
    )
    if language_result.scalar_one_or_none() is None:
        raise HTTPException(status_code=422, detail="The selected language is not registered.")
    await session.execute(
        text("""
            INSERT INTO pulsar.translation_dictionary
                (item_code, language_code, translated_text,
                 context_type, owner_column_table, form_name)
            VALUES
                (:item_code, :language_code, :translated_text,
                 :context_type, :owner_column_table, :form_name)
            ON CONFLICT (item_code, language_code)
            DO UPDATE SET
                translated_text = EXCLUDED.translated_text,
                context_type = EXCLUDED.context_type,
                owner_column_table = EXCLUDED.owner_column_table,
                form_name = EXCLUDED.form_name
        """),
        {
            "item_code": payload.item_code.strip(),
            "language_code": language,
            "translated_text": payload.translated_text,
            "context_type": payload.context_type.strip() if payload.context_type else None,
            "owner_column_table": payload.owner_column_table.strip() if payload.owner_column_table else None,
            "form_name": payload.form_name.strip() if payload.form_name else None,
        },
    )
    await session.execute(
        text("""
            INSERT INTO pulsar.t_translation_ai_control
                (item_code, language_code, management_mode, translation_hash)
            VALUES
                (:item_code, :language_code, 'HUMAN_MANAGED',
                 NULL)
            ON CONFLICT (item_code, language_code)
            DO UPDATE SET
                management_mode = 'HUMAN_MANAGED',
                translation_hash = EXCLUDED.translation_hash,
                updated_at = CURRENT_TIMESTAMP
        """),
        {
            "item_code": payload.item_code.strip(),
            "language_code": language,
            "translated_text": payload.translated_text,
        },
    )
    await session.commit()
    return {"saved": True, "item_code": payload.item_code.strip(), "language_code": language}


@router.delete("/dictionary/{entry_id}")
async def delete_dictionary_entry(
    entry_id: int,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Delete exactly one dictionary row by its primary key."""
    await _authorize_dictionary_manager(current_user, session)
    entry_result = await session.execute(
        text("""
            SELECT item_code, language_code
            FROM pulsar.translation_dictionary
            WHERE id = :entry_id
        """),
        {"entry_id": entry_id},
    )
    entry = entry_result.mappings().first()
    result = await session.execute(
        text("DELETE FROM pulsar.translation_dictionary WHERE id = :entry_id"),
        {"entry_id": entry_id},
    )
    if entry:
        await session.execute(text("""
            DELETE FROM pulsar.t_translation_ai_control
            WHERE item_code = :item_code AND language_code = :language_code
        """), {"item_code": entry["item_code"], "language_code": entry["language_code"]})
        await session.execute(text("""
            UPDATE pulsar.t_translation_ai_suggestion
            SET state = 'STALE', updated_at = CURRENT_TIMESTAMP
            WHERE item_code = :item_code AND language_code = :language_code
              AND state = 'PENDING'
        """), {"item_code": entry["item_code"], "language_code": entry["language_code"]})
    await session.commit()
    if result.rowcount == 0:
        raise HTTPException(status_code=404, detail="Dictionary entry was not found.")
    return {"deleted": True, "id": entry_id}


@router.post("/dictionary/sync-independent-labels")
async def sync_independent_dictionary_labels(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Discover static independent UI labels and register missing English dictionary rows."""
    await _authorize_dictionary_manager(current_user, session)

    report = await scan_and_register_independent_labels(session)
    await session.commit()
    return report



@router.post("/dictionary/synchronize")
async def synchronize_dictionary(
    request: Request,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Stream progress while synchronizing supported source labels and database comments."""
    await _authorize_dictionary_manager(current_user, session)

    async def progress_stream():
        completed = 0
        summary = {
            "source_labels": None,
            "database_objects": 0,
            "inserted": 0,
            "conflicts": 0,
            "unchanged": 0,
            "skipped": 0,
            "errors": [],
        }

        def event(**payload):
            return json.dumps(payload, ensure_ascii=False) + "\n"

        try:
            yield event(
                status="started", phase="preparing", completed=0, total=0,
                percent=0, message="Preparing dictionary synchronization."
            )

            label_report = await scan_and_register_independent_labels(session)
            await session.commit()
            await set_audit_context(session, str(current_user.id), request.client.host if request.client else None)
            summary["source_labels"] = label_report
            summary["inserted"] += int(label_report.get("inserted", 0))
            completed += 1
            yield event(
                status="progress", phase="source_labels", completed=completed,
                total=1, percent=5,
                message="Frontend source labels synchronized.",
                details=label_report,
            )

            objects_result = await session.execute(text("""
                SELECT c_schema_name, c_object_name
                FROM pulsar.t_data_model
                WHERE upper(coalesce(c_model_type, '')) = 'TABLE'
                  AND upper(coalesce(c_state, 'ACTIVE')) = 'ACTIVE'
                  AND NULLIF(c_schema_name, '') IS NOT NULL
                  AND NULLIF(c_object_name, '') IS NOT NULL
                ORDER BY c_schema_name, c_object_name
            """))
            objects = [dict(row) for row in objects_result.mappings().all()]
            total = len(objects) + 1

            yield event(
                status="progress", phase="database_comments", completed=1,
                total=total, percent=5,
                message=f"Synchronizing comments for {len(objects)} registered tables."
            )

            for item in objects:
                schema_name = item["c_schema_name"]
                table_name = item["c_object_name"]
                try:
                    result = await session.execute(
                        text("""
                            SELECT item_code, language_code, translated_text,
                                   operation, source_type, reason
                            FROM pulsar.sync_column_comments_to_dictionary(
                                :schema_name, :table_name
                            )
                        """),
                        {"schema_name": schema_name, "table_name": table_name},
                    )
                    rows = [dict(row) for row in result.mappings().all()]
                    await session.commit()
                    await set_audit_context(session, str(current_user.id), request.client.host if request.client else None)
                    summary["database_objects"] += 1
                    for row in rows:
                        operation = str(row.get("operation") or "").upper()
                        if operation == "INSERT":
                            summary["inserted"] += 1
                        elif operation == "CONFLICT":
                            summary["conflicts"] += 1
                        elif operation == "UNCHANGED":
                            summary["unchanged"] += 1
                        elif operation == "SKIPPED":
                            summary["skipped"] += 1
                except Exception as exc:
                    await session.rollback()
                    await set_audit_context(session, str(current_user.id), request.client.host if request.client else None)
                    summary["errors"].append({
                        "object": f"{schema_name}.{table_name}",
                        "message": str(exc)[:1000],
                    })

                completed += 1
                percent = min(99, int((completed / total) * 100))
                yield event(
                    status="progress", phase="database_comments",
                    completed=completed, total=total, percent=percent,
                    message=f"Processed {schema_name}.{table_name}.",
                    current_object=f"{schema_name}.{table_name}",
                    summary=summary,
                )

            final_status = "completed" if not summary["errors"] else "completed_with_errors"
            yield event(
                status=final_status, phase="complete", completed=total,
                total=total, percent=100,
                message="Dictionary synchronization finished.",
                summary=summary,
                scope={
                    "frontend_static_labels": True,
                    "registered_database_tables_and_column_comments": True,
                    "dynamic_page_and_function_titles": "Synchronized by the component build workflow, not rebuilt by this operation.",
                    "views": "Not yet supported by sync_column_comments_to_dictionary.",
                    "translations": "Existing dictionary values are preserved; source conflicts are reported, never overwritten.",
                },
            )
        except Exception as exc:
            await session.rollback()
            await set_audit_context(session, str(current_user.id), request.client.host if request.client else None)
            yield event(
                status="failed", phase="error", completed=completed,
                total=0, percent=100,
                message="Dictionary synchronization failed.",
                error=str(exc)[:2000],
                summary=summary,
            )

    return StreamingResponse(
        progress_stream(),
        media_type="application/x-ndjson",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )



@router.post("/dictionary/maintain-translations")
async def maintain_dictionary_translations(
    request: Request,
    task_id: str = Query(..., min_length=8, max_length=100),
    language_codes: list[str] = Query(..., min_length=1),
    processing_mode: str = Query("missing_only", pattern="^(missing_only|review_all)$"),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Run low-pressure Pali translation maintenance with live progress."""
    await _authorize_dictionary_manager(current_user, session)
    service = PaliTranslationService(session)
    stop_event = register_run(task_id)

    async def progress_stream():
        try:
            async for payload in service.run(
                user_id=str(current_user.id),
                client_ip=request.client.host if request.client else None,
                target_language_codes=language_codes,
                processing_mode=processing_mode,
                stop_event=stop_event,
            ):
                yield json.dumps(payload, ensure_ascii=False) + "\n"
        except PaliTranslationError as exc:
            yield json.dumps({
                "status": "failed", "phase": "configuration_or_validation",
                "percent": 100, "message": str(exc),
            }, ensure_ascii=False) + "\n"
        except Exception as exc:
            await session.rollback()
            yield json.dumps({
                "status": "failed", "phase": "error", "percent": 100,
                "message": "Pali translation maintenance failed.",
                "error": str(exc)[:2000],
            }, ensure_ascii=False) + "\n"
        finally:
            finish_run(task_id)

    return StreamingResponse(
        progress_stream(), media_type="application/x-ndjson",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )


@router.post("/dictionary/maintain-translations/stop")
async def stop_dictionary_translation_maintenance(
    task_id: str = Query(..., min_length=8, max_length=100),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Request a safe stop after the current Ollama inference batch."""
    await _authorize_dictionary_manager(current_user, session)
    return {"accepted": request_stop(task_id), "task_id": task_id}


@router.get("/dictionary/system-metrics")
async def dictionary_system_metrics(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return host, backend and locally visible Ollama resource usage."""
    await _authorize_dictionary_manager(current_user, session)
    process = psutil.Process()
    memory = psutil.virtual_memory()
    ollama_cpu = 0.0
    ollama_memory = 0
    ollama_processes = 0
    for candidate in psutil.process_iter(["name", "memory_info"]):
        try:
            name = (candidate.info.get("name") or "").lower()
            if "ollama" in name:
                ollama_processes += 1
                ollama_cpu += candidate.cpu_percent(interval=None)
                info = candidate.info.get("memory_info")
                if info:
                    ollama_memory += info.rss
        except (psutil.NoSuchProcess, psutil.AccessDenied, psutil.ZombieProcess):
            continue
    return {
        "host_cpu_percent": psutil.cpu_percent(interval=None),
        "host_memory_percent": memory.percent,
        "host_memory_available_mb": round(memory.available / (1024 * 1024), 1),
        "backend_cpu_percent": process.cpu_percent(interval=None),
        "backend_memory_mb": round(process.memory_info().rss / (1024 * 1024), 1),
        "ollama_cpu_percent": round(ollama_cpu, 1),
        "ollama_memory_mb": round(ollama_memory / (1024 * 1024), 1),
        "ollama_processes": ollama_processes,
    }



@router.get("/dictionary/ai-suggestions")
async def list_pali_translation_suggestions(
    limit: int = Query(default=250, ge=1, le=500),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List pending Pali corrections for human-managed dictionary entries."""
    await _authorize_dictionary_manager(current_user, session)
    result = await session.execute(text("""
        SELECT suggestion_id, item_code, language_code, source_text, current_text,
               proposed_text, confidence, reason, state
        FROM pulsar.t_translation_ai_suggestion
        WHERE state = 'PENDING'
        ORDER BY language_code, item_code
        LIMIT :limit
    """), {"limit": limit})
    return [dict(row) for row in result.mappings().all()]


@router.post("/dictionary/ai-suggestions/decision")
async def decide_pali_translation_suggestion(
    payload: TranslationSuggestionDecisionRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Apply or reject one Pali suggestion after verifying its source snapshot."""
    await _authorize_dictionary_manager(current_user, session)
    action = payload.action.strip().upper()
    if action not in {"APPLY", "REJECT"}:
        raise HTTPException(status_code=422, detail="Action must be APPLY or REJECT.")

    result = await session.execute(text("""
        SELECT item_code, language_code, source_text, current_text,
               proposed_text, state
        FROM pulsar.t_translation_ai_suggestion
        WHERE suggestion_id = :suggestion_id
          AND item_code = :item_code
          AND language_code = :language_code
        FOR UPDATE
    """), {
        "suggestion_id": payload.suggestion_id,
        "item_code": payload.item_code,
        "language_code": payload.language_code.strip().lower(),
    })
    suggestion = result.mappings().first()
    if not suggestion or suggestion["state"] != "PENDING":
        raise HTTPException(status_code=404, detail="Pending Pali suggestion was not found.")

    if action == "REJECT":
        await session.execute(text("""
            UPDATE pulsar.t_translation_ai_suggestion
            SET state = 'REJECTED', updated_at = CURRENT_TIMESTAMP
            WHERE suggestion_id = :suggestion_id
        """), {"suggestion_id": payload.suggestion_id})
        await session.commit()
        return {"decision": "REJECTED", "item_code": payload.item_code, "language_code": payload.language_code.strip().lower()}

    source_result = await session.execute(text("""
        SELECT translated_text FROM pulsar.translation_dictionary
        WHERE item_code = :item_code AND language_code = 'en'
    """), {"item_code": payload.item_code})
    current_result = await session.execute(text("""
        SELECT translated_text FROM pulsar.translation_dictionary
        WHERE item_code = :item_code AND language_code = :language_code
    """), {"item_code": payload.item_code, "language_code": payload.language_code.strip().lower()})
    source_text = source_result.scalar_one_or_none()
    current_text = current_result.scalar_one_or_none()

    if source_text != suggestion["source_text"] or current_text != suggestion["current_text"]:
        await session.execute(text("""
            UPDATE pulsar.t_translation_ai_suggestion
            SET state = 'STALE', updated_at = CURRENT_TIMESTAMP
            WHERE suggestion_id = :suggestion_id
        """), {"suggestion_id": payload.suggestion_id})
        await session.commit()
        return {"decision": "STALE", "item_code": payload.item_code, "language_code": payload.language_code.lower()}

    await session.execute(text("""
        UPDATE pulsar.translation_dictionary
        SET translated_text = :proposed_text
        WHERE item_code = :item_code AND language_code = :language_code
    """), {
        "proposed_text": suggestion["proposed_text"],
        "item_code": payload.item_code,
        "language_code": payload.language_code.lower(),
    })
    await session.execute(text("""
        INSERT INTO pulsar.t_translation_ai_control
            (item_code, language_code, management_mode)
        VALUES (:item_code, :language_code, 'HUMAN_MANAGED')
        ON CONFLICT (item_code, language_code)
        DO UPDATE SET management_mode = 'HUMAN_MANAGED',
                      updated_at = CURRENT_TIMESTAMP
    """), {"item_code": payload.item_code, "language_code": payload.language_code.lower()})
    await session.execute(text("""
        UPDATE pulsar.t_translation_ai_suggestion
        SET state = 'APPLIED', updated_at = CURRENT_TIMESTAMP
        WHERE suggestion_id = :suggestion_id
    """), {"suggestion_id": payload.suggestion_id})
    await session.commit()
    return {"decision": "APPLIED", "item_code": payload.item_code, "language_code": payload.language_code.lower()}
