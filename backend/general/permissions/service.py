# ===============================================
# File: backend/general/permissions/service.py
# Description: Global and page-scoped PULSAR permission authorization
# Modified: 2026-12-12 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from typing import Any

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


async def require_page_view_access(
    session: AsyncSession,
    user_id: str,
    page_key: str,
) -> dict[str, Any]:
    """Require active, time-valid page view access for the authenticated user."""
    result = await session.execute(
        text(
            """
            SELECT
                page_key,
                c_page_view,
                c_page_insert,
                c_page_update,
                c_page_delete
            FROM pulsar.t_page_usracc
            WHERE c_user_id = :user_id
              AND page_key = :page_key
              AND c_page_state = 'active'
              AND c_page_view IS TRUE
              AND CURRENT_TIMESTAMP >= COALESCE(c_page_acc_start, '-infinity'::timestamptz)
              AND CURRENT_TIMESTAMP <= COALESCE(c_page_acc_end, 'infinity'::timestamptz)
            LIMIT 1
            """
        ),
        {"user_id": str(user_id), "page_key": page_key},
    )
    access = result.mappings().first()
    if access is None:
        raise HTTPException(
            status_code=403,
            detail="You do not have active view access to this page.",
        )
    return dict(access)


async def has_permission(
    session: AsyncSession,
    user_id: str,
    permission_code: str,
    page_key: str | None = None,
) -> bool:
    """Resolve a global or exact-page grant; missing page context never implies global access."""
    result = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc grant_row
                INNER JOIN pulsar.t_permission permission_row
                    ON permission_row.permission_id = grant_row.permission_id
                WHERE grant_row.c_user_id = :user_id
                  AND permission_row.permission_code = :permission_code
                  AND permission_row.is_active IS TRUE
                  AND grant_row.is_active IS TRUE
                  AND grant_row.valid_from <= CURRENT_TIMESTAMP
                  AND (
                        grant_row.valid_until IS NULL
                        OR CURRENT_TIMESTAMP < grant_row.valid_until
                  )
                  AND (
                        (
                            grant_row.page_key IS NULL
                            AND grant_row.global_confirmed IS TRUE
                        )
                        OR (
                            CAST(:page_key AS TEXT) IS NOT NULL
                            AND grant_row.page_key = CAST(:page_key AS TEXT)
                        )
                  )
            )
            """
        ),
        {
            "user_id": str(user_id),
            "permission_code": permission_code,
            "page_key": page_key,
        },
    )
    return bool(result.scalar())


async def require_permission(
    session: AsyncSession,
    user_id: str,
    permission_code: str,
    page_key: str | None = None,
) -> None:
    """Raise HTTP 403 unless the user holds the requested effective permission."""
    if not await has_permission(session, user_id, permission_code, page_key):
        raise HTTPException(
            status_code=403,
            detail={
                "message": "Required permission is not assigned or is not currently valid.",
                "permission_code": permission_code,
                "page_key": page_key,
            },
        )


async def load_permission(
    session: AsyncSession,
    permission_code: str,
    *,
    for_update: bool = False,
) -> dict[str, Any]:
    """Load one active catalog definition by its unique permission code."""
    query = """
        SELECT permission_id, permission_code, permission_title,
               permission_desc, is_active
        FROM pulsar.t_permission
        WHERE permission_code = :permission_code
    """
    if for_update:
        query += " FOR UPDATE"
    result = await session.execute(text(query), {"permission_code": permission_code})
    permission = result.mappings().first()
    if permission is None:
        raise HTTPException(status_code=404, detail="Permission definition was not found.")
    if not permission["is_active"]:
        raise HTTPException(status_code=409, detail="The permission definition is inactive.")
    return dict(permission)


async def require_grant_authority(
    session: AsyncSession,
    grantor_user_id: str,
    target_page_key: str | None,
    *,
    target_is_global: bool = False,
) -> None:
    """
    Require an effective SECURITY.PERMISSION.GRANT assignment.
    Global administrators can manage all page grants and explicitly confirmed global grants.
    Page administrators can manage grants for their exact page only.
    """
    result = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc admin_grant
                INNER JOIN pulsar.t_permission admin_permission
                    ON admin_permission.permission_id = admin_grant.permission_id
                WHERE admin_grant.c_user_id = :grantor_user_id
                  AND admin_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
                  AND admin_permission.is_active IS TRUE
                  AND admin_grant.is_active IS TRUE
                  AND admin_grant.valid_from <= CURRENT_TIMESTAMP
                  AND (
                        admin_grant.valid_until IS NULL
                        OR CURRENT_TIMESTAMP < admin_grant.valid_until
                  )
                  AND (
                        (
                            admin_grant.page_key IS NULL
                            AND admin_grant.global_confirmed IS TRUE
                        )
                        OR (
                            :target_page_key IS NOT NULL
                            AND admin_grant.page_key = :target_page_key
                            AND :target_is_global IS FALSE
                        )
                  )
            )
            """
        ),
        {
            "grantor_user_id": str(grantor_user_id),
            "target_page_key": target_page_key,
            "target_is_global": target_is_global,
        },
    )
    if not bool(result.scalar()):
        raise HTTPException(
            status_code=403,
            detail="You are not authorized to manage permission grants in this scope.",
        )
