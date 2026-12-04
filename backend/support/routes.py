# ===============================================
# File: backend/support/routes.py
# Description: Asynchronous support and feedback inbox API
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import json
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Request, Response
from starlette.datastructures import UploadFile
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from core.audit_context import get_audited_session
from general.auth.dependencies import get_current_user
from general.permissions.service import has_permission
from general.user.schemas.user import UserProfileResponse


router = APIRouter(prefix="/support", tags=["Support & Feedback"])

SUPPORT_INBOX_PERMISSION = "SUPPORT.INBOX.VIEW"
MAX_IMAGE_BYTES = 8 * 1024 * 1024
ALLOWED_IMAGE_TYPES = {"image/png", "image/jpeg", "image/webp"}


async def _require_active_user(user: UserProfileResponse) -> None:
    if not user.is_active or user.id is None:
        raise HTTPException(status_code=403, detail="An active authenticated account is required.")


async def _require_support_access(
    session: AsyncSession,
    user: UserProfileResponse,
) -> None:
    allowed = await has_permission(
        session=session,
        user_id=str(user.id),
        permission_code=SUPPORT_INBOX_PERMISSION,
    )
    if not allowed:
        raise HTTPException(status_code=403, detail="Support inbox access is not assigned.")


async def _read_image(form, field_name: str = "image"):
    image = form.get(field_name)
    if image is None:
        return None

    if not isinstance(image, UploadFile):
        raise HTTPException(status_code=422, detail="The attachment must be an uploaded image.")

    if not image.filename:
        return None

    content_type = (image.content_type or "").lower().strip()
    if content_type not in ALLOWED_IMAGE_TYPES:
        raise HTTPException(status_code=415, detail="Only PNG, JPEG, and WEBP images are supported.")

    content = await image.read(MAX_IMAGE_BYTES + 1)
    if not content:
        raise HTTPException(status_code=422, detail="The selected image is empty.")
    if len(content) > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="The image exceeds the 8 MB size limit.")

    signatures = {
        "image/png": content.startswith(b"\x89PNG\r\n\x1a\n"),
        "image/jpeg": content.startswith(b"\xff\xd8\xff"),
        "image/webp": len(content) >= 12 and content[:4] == b"RIFF" and content[8:12] == b"WEBP",
    }
    if not signatures[content_type]:
        raise HTTPException(status_code=415, detail="The image content does not match its declared format.")

    safe_name = image.filename.replace("\\", "/").split("/")[-1][:255] or "attachment"
    return {
        "file_name": safe_name,
        "content_type": content_type,
        "file_size_bytes": len(content),
        "file_content": content,
    }


async def _insert_event(
    session: AsyncSession,
    request_id: UUID,
    actor_user_id: UUID,
    event_type: str,
    note: str | None = None,
) -> None:
    await session.execute(
        text("""
            INSERT INTO pulsar.t_support_event
                (request_id, actor_user_id, event_type, event_note)
            VALUES
                (:request_id, :actor_user_id, :event_type, :event_note)
        """),
        {
            "request_id": str(request_id),
            "actor_user_id": str(actor_user_id),
            "event_type": event_type,
            "event_note": note,
        },
    )


@router.post("/requests", status_code=201)
async def create_support_request(
    request: Request,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Create one asynchronous support report with an optional pasted image."""
    await _require_active_user(current_user)

    form = await request.form()
    report_text = str(form.get("report_text") or "").strip()
    if not report_text:
        raise HTTPException(status_code=422, detail="A report description is required.")
    if len(report_text) > 12000:
        raise HTTPException(status_code=422, detail="The report description exceeds 12,000 characters.")

    page_key = str(form.get("page_key") or "").strip() or None
    page_title = str(form.get("page_title") or "").strip()[:255] or None
    raw_context = str(form.get("page_context") or "{}")
    if len(raw_context) > 24000:
        raise HTTPException(status_code=422, detail="The page context is too large.")
    try:
        page_context = json.loads(raw_context)
    except (TypeError, ValueError):
        raise HTTPException(status_code=422, detail="The page context must be valid JSON.")
    if not isinstance(page_context, dict):
        raise HTTPException(status_code=422, detail="The page context must be a JSON object.")

    image_data = await _read_image(form)

    result = await session.execute(
        text("""
            INSERT INTO pulsar.t_support_request
                (owner_user_id, page_key, page_title, report_text, page_context)
            VALUES
                (:owner_user_id, :page_key, :page_title, :report_text, CAST(:page_context AS JSONB))
            RETURNING request_id, request_no, created_at, request_status
        """),
        {
            "owner_user_id": str(current_user.id),
            "page_key": page_key,
            "page_title": page_title,
            "report_text": report_text,
            "page_context": json.dumps(page_context, ensure_ascii=False),
        },
    )
    created = result.mappings().one()
    request_id = created["request_id"]

    if image_data:
        await session.execute(
            text("""
                INSERT INTO pulsar.t_support_attachment
                    (request_id, file_name, content_type, file_size_bytes, file_content, uploaded_by)
                VALUES
                    (:request_id, :file_name, :content_type, :file_size_bytes, :file_content, :uploaded_by)
            """),
            {**image_data, "request_id": str(request_id), "uploaded_by": str(current_user.id)},
        )

    await session.execute(
        text("""
            INSERT INTO pulsar.t_support_user_state (request_id, user_id)
            VALUES (:request_id, :user_id)
        """),
        {"request_id": str(request_id), "user_id": str(current_user.id)},
    )
    await _insert_event(session, request_id, current_user.id, "CREATED")
    await session.commit()

    return {
        "request_id": str(request_id),
        "request_no": created["request_no"],
        "request_status": created["request_status"],
        "created_at": created["created_at"],
        "has_attachment": bool(image_data),
    }


@router.get("/requests")
async def list_my_support_requests(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List the caller's reports without exposing other users' requests."""
    await _require_active_user(current_user)
    result = await session.execute(
        text("""
            SELECT
                r.request_id, r.request_no, r.page_key, r.page_title,
                r.report_text, r.page_context, r.request_status, r.created_at, r.updated_at,
                response.created_at AS answered_at,
                state.seen_at, state.archived_at,
                EXISTS (
                    SELECT 1 FROM pulsar.t_support_attachment a
                    WHERE a.request_id = r.request_id
                ) AS has_attachment,
                EXISTS (
                    SELECT 1 FROM pulsar.t_support_attachment a
                    JOIN pulsar.t_support_response sr ON sr.response_id = a.response_id
                    WHERE sr.request_id = r.request_id
                ) AS has_response_attachment
            FROM pulsar.t_support_request r
            LEFT JOIN pulsar.t_support_response response ON response.request_id = r.request_id
            LEFT JOIN pulsar.t_support_user_state state
              ON state.request_id = r.request_id AND state.user_id = :user_id
            WHERE r.owner_user_id = :user_id
              AND state.archived_at IS NULL
            ORDER BY r.created_at DESC, r.request_no DESC
        """),
        {"user_id": str(current_user.id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/unread-count")
async def read_unread_support_count(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return the caller's unanswered-to-them response count for a quiet toolbar badge."""
    await _require_active_user(current_user)
    result = await session.execute(
        text("""
            SELECT COUNT(*)
            FROM pulsar.t_support_request r
            JOIN pulsar.t_support_response sr ON sr.request_id = r.request_id
            LEFT JOIN pulsar.t_support_user_state state
              ON state.request_id = r.request_id AND state.user_id = :user_id
            WHERE r.owner_user_id = :user_id
              AND state.seen_at IS NULL
              AND state.archived_at IS NULL
        """),
        {"user_id": str(current_user.id)},
    )
    return {"unread_count": int(result.scalar_one() or 0)}


@router.get("/inbox")
async def list_support_inbox(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List support reports for users holding the system inbox permission."""
    await _require_active_user(current_user)
    await _require_support_access(session, current_user)
    result = await session.execute(
        text("""
            SELECT
                r.request_id, r.request_no, r.owner_user_id,
                u.c_user_email AS owner_email,
                r.page_key, r.page_title, r.report_text,
                r.request_status, r.created_at, r.updated_at,
                response.created_at AS answered_at,
                EXISTS (
                    SELECT 1 FROM pulsar.t_support_attachment a
                    WHERE a.request_id = r.request_id
                ) AS has_attachment
            FROM pulsar.t_support_request r
            JOIN pulsar.t_user u ON u.c_user_id = r.owner_user_id
            LEFT JOIN pulsar.t_support_response response ON response.request_id = r.request_id
            ORDER BY
                CASE r.request_status WHEN 'OPEN' THEN 0 WHEN 'IN_PROGRESS' THEN 1 ELSE 2 END,
                r.created_at ASC
        """),
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/requests/{request_id}")
async def read_support_request(
    request_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Read one report and its single formal response, subject to ownership or inbox access."""
    await _require_active_user(current_user)
    result = await session.execute(
        text("""
            SELECT
                r.request_id, r.request_no, r.owner_user_id,
                u.c_user_email AS owner_email,
                r.page_key, r.page_title, r.report_text, r.page_context,
                r.request_status, r.created_at, r.updated_at,
                sr.response_id, sr.response_text, sr.responder_user_id, sr.created_at AS answered_at
            FROM pulsar.t_support_request r
            JOIN pulsar.t_user u ON u.c_user_id = r.owner_user_id
            LEFT JOIN pulsar.t_support_response sr ON sr.request_id = r.request_id
            WHERE r.request_id = :request_id
        """),
        {"request_id": str(request_id)},
    )
    item = result.mappings().first()
    if item is None:
        raise HTTPException(status_code=404, detail="Support report was not found.")

    is_owner = str(item["owner_user_id"]) == str(current_user.id)
    if not is_owner:
        await _require_support_access(session, current_user)

    attachments = await session.execute(
        text("""
            SELECT attachment_id, file_name, content_type, file_size_bytes, request_id, response_id
            FROM pulsar.t_support_attachment
            WHERE request_id = :request_id
               OR response_id = :response_id
            ORDER BY created_at
        """),
        {
            "request_id": str(request_id),
            "response_id": str(item["response_id"]) if item["response_id"] else None,
        },
    )
    payload = dict(item)
    payload["request_id"] = str(payload["request_id"])
    payload["owner_user_id"] = str(payload["owner_user_id"])
    payload["attachments"] = [
        {**dict(row), "attachment_id": str(row["attachment_id"])}
        for row in attachments.mappings().all()
    ]
    return payload


@router.post("/requests/{request_id}/response", status_code=201)
async def create_support_response(
    request_id: UUID,
    request: Request,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Record the support team's single response; this endpoint is not a chat message API."""
    await _require_active_user(current_user)
    await _require_support_access(session, current_user)

    form = await request.form()
    response_text = str(form.get("response_text") or "").strip()
    if not response_text:
        raise HTTPException(status_code=422, detail="A response description is required.")
    if len(response_text) > 12000:
        raise HTTPException(status_code=422, detail="The response exceeds 12,000 characters.")

    image_data = await _read_image(form)
    report_result = await session.execute(
        text("""
            SELECT request_id, request_status
            FROM pulsar.t_support_request
            WHERE request_id = :request_id
            FOR UPDATE
        """),
        {"request_id": str(request_id)},
    )
    report = report_result.mappings().first()
    if report is None:
        raise HTTPException(status_code=404, detail="Support report was not found.")
    if report["request_status"] == "CLOSED":
        raise HTTPException(status_code=409, detail="A closed report cannot receive a response.")

    try:
        response_result = await session.execute(
            text("""
                INSERT INTO pulsar.t_support_response
                    (request_id, responder_user_id, response_text)
                VALUES
                    (:request_id, :responder_user_id, :response_text)
                RETURNING response_id, created_at
            """),
            {
                "request_id": str(request_id),
                "responder_user_id": str(current_user.id),
                "response_text": response_text,
            },
        )
    except IntegrityError as exc:
        await session.rollback()
        raise HTTPException(status_code=409, detail="A support response has already been recorded.") from exc

    response = response_result.mappings().one()
    if image_data:
        await session.execute(
            text("""
                INSERT INTO pulsar.t_support_attachment
                    (response_id, file_name, content_type, file_size_bytes, file_content, uploaded_by)
                VALUES
                    (:response_id, :file_name, :content_type, :file_size_bytes, :file_content, :uploaded_by)
            """),
            {**image_data, "response_id": str(response["response_id"]), "uploaded_by": str(current_user.id)},
        )

    await session.execute(
        text("""
            UPDATE pulsar.t_support_request
            SET request_status = 'ANSWERED', updated_at = CURRENT_TIMESTAMP
            WHERE request_id = :request_id
        """),
        {"request_id": str(request_id)},
    )
    await _insert_event(session, request_id, current_user.id, "RESPONDED")
    await session.commit()

    return {
        "response_id": str(response["response_id"]),
        "created_at": response["created_at"],
        "has_attachment": bool(image_data),
    }


@router.patch("/requests/{request_id}/status")
async def update_support_status(
    request_id: UUID,
    request: Request,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Change the operational status of a report from the support inbox."""
    await _require_active_user(current_user)
    await _require_support_access(session, current_user)
    body = await request.json()
    new_status = str(body.get("request_status") or "").upper()
    if new_status not in {"OPEN", "IN_PROGRESS", "CLOSED"}:
        raise HTTPException(status_code=422, detail="Unsupported support status.")

    result = await session.execute(
        text("""
            UPDATE pulsar.t_support_request
            SET request_status = :new_status, updated_at = CURRENT_TIMESTAMP
            WHERE request_id = :request_id
            RETURNING request_status
        """),
        {"new_status": new_status, "request_id": str(request_id)},
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Support report was not found.")
    await _insert_event(session, request_id, current_user.id, "STATUS_CHANGED", new_status)
    await session.commit()
    return {"request_id": str(request_id), "request_status": new_status}


@router.post("/requests/{request_id}/seen")
async def mark_support_request_seen(
    request_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Record that the report owner has read the support response."""
    await _require_active_user(current_user)
    result = await session.execute(
        text("""
            SELECT request_id
            FROM pulsar.t_support_request
            WHERE request_id = :request_id AND owner_user_id = :user_id
        """),
        {"request_id": str(request_id), "user_id": str(current_user.id)},
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Support report was not found.")

    await session.execute(
        text("""
            INSERT INTO pulsar.t_support_user_state (request_id, user_id, seen_at)
            VALUES (:request_id, :user_id, CURRENT_TIMESTAMP)
            ON CONFLICT (request_id, user_id)
            DO UPDATE SET seen_at = EXCLUDED.seen_at, updated_at = CURRENT_TIMESTAMP
        """),
        {"request_id": str(request_id), "user_id": str(current_user.id)},
    )
    await _insert_event(session, request_id, current_user.id, "SEEN")
    await session.commit()
    return {"request_id": str(request_id), "seen": True}


@router.post("/requests/{request_id}/archive")
async def archive_support_request(
    request_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Archive a report for its owner without deleting its history."""
    await _require_active_user(current_user)
    result = await session.execute(
        text("""
            SELECT request_id
            FROM pulsar.t_support_request
            WHERE request_id = :request_id AND owner_user_id = :user_id
        """),
        {"request_id": str(request_id), "user_id": str(current_user.id)},
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Support report was not found.")

    await session.execute(
        text("""
            INSERT INTO pulsar.t_support_user_state (request_id, user_id, archived_at)
            VALUES (:request_id, :user_id, CURRENT_TIMESTAMP)
            ON CONFLICT (request_id, user_id)
            DO UPDATE SET archived_at = EXCLUDED.archived_at, updated_at = CURRENT_TIMESTAMP
        """),
        {"request_id": str(request_id), "user_id": str(current_user.id)},
    )
    await _insert_event(session, request_id, current_user.id, "ARCHIVED")
    await session.commit()
    return {"request_id": str(request_id), "archived": True}


@router.get("/attachments/{attachment_id}")
async def read_support_attachment(
    attachment_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Stream an image only to its report owner or an authorized support operator."""
    await _require_active_user(current_user)
    result = await session.execute(
        text("""
            SELECT
                a.file_name, a.content_type, a.file_content,
                r.owner_user_id
            FROM pulsar.t_support_attachment a
            LEFT JOIN pulsar.t_support_request r ON r.request_id = a.request_id
            LEFT JOIN pulsar.t_support_response sr ON sr.response_id = a.response_id
            LEFT JOIN pulsar.t_support_request rr ON rr.request_id = sr.request_id
            WHERE a.attachment_id = :attachment_id
        """),
        {"attachment_id": str(attachment_id)},
    )
    item = result.mappings().first()
    if item is None:
        raise HTTPException(status_code=404, detail="Support attachment was not found.")

    owner_id = item["owner_user_id"]
    if owner_id is None:
        owner_result = await session.execute(
            text("""
                SELECT r.owner_user_id
                FROM pulsar.t_support_attachment a
                JOIN pulsar.t_support_response sr ON sr.response_id = a.response_id
                JOIN pulsar.t_support_request r ON r.request_id = sr.request_id
                WHERE a.attachment_id = :attachment_id
            """),
            {"attachment_id": str(attachment_id)},
        )
        owner_id = owner_result.scalar_one_or_none()

    if str(owner_id) != str(current_user.id):
        await _require_support_access(session, current_user)

    safe_name = item["file_name"].replace('"', "")
    return Response(
        content=bytes(item["file_content"]),
        media_type=item["content_type"],
        headers={
            "Content-Disposition": f'inline; filename="{safe_name}"',
            "X-Content-Type-Options": "nosniff",
            "Cache-Control": "private, no-store",
        },
    )
