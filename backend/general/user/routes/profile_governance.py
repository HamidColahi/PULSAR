# ===============================================
# File: backend/general/user/routes/profile_governance.py
# Description: Profile membership administration and access request workflow.
# Modified: 2026-12-12 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import json
from typing import Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from core.audit_context import get_audited_session
from general.auth.dependencies import get_current_user
from general.permissions.service import has_permission
from general.user.schemas.user import UserProfileResponse


router = APIRouter(tags=["Profile Governance"])

SYSTEM_ACCESS_REVIEW_PERMISSION = "SECURITY.PERMISSION.GRANT"



class PersonalIdentityUpdate(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=100)


class AccessRequestCreate(BaseModel):
    target_user_id: UUID
    request_type: Literal["PAGE_ACCESS", "PERMISSION"]
    page_key: str | None = Field(default=None, max_length=255)
    permission_code: str | None = Field(default=None, max_length=150)
    requested_access: dict[str, Any] = Field(default_factory=dict)
    reason: str = Field(..., min_length=5, max_length=8000)


class AccessRequestReview(BaseModel):
    status: Literal["IN_REVIEW", "APPROVED", "REJECTED"]
    admin_note: str | None = Field(default=None, max_length=8000)


async def _require_profile_admin(
    session: AsyncSession,
    profile_id: UUID,
    user: UserProfileResponse,
) -> str:
    result = await session.execute(
        text(
            """
            SELECT c_role_code
            FROM pulsar.t_profile_user
            WHERE profile_id = :profile_id
              AND c_user_id = :user_id
              AND c_state = 'active'
              AND c_role_code IN ('OWNER', 'ADMIN')
            """
        ),
        {"profile_id": str(profile_id), "user_id": str(user.id)},
    )
    row = result.mappings().first()
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Active profile administrator access is required.",
        )
    return row["c_role_code"]


async def _require_system_access_reviewer(
    session: AsyncSession,
    user: UserProfileResponse,
) -> None:
    allowed = await has_permission(
        session=session,
        user_id=str(user.id),
        permission_code=SYSTEM_ACCESS_REVIEW_PERMISSION,
    )
    if not allowed:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Commercial system access-review permission is required.",
        )


@router.get("/{profile_id}/members")
async def list_profile_members(
    profile_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_profile_admin(session, profile_id, current_user)

    result = await session.execute(
        text(
            """
            SELECT
                m.c_user_id AS user_id,
                u.c_user_email AS email,
                u.c_user_full_name AS full_name,
                m.c_role_code AS role_code,
                m.c_state AS state,
                m.c_created_at AS joined_at
            FROM pulsar.t_profile_user m
            JOIN pulsar.t_user u ON u.c_user_id = m.c_user_id
            WHERE m.profile_id = :profile_id
            ORDER BY
                CASE m.c_role_code WHEN 'OWNER' THEN 0 WHEN 'ADMIN' THEN 1 ELSE 2 END,
                u.c_user_email
            """
        ),
        {"profile_id": str(profile_id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.post("/{profile_id}/administrators", status_code=status.HTTP_200_OK)
async def appoint_profile_administrator(
    profile_id: UUID,
    target_user_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_profile_admin(session, profile_id, current_user)

    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_profile_user
            SET c_role_code = 'ADMIN',
                c_updated_at = CURRENT_TIMESTAMP
            WHERE profile_id = :profile_id
              AND c_user_id = :target_user_id
              AND c_state = 'active'
              AND c_role_code = 'MEMBER'
            RETURNING c_user_id
            """
        ),
        {
            "profile_id": str(profile_id),
            "target_user_id": str(target_user_id),
        },
    )
    if result.scalar_one_or_none() is None:
        await session.rollback()
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="An active profile member eligible for administrator appointment was not found.",
        )

    await session.commit()
    return {"profile_id": str(profile_id), "user_id": str(target_user_id), "role_code": "ADMIN"}


@router.delete("/{profile_id}/administrators/{target_user_id}")
async def remove_profile_administrator(
    profile_id: UUID,
    target_user_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_profile_admin(session, profile_id, current_user)

    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_profile_user
            SET c_role_code = 'MEMBER',
                c_updated_at = CURRENT_TIMESTAMP
            WHERE profile_id = :profile_id
              AND c_user_id = :target_user_id
              AND c_state = 'active'
              AND c_role_code = 'ADMIN'
            RETURNING c_user_id
            """
        ),
        {
            "profile_id": str(profile_id),
            "target_user_id": str(target_user_id),
        },
    )
    if result.scalar_one_or_none() is None:
        await session.rollback()
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The active profile administrator was not found or cannot be demoted.",
        )

    await session.commit()
    return {"profile_id": str(profile_id), "user_id": str(target_user_id), "role_code": "MEMBER"}


@router.post("/{profile_id}/access-requests", status_code=status.HTTP_201_CREATED)
async def create_profile_access_request(
    profile_id: UUID,
    payload: AccessRequestCreate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_profile_admin(session, profile_id, current_user)
    if not payload.reason.strip():
        raise HTTPException(status_code=422, detail="A non-empty request reason is required.")

    if payload.request_type == "PAGE_ACCESS":
        if not payload.page_key or payload.permission_code:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="PAGE_ACCESS requires page_key and must not include permission_code.",
            )
        allowed_access_keys = {"view", "insert", "update", "delete"}
        if not payload.requested_access or not set(payload.requested_access).issubset(allowed_access_keys) or not any(payload.requested_access.values()):
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Requested page access must contain supported action flags.",
            )
        if any(not isinstance(value, bool) for value in payload.requested_access.values()):
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Requested page access flags must be boolean.",
            )
    else:
        if not payload.permission_code:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="PERMISSION requires permission_code; page_key may identify a page-scoped permission.",
            )
        if payload.requested_access:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Permission requests do not accept page action flags.",
            )

    target = await session.execute(
        text(
            """
            SELECT 1
            FROM pulsar.t_profile_user
            WHERE profile_id = :profile_id
              AND c_user_id = :target_user_id
              AND c_state = 'active'
            """
        ),
        {
            "profile_id": str(profile_id),
            "target_user_id": str(payload.target_user_id),
        },
    )
    if target.first() is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The target user is not an active member of this profile.",
        )

    result = await session.execute(
        text(
            """
            INSERT INTO pulsar.t_profile_access_request
                (
                    profile_id, c_requested_by, c_target_user_id,
                    c_request_type, page_key, permission_code,
                    c_requested_access, c_request_reason
                )
            VALUES
                (
                    :profile_id, :requested_by, :target_user_id,
                    :request_type, :page_key, :permission_code,
                    CAST(:requested_access AS JSONB), :reason
                )
            RETURNING c_request_id, c_request_status, c_created_at
            """
        ),
        {
            "profile_id": str(profile_id),
            "requested_by": str(current_user.id),
            "target_user_id": str(payload.target_user_id),
            "request_type": payload.request_type,
            "page_key": payload.page_key,
            "permission_code": payload.permission_code,
            "requested_access": json.dumps(payload.requested_access),
            "reason": payload.reason.strip(),
        },
    )
    created = dict(result.mappings().one())
    await session.commit()
    return {
        "request_id": str(created["c_request_id"]),
        "status": created["c_request_status"],
        "created_at": created["c_created_at"],
    }


@router.get("/{profile_id}/access-requests")
async def list_profile_access_requests(
    profile_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_profile_admin(session, profile_id, current_user)

    result = await session.execute(
        text(
            """
            SELECT
                r.c_request_id AS request_id,
                r.c_target_user_id AS target_user_id,
                target.c_user_email AS target_email,
                r.c_request_type AS request_type,
                r.page_key,
                r.permission_code,
                r.c_requested_access AS requested_access,
                r.c_request_reason AS reason,
                r.c_request_status AS status,
                r.c_admin_note AS admin_note,
                r.c_created_at AS created_at,
                r.c_reviewed_at AS reviewed_at,
                r.c_fulfilled_at AS fulfilled_at
            FROM pulsar.t_profile_access_request r
            JOIN pulsar.t_user target ON target.c_user_id = r.c_target_user_id
            WHERE r.profile_id = :profile_id
            ORDER BY r.c_created_at DESC, r.c_request_id
            """
        ),
        {"profile_id": str(profile_id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/system/access-requests/inbox")
async def list_system_access_requests(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_system_access_reviewer(session, current_user)

    result = await session.execute(
        text(
            """
            SELECT
                r.c_request_id AS request_id,
                r.profile_id,
                p.c_profile_title AS profile_title,
                r.c_requested_by AS requested_by,
                requester.c_user_email AS requester_email,
                r.c_target_user_id AS target_user_id,
                target.c_user_email AS target_email,
                r.c_request_type AS request_type,
                r.page_key,
                r.permission_code,
                r.c_requested_access AS requested_access,
                r.c_request_reason AS reason,
                r.c_request_status AS status,
                r.c_admin_note AS admin_note,
                r.c_created_at AS created_at
            FROM pulsar.t_profile_access_request r
            JOIN pulsar.t_profile p ON p.profile_id = r.profile_id
            JOIN pulsar.t_user requester ON requester.c_user_id = r.c_requested_by
            JOIN pulsar.t_user target ON target.c_user_id = r.c_target_user_id
            WHERE r.c_request_status IN ('PENDING', 'IN_REVIEW', 'APPROVED')
            ORDER BY r.c_created_at, r.c_request_id
            """
        )
    )
    return [dict(row) for row in result.mappings().all()]


@router.patch("/system/access-requests/{request_id}")
async def review_system_access_request(
    request_id: UUID,
    payload: AccessRequestReview,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_system_access_reviewer(session, current_user)

    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_profile_access_request
            SET c_request_status = :new_status,
                c_admin_note = :admin_note,
                c_reviewed_by = :reviewed_by,
                c_reviewed_at = CASE
                    WHEN :new_status IN ('IN_REVIEW', 'APPROVED', 'REJECTED')
                    THEN CURRENT_TIMESTAMP ELSE c_reviewed_at
                END,
                c_updated_at = CURRENT_TIMESTAMP
            WHERE c_request_id = :request_id
              AND c_request_status IN ('PENDING', 'IN_REVIEW', 'APPROVED')
              AND NOT (
                  c_request_status = 'REJECTED'
                  AND :new_status <> 'REJECTED'
              )
            RETURNING c_request_id, c_request_status
            """
        ),
        {
            "new_status": payload.status,
            "admin_note": payload.admin_note,
            "reviewed_by": str(current_user.id),
            "request_id": str(request_id),
        },
    )
    row = result.mappings().first()
    if row is None:
        await session.rollback()
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The access request was not found or is no longer reviewable.",
        )

    await session.commit()
    return {"request_id": str(row["c_request_id"]), "status": row["c_request_status"]}


@router.post("/system/access-requests/{request_id}/fulfill")
async def fulfill_system_access_request(
    request_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Mark a request fulfilled only after its requested access is effective."""
    await _require_system_access_reviewer(session, current_user)

    result = await session.execute(
        text(
            """
            SELECT c_target_user_id, c_request_type, page_key, permission_code,
                   c_requested_access, c_request_status
            FROM pulsar.t_profile_access_request
            WHERE c_request_id = :request_id
            FOR UPDATE
            """
        ),
        {"request_id": str(request_id)},
    )
    request_row = result.mappings().first()
    if request_row is None:
        raise HTTPException(status_code=404, detail="The access request was not found.")
    if request_row["c_request_status"] != "APPROVED":
        raise HTTPException(status_code=409, detail="Only an approved access request can be fulfilled.")

    if request_row["c_request_type"] == "PERMISSION":
        access_is_effective = await has_permission(
            session=session,
            user_id=str(request_row["c_target_user_id"]),
            permission_code=request_row["permission_code"],
            page_key=request_row["page_key"],
        )
    else:
        verification = await session.execute(
            text(
                """
                SELECT EXISTS (
                    SELECT 1 FROM pulsar.t_page_usracc ua
                    WHERE ua.c_user_id = :target_user_id
                      AND ua.page_key = :page_key
                      AND ua.c_page_state = 'active'
                      AND CURRENT_TIMESTAMP >= COALESCE(ua.c_page_acc_start, '-infinity'::timestamptz)
                      AND CURRENT_TIMESTAMP <= COALESCE(ua.c_page_acc_end, 'infinity'::timestamptz)
                      AND (NOT COALESCE((CAST(:requested_access AS JSONB)->>'view')::boolean, FALSE) OR ua.c_page_view IS TRUE)
                      AND (NOT COALESCE((CAST(:requested_access AS JSONB)->>'insert')::boolean, FALSE) OR ua.c_page_insert IS TRUE)
                      AND (NOT COALESCE((CAST(:requested_access AS JSONB)->>'update')::boolean, FALSE) OR ua.c_page_update IS TRUE)
                      AND (NOT COALESCE((CAST(:requested_access AS JSONB)->>'delete')::boolean, FALSE) OR ua.c_page_delete IS TRUE)
                )
                """
            ),
            {
                "target_user_id": str(request_row["c_target_user_id"]),
                "page_key": request_row["page_key"],
                "requested_access": json.dumps(request_row["c_requested_access"] or {}),
            },
        )
        access_is_effective = bool(verification.scalar())

    if not access_is_effective:
        raise HTTPException(
            status_code=409,
            detail="The requested access has not been fully assigned. Configure it through the existing access administration workflow first.",
        )

    await session.execute(
        text(
            """
            UPDATE pulsar.t_profile_access_request
            SET c_request_status = 'FULFILLED',
                c_fulfilled_at = CURRENT_TIMESTAMP,
                c_reviewed_by = :reviewed_by,
                c_reviewed_at = COALESCE(c_reviewed_at, CURRENT_TIMESTAMP),
                c_updated_at = CURRENT_TIMESTAMP
            WHERE c_request_id = :request_id
            """
        ),
        {"reviewed_by": str(current_user.id), "request_id": str(request_id)},
    )
    await session.commit()
    return {"request_id": str(request_id), "status": "FULFILLED"}

@router.get("/workspace")
async def get_profile_workspace(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return the authenticated user's profile context for the onboarding workspace."""
    result = await session.execute(
        text(
            """
            SELECT
                u.c_user_id AS user_id,
                u.c_user_email AS email,
                u.c_user_full_name AS full_name,
                u.c_user_active AS is_active,
                p.profile_id,
                p.c_profile_type AS profile_type,
                p.c_profile_sector AS profile_sector,
                p.c_profile_title AS profile_title,
                membership.c_role_code AS profile_role,
                membership.c_state AS membership_state
            FROM pulsar.t_user u
            INNER JOIN pulsar.t_profile p
                ON p.profile_id = u.profile_id
            INNER JOIN pulsar.t_profile_user membership
                ON membership.profile_id = p.profile_id
               AND membership.c_user_id = u.c_user_id
            WHERE u.c_user_id = :user_id
              AND membership.c_state = 'active'
            """
        ),
        {"user_id": str(current_user.id)},
    )
    row = result.mappings().first()
    if row is None:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No active profile membership is associated with this account.",
        )

    data = dict(row)
    data["user_id"] = str(data["user_id"])
    data["profile_id"] = str(data["profile_id"])
    data["is_profile_admin"] = data["profile_role"] in ("OWNER", "ADMIN")
    data["can_request_access"] = data["is_profile_admin"]
    data["can_manage_profile"] = data["is_profile_admin"]
    data["can_manage_application_menu"] = False
    return data


@router.patch("/identity")
async def update_personal_identity(
    payload: PersonalIdentityUpdate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Update only the authenticated user's personal identity fields."""
    full_name = payload.full_name.strip()
    if len(full_name) < 2:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Full name must contain at least two non-whitespace characters.",
        )

    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_user
            SET c_user_full_name = :full_name
            WHERE c_user_id = :user_id
              AND c_user_active IS TRUE
            RETURNING c_user_id, c_user_full_name
            """
        ),
        {"full_name": full_name, "user_id": str(current_user.id)},
    )
    row = result.mappings().first()
    if row is None:
        await session.rollback()
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="The active user account was not found.",
        )

    await session.commit()
    return {"user_id": str(row["c_user_id"]), "full_name": row["c_user_full_name"]}
