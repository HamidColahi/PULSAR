# ===============================================
# File: backend/general/permissions/routes.py
# Description: Permission catalog and scoped user grant APIs
# Modified: 2026-12-12 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from datetime import datetime, timezone
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from core.audit_context import get_audited_session
from general.auth.dependencies import get_current_user
from general.user.schemas.user import UserProfileResponse
from general.permissions.service import load_permission, require_grant_authority, require_permission


router = APIRouter(prefix="/permissions", tags=["Permission Management"])


class PermissionGrantCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    c_user_id: UUID
    permission_code: str = Field(min_length=2, max_length=160)
    page_key: str | None = Field(default=None, min_length=1, max_length=160)
    global_confirmed: bool = False
    valid_from: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
    valid_until: datetime | None = None
    grant_reason: str | None = Field(default=None, max_length=2000)

    @model_validator(mode="after")
    def validate_scope_and_period(self):
        if self.valid_from.tzinfo is None:
            raise ValueError("valid_from must include a timezone.")
        if self.valid_until is not None:
            if self.valid_until.tzinfo is None or self.valid_until <= self.valid_from:
                raise ValueError("valid_until must include a timezone and be later than valid_from.")
        if self.page_key is None and self.global_confirmed is not True:
            raise ValueError("Global permission grants require explicit global_confirmed=true.")
        if self.page_key is not None and self.global_confirmed is not False:
            raise ValueError("global_confirmed must be false for page-scoped grants.")
        return self


class PermissionGrantUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    valid_from: datetime | None = None
    valid_until: datetime | None = None
    is_active: bool | None = None
    grant_reason: str | None = Field(default=None, max_length=2000)

    @model_validator(mode="after")
    def validate_period(self):
        if "valid_from" in self.model_fields_set and self.valid_from is None:
            raise ValueError("valid_from cannot be null.")
        if self.valid_from is not None and self.valid_from.tzinfo is None:
            raise ValueError("valid_from must include a timezone.")
        if self.valid_until is not None and self.valid_until.tzinfo is None:
            raise ValueError("valid_until must include a timezone.")
        if (
            self.valid_from is not None
            and self.valid_until is not None
            and self.valid_until <= self.valid_from
        ):
            raise ValueError("valid_until must be later than valid_from.")
        return self


async def _ensure_active_target_user(session: AsyncSession, user_id: UUID) -> None:
    result = await session.execute(
        text(
            """
            SELECT c_user_id
            FROM pulsar.t_user
            WHERE c_user_id = :user_id
              AND c_user_active IS TRUE
            """
        ),
        {"user_id": str(user_id)},
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="The target user does not exist or is inactive.")


async def _load_grant_for_management(
    session: AsyncSession,
    permit_id: int,
    grantor_user_id: str,
) -> dict:
    result = await session.execute(
        text(
            """
            SELECT
                grant_row.permit_id,
                grant_row.c_user_id,
                permission_row.permission_code,
                grant_row.page_key,
                grant_row.global_confirmed,
                grant_row.valid_from,
                grant_row.valid_until,
                grant_row.is_active,
                grant_row.revoked_by,
                grant_row.revoked_at,
                grant_row.grant_reason
            FROM pulsar.t_permit_usracc grant_row
            INNER JOIN pulsar.t_permission permission_row
                ON permission_row.permission_id = grant_row.permission_id
            WHERE grant_row.permit_id = :permit_id
            FOR UPDATE
            """
        ),
        {"permit_id": permit_id},
    )
    grant = result.mappings().first()
    if grant is None:
        raise HTTPException(status_code=404, detail="Permission grant was not found.")
    await require_permission(session, grantor_user_id, "SECURITY.PERMISSION.MANAGE")
    if str(grant["c_user_id"]) == str(grantor_user_id):
        raise HTTPException(
            status_code=403,
            detail="Administrators cannot modify their own permission grants.",
        )
    await require_grant_authority(
        session,
        grantor_user_id,
        grant["page_key"],
        target_is_global=grant["page_key"] is None,
    )
    return dict(grant)


@router.get("/catalog")
async def read_permission_catalog(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return the unique active permission catalog to authorized permission administrators."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    await require_permission(session, str(current_user.id), "SECURITY.PERMISSION.MANAGE")

    authority = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc grant_row
                INNER JOIN pulsar.t_permission permission_row
                    ON permission_row.permission_id = grant_row.permission_id
                WHERE grant_row.c_user_id = :user_id
                  AND permission_row.permission_code = 'SECURITY.PERMISSION.GRANT'
                  AND permission_row.is_active IS TRUE
                  AND grant_row.is_active IS TRUE
                  AND grant_row.valid_from <= CURRENT_TIMESTAMP
                  AND (grant_row.valid_until IS NULL OR CURRENT_TIMESTAMP < grant_row.valid_until)
            )
            """
        ),
        {"user_id": str(current_user.id)},
    )
    if not bool(authority.scalar()):
        raise HTTPException(status_code=403, detail="Permission administration is not available to this user.")

    result = await session.execute(
        text(
            """
            SELECT permission_code, permission_title, permission_desc, permission_desc_fa, permission_icon
            FROM pulsar.t_permission
            WHERE is_active IS TRUE
            ORDER BY permission_code
            """
        )
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/pages")
async def read_manageable_pages(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return only pages that the caller may administer; global scope requires explicit confirmation."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    await require_permission(session, str(current_user.id), "SECURITY.PERMISSION.MANAGE")

    result = await session.execute(
        text(
            """
            SELECT DISTINCT
                dp.page_key,
                COALESCE(NULLIF(BTRIM(dp."Page_desc"::TEXT), ''), dp.page_key) AS page_title
            FROM pulsar.dynamic_page dp
            WHERE EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc admin_grant
                INNER JOIN pulsar.t_permission admin_permission
                    ON admin_permission.permission_id = admin_grant.permission_id
                WHERE admin_grant.c_user_id = :user_id
                  AND admin_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
                  AND admin_permission.is_active IS TRUE
                  AND admin_grant.is_active IS TRUE
                  AND admin_grant.valid_from <= CURRENT_TIMESTAMP
                  AND (admin_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < admin_grant.valid_until)
                  AND (
                        (admin_grant.page_key IS NULL AND admin_grant.global_confirmed IS TRUE)
                        OR admin_grant.page_key = dp.page_key
                  )
            )
            ORDER BY page_title, dp.page_key
            """
        ),
        {"user_id": str(current_user.id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/me")
async def read_my_permission_history(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return the authenticated user's permission grant history."""
    result = await session.execute(
        text(
            """
            SELECT
                grant_row.permit_id,
                permission_row.permission_code,
                permission_row.permission_title,
                permission_row.permission_desc,
                permission_row.permission_desc_fa,
                grant_row.page_key,
                grant_row.global_confirmed,
                grant_row.valid_from,
                grant_row.valid_until,
                grant_row.is_active,
                grant_row.granted_by,
                grantor_user.c_user_full_name AS granted_by_name,
                grantor_user.c_user_email AS granted_by_email,
                grant_row.granted_at,
                grant_row.revoked_by,
                revoker_user.c_user_full_name AS revoked_by_name,
                revoker_user.c_user_email AS revoked_by_email,
                grant_row.revoked_at,
                grant_row.grant_reason,
                (
                    permission_row.is_active IS TRUE
                    AND grant_row.is_active IS TRUE
                    AND grant_row.valid_from <= CURRENT_TIMESTAMP
                    AND (grant_row.valid_until IS NULL OR CURRENT_TIMESTAMP < grant_row.valid_until)
                    AND (grant_row.page_key IS NOT NULL OR grant_row.global_confirmed IS TRUE)
                ) AS is_effective
            FROM pulsar.t_permit_usracc grant_row
            INNER JOIN pulsar.t_permission permission_row
                ON permission_row.permission_id = grant_row.permission_id
            LEFT JOIN pulsar.t_user grantor_user
                ON grantor_user.c_user_id = grant_row.granted_by
            LEFT JOIN pulsar.t_user revoker_user
                ON revoker_user.c_user_id = grant_row.revoked_by
            WHERE grant_row.c_user_id = :user_id
            ORDER BY grant_row.granted_at DESC, grant_row.permit_id DESC
            """
        ),
        {"user_id": str(current_user.id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/users/lookup")
async def lookup_permission_target_users(
    query: str = Query(min_length=2, max_length=120),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Search active users only when the caller has permission-grant authority."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    await require_permission(session, str(current_user.id), "SECURITY.PERMISSION.MANAGE")

    authority = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc grant_row
                INNER JOIN pulsar.t_permission permission_row
                    ON permission_row.permission_id = grant_row.permission_id
                WHERE grant_row.c_user_id = :user_id
                  AND permission_row.permission_code = 'SECURITY.PERMISSION.GRANT'
                  AND permission_row.is_active IS TRUE
                  AND grant_row.is_active IS TRUE
                  AND grant_row.valid_from <= CURRENT_TIMESTAMP
                  AND (grant_row.valid_until IS NULL OR CURRENT_TIMESTAMP < grant_row.valid_until)
            )
            """
        ),
        {"user_id": str(current_user.id)},
    )
    if not bool(authority.scalar()):
        raise HTTPException(status_code=403, detail="Permission administration is not available to this user.")

    result = await session.execute(
        text(
            """
            SELECT c_user_id, c_user_email, c_user_full_name
            FROM pulsar.t_user
            WHERE c_user_active IS TRUE
              AND c_user_id <> :current_user_id
              AND (
                    c_user_email ILIKE :search
                    OR c_user_full_name ILIKE :search
                    OR CAST(c_user_id AS TEXT) ILIKE :search
              )
            ORDER BY c_user_full_name NULLS LAST, c_user_email
            LIMIT 20
            """
        ),
        {"current_user_id": str(current_user.id), "search": "%" + query.strip() + "%"},
    )
    return [
        {
            "c_user_id": str(row["c_user_id"]),
            "c_user_email": row["c_user_email"],
            "c_user_full_name": row["c_user_full_name"],
        }
        for row in result.mappings().all()
    ]


@router.get("/users/{user_id}/grants")
async def read_user_permission_history(
    user_id: UUID,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return grant history only within the caller's global or exact-page administration scope."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    await require_permission(session, str(current_user.id), "SECURITY.PERMISSION.MANAGE")

    if user_id == current_user.id:
        raise HTTPException(status_code=400, detail="Use /permissions/me to read your own permission history.")

    authority = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc admin_grant
                INNER JOIN pulsar.t_permission admin_permission
                    ON admin_permission.permission_id = admin_grant.permission_id
                WHERE admin_grant.c_user_id = :admin_user_id
                  AND admin_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
                  AND admin_permission.is_active IS TRUE
                  AND admin_grant.is_active IS TRUE
                  AND admin_grant.valid_from <= CURRENT_TIMESTAMP
                  AND (admin_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < admin_grant.valid_until)
            )
            """
        ),
        {"admin_user_id": str(current_user.id)},
    )
    if not bool(authority.scalar()):
        raise HTTPException(status_code=403, detail="Permission administration is not available to this user.")

    result = await session.execute(
        text(
            """
            SELECT
                grant_row.permit_id,
                permission_row.permission_code,
                permission_row.permission_title,
                permission_row.permission_desc,
                permission_row.permission_desc_fa,
                grant_row.page_key,
                grant_row.global_confirmed,
                grant_row.valid_from,
                grant_row.valid_until,
                grant_row.is_active,
                grant_row.granted_by,
                grantor_user.c_user_full_name AS granted_by_name,
                grantor_user.c_user_email AS granted_by_email,
                grant_row.granted_at,
                grant_row.revoked_by,
                revoker_user.c_user_full_name AS revoked_by_name,
                revoker_user.c_user_email AS revoked_by_email,
                grant_row.revoked_at,
                grant_row.grant_reason,
                (
                    permission_row.is_active IS TRUE
                    AND grant_row.is_active IS TRUE
                    AND grant_row.valid_from <= CURRENT_TIMESTAMP
                    AND (grant_row.valid_until IS NULL OR CURRENT_TIMESTAMP < grant_row.valid_until)
                    AND (grant_row.page_key IS NOT NULL OR grant_row.global_confirmed IS TRUE)
                ) AS is_effective
            FROM pulsar.t_permit_usracc grant_row
            INNER JOIN pulsar.t_permission permission_row
                ON permission_row.permission_id = grant_row.permission_id
            LEFT JOIN pulsar.t_user grantor_user
                ON grantor_user.c_user_id = grant_row.granted_by
            LEFT JOIN pulsar.t_user revoker_user
                ON revoker_user.c_user_id = grant_row.revoked_by
            WHERE grant_row.c_user_id = :target_user_id
              AND (
                    EXISTS (
                        SELECT 1
                        FROM pulsar.t_permit_usracc admin_grant
                        INNER JOIN pulsar.t_permission admin_permission
                            ON admin_permission.permission_id = admin_grant.permission_id
                        WHERE admin_grant.c_user_id = :admin_user_id
                          AND admin_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
                          AND admin_permission.is_active IS TRUE
                          AND admin_grant.page_key IS NULL
                          AND admin_grant.global_confirmed IS TRUE
                          AND admin_grant.is_active IS TRUE
                          AND admin_grant.valid_from <= CURRENT_TIMESTAMP
                          AND (admin_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < admin_grant.valid_until)
                    )
                    OR EXISTS (
                        SELECT 1
                        FROM pulsar.t_permit_usracc admin_grant
                        INNER JOIN pulsar.t_permission admin_permission
                            ON admin_permission.permission_id = admin_grant.permission_id
                        WHERE admin_grant.c_user_id = :admin_user_id
                          AND admin_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
                          AND admin_permission.is_active IS TRUE
                          AND admin_grant.page_key = grant_row.page_key
                          AND admin_grant.page_key IS NOT NULL
                          AND admin_grant.is_active IS TRUE
                          AND admin_grant.valid_from <= CURRENT_TIMESTAMP
                          AND (admin_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < admin_grant.valid_until)
                    )
              )
            ORDER BY grant_row.granted_at DESC, grant_row.permit_id DESC
            """
        ),
        {"target_user_id": str(user_id), "admin_user_id": str(current_user.id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.post("/grants", status_code=201)
async def create_permission_grant(
    payload: PermissionGrantCreate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Create one page-scoped or explicitly confirmed global permission grant."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    await require_permission(session, str(current_user.id), "SECURITY.PERMISSION.MANAGE")

    if payload.c_user_id == current_user.id:
        raise HTTPException(status_code=403, detail="Administrators cannot grant permissions to themselves.")

    await _ensure_active_target_user(session, payload.c_user_id)
    permission = await load_permission(session, payload.permission_code)

    if payload.page_key is not None:
        page_result = await session.execute(
            text(
                """
                SELECT page_key
                FROM pulsar.dynamic_page
                WHERE page_key = :page_key
                """
            ),
            {"page_key": payload.page_key},
        )
        if page_result.scalar_one_or_none() is None:
            raise HTTPException(status_code=404, detail="The target dynamic page was not found.")

    await require_grant_authority(
        session,
        str(current_user.id),
        payload.page_key,
        target_is_global=payload.page_key is None,
    )

    try:
        result = await session.execute(
            text(
                """
            INSERT INTO pulsar.t_permit_usracc
            (
                c_user_id,
                permission_id,
                page_key,
                global_confirmed,
                valid_from,
                valid_until,
                is_active,
                granted_by,
                granted_at,
                grant_reason
            )
            VALUES
            (
                :c_user_id,
                :permission_id,
                :page_key,
                :global_confirmed,
                :valid_from,
                :valid_until,
                TRUE,
                :granted_by,
                CURRENT_TIMESTAMP,
                :grant_reason
            )
            RETURNING permit_id
                """
            ),
            {
                "c_user_id": str(payload.c_user_id),
                "permission_id": permission["permission_id"],
                "page_key": payload.page_key,
                "global_confirmed": payload.global_confirmed,
                "valid_from": payload.valid_from,
                "valid_until": payload.valid_until,
                "granted_by": str(current_user.id),
                "grant_reason": payload.grant_reason,
            },
        )
        permit_id = result.scalar_one()
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        if "uq_permit_usracc_global" in str(exc.orig) or "uq_permit_usracc_page" in str(exc.orig):
            raise HTTPException(
                status_code=409,
                detail="This permission is already actively assigned to the user in the selected scope.",
            ) from exc
        raise
    return {
        "permit_id": permit_id,
        "c_user_id": str(payload.c_user_id),
        "permission_code": permission["permission_code"],
        "page_key": payload.page_key,
        "global_confirmed": payload.global_confirmed,
        "granted_by": str(current_user.id),
    }


@router.patch("/grants/{permit_id}")
async def update_permission_grant(
    permit_id: int,
    payload: PermissionGrantUpdate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Update grant validity or status without changing its original scope."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    grant = await _load_grant_for_management(session, permit_id, str(current_user.id))
    changes = payload.model_dump(exclude_unset=True)
    if not changes:
        raise HTTPException(status_code=422, detail="No grant changes were supplied.")

    valid_from = changes.get("valid_from", grant["valid_from"])
    valid_until = changes.get("valid_until", grant["valid_until"])
    if valid_from.tzinfo is None:
        raise HTTPException(status_code=422, detail="valid_from must include a timezone.")
    if valid_until is not None and (valid_until.tzinfo is None or valid_until <= valid_from):
        raise HTTPException(status_code=422, detail="valid_until must be later than valid_from.")

    is_active = changes.get("is_active", grant["is_active"])
    if is_active is None:
        raise HTTPException(status_code=422, detail="is_active must be true or false.")

    if (
        grant["page_key"] is None
        and grant["is_active"] is False
        and is_active is True
    ):
        raise HTTPException(
            status_code=409,
            detail="A revoked global grant cannot be reactivated. Create a new grant with explicit global confirmation.",
        )

    if "is_active" in changes:
        revoked_by = None if is_active else str(current_user.id)
        revoked_at = None if is_active else datetime.now(timezone.utc)
    else:
        revoked_by = grant["revoked_by"]
        revoked_at = grant["revoked_at"]

    try:
        await session.execute(
            text(
                """
            UPDATE pulsar.t_permit_usracc
            SET valid_from = :valid_from,
                valid_until = :valid_until,
                is_active = :is_active,
                grant_reason = :grant_reason,
                revoked_by = :revoked_by,
                revoked_at = :revoked_at
            WHERE permit_id = :permit_id
                """
            ),
            {
                "valid_from": valid_from,
                "valid_until": valid_until,
                "is_active": is_active,
                "grant_reason": changes.get("grant_reason", grant["grant_reason"]),
                "revoked_by": revoked_by,
                "revoked_at": revoked_at,
                "permit_id": permit_id,
            },
        )
        await session.commit()
    except IntegrityError as exc:
        await session.rollback()
        if "uq_permit_usracc_global" in str(exc.orig) or "uq_permit_usracc_page" in str(exc.orig):
            raise HTTPException(
                status_code=409,
                detail="An active assignment already exists for this user, permission, and scope.",
            ) from exc
        raise
    return {"permit_id": permit_id, "is_active": is_active, "revoked_by": revoked_by, "revoked_at": revoked_at}


@router.delete("/grants/{permit_id}", status_code=200)
async def revoke_permission_grant(
    permit_id: int,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Revoke one grant while preserving its audit history."""
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    await _load_grant_for_management(session, permit_id, str(current_user.id))
    await session.execute(
        text(
            """
            UPDATE pulsar.t_permit_usracc
            SET is_active = FALSE,
                revoked_by = :revoked_by,
                revoked_at = CURRENT_TIMESTAMP
            WHERE permit_id = :permit_id
              AND is_active IS TRUE
            """
        ),
        {"revoked_by": str(current_user.id), "permit_id": permit_id},
    )
    await session.commit()
    return {"permit_id": permit_id, "is_active": False, "revoked_by": str(current_user.id)}
