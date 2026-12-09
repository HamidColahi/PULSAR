# ===============================================
# File: backend/navigation/routes.py
# Description: Metadata-driven navigation and user preferences API
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.auth.dependencies import get_current_user
from general.user.schemas.user import UserProfileResponse


router = APIRouter(
    prefix="/navigation",
    tags=["Navigation"],
)


class FavoriteUpdate(BaseModel):
    is_favorite: bool


async def _ensure_page_access(
    session: AsyncSession,
    user_id: str,
    page_key: str,
    *,
    allow_subpages: bool = False,
) -> None:
    result = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_page_usracc ua
                WHERE ua.c_user_id = :user_id
                  AND ua.page_key = :page_key
                  AND ua.c_page_state = 'active'
                  AND ua.c_page_view IS TRUE
                  AND (
                        CAST(:allow_subpages AS BOOLEAN) IS TRUE
                        OR pulsar.get_page_type(ua.page_key) IN ('O', 'RG')
                  )
                  AND (
                        ua.c_page_acc_start IS NULL
                        OR CURRENT_TIMESTAMP >= ua.c_page_acc_start
                  )
                  AND (
                        ua.c_page_acc_end IS NULL
                        OR CURRENT_TIMESTAMP <= ua.c_page_acc_end
                  )
            )
            """
        ),
        {
            "user_id": user_id,
            "page_key": page_key,
            "allow_subpages": allow_subpages,
        },
    )
    if not bool(result.scalar()):
        raise HTTPException(
            status_code=403,
            detail="The requested page is not available to this user.",
        )


@router.get("")
async def get_navigation(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Return active navigation metadata filtered by effective page-view access."""
    user_id = str(current_user.id)

    group_result = await session.execute(
        text(
            """
            SELECT
                c_group_id,
                c_group_code,
                c_parent_group_id,
                c_title,
                c_icon,
                c_order
            FROM pulsar.t_navigation_group
            WHERE c_state = 'active'
            ORDER BY c_order, c_title
            """
        )
    )
    group_rows = [dict(row) for row in group_result.mappings().all()]

    page_result = await session.execute(
        text(
            """
            SELECT
                ua.page_key,
                pulsar.get_page_level(ua.page_key) AS page_level,
                COALESCE(
                    NULLIF(BTRIM(ni.c_title), ''),
                    NULLIF(BTRIM(dp."Page_desc"::text), ''),
                    ua.page_key
                ) AS title,
                COALESCE(ni.c_icon, 'file-text') AS icon,
                COALESCE(ni.c_order, 9990) AS item_order,
                COALESCE(ni.c_group_id, general_group.c_group_id) AS group_id
            FROM pulsar.t_page_usracc ua
            LEFT JOIN pulsar.dynamic_page dp
                ON dp.page_key = ua.page_key
            LEFT JOIN LATERAL (
                SELECT item.c_group_id, item.c_title, item.c_icon, item.c_order
                FROM pulsar.t_navigation_item item
                WHERE item.page_key = ua.page_key
                  AND item.c_state = 'active'
                  AND EXISTS (
                      SELECT 1
                      FROM pulsar.t_navigation_group active_group
                      WHERE active_group.c_group_id = item.c_group_id
                        AND active_group.c_state = 'active'
                  )
                ORDER BY item.c_order, item.c_navigation_item_id
                LIMIT 1
            ) ni ON TRUE
            CROSS JOIN LATERAL (
                SELECT c_group_id
                FROM pulsar.t_navigation_group
                WHERE c_group_code = 'GENERAL'
                  AND c_state = 'active'
                LIMIT 1
            ) general_group
            WHERE ua.c_user_id = :user_id
              AND ua.c_page_state = 'active'
              AND ua.c_page_view IS TRUE
              AND pulsar.get_page_type(ua.page_key) IN ('O', 'RG')
              AND (
                    ua.c_page_acc_start IS NULL
                    OR CURRENT_TIMESTAMP >= ua.c_page_acc_start
              )
              AND (
                    ua.c_page_acc_end IS NULL
                    OR CURRENT_TIMESTAMP <= ua.c_page_acc_end
              )
            ORDER BY group_id, item_order, title, ua.page_key
            """
        ),
        {"user_id": user_id},
    )
    page_rows = [dict(row) for row in page_result.mappings().all()]

    favorite_result = await session.execute(
        text(
            """
            SELECT page_key
            FROM pulsar.t_user_navigation_favorite
            WHERE c_user_id = CAST(:user_id AS uuid)
            """
        ),
        {"user_id": user_id},
    )
    favorites = {row["page_key"] for row in favorite_result.mappings().all()}

    recent_result = await session.execute(
        text(
            """
            SELECT
                recent.page_key,
                recent.c_last_opened_at,
                recent.c_open_count,
                pulsar.get_page_level(ua.page_key) AS page_level,
                COALESCE(
                    NULLIF(BTRIM(ni.c_title), ''),
                    NULLIF(BTRIM(dp."Page_desc"::text), ''),
                    ua.page_key
                ) AS title,
                COALESCE(ni.c_icon, 'file-text') AS icon,
                COALESCE(ni.c_order, 9990) AS item_order,
                COALESCE(ni.c_group_id, general_group.c_group_id) AS group_id
            FROM pulsar.t_user_navigation_recent recent
            INNER JOIN pulsar.t_page_usracc ua
                ON ua.c_user_id = recent.c_user_id
               AND ua.page_key = recent.page_key
            LEFT JOIN pulsar.dynamic_page dp
                ON dp.page_key = ua.page_key
            LEFT JOIN LATERAL (
                SELECT item.c_group_id, item.c_title, item.c_icon, item.c_order
                FROM pulsar.t_navigation_item item
                WHERE item.page_key = ua.page_key
                  AND item.c_state = 'active'
                  AND EXISTS (
                      SELECT 1
                      FROM pulsar.t_navigation_group active_group
                      WHERE active_group.c_group_id = item.c_group_id
                        AND active_group.c_state = 'active'
                  )
                ORDER BY item.c_order, item.c_navigation_item_id
                LIMIT 1
            ) ni ON TRUE
            CROSS JOIN LATERAL (
                SELECT c_group_id
                FROM pulsar.t_navigation_group
                WHERE c_group_code = 'GENERAL'
                  AND c_state = 'active'
                LIMIT 1
            ) general_group
            WHERE recent.c_user_id = CAST(:user_id AS uuid)
              AND ua.c_page_state = 'active'
              AND ua.c_page_view IS TRUE
              AND (
                    ua.c_page_acc_start IS NULL
                    OR CURRENT_TIMESTAMP >= ua.c_page_acc_start
              )
              AND (
                    ua.c_page_acc_end IS NULL
                    OR CURRENT_TIMESTAMP <= ua.c_page_acc_end
              )
            ORDER BY recent.c_last_opened_at DESC
            LIMIT 12
            """
        ),
        {"user_id": user_id},
    )
    recent_rows = [dict(row) for row in recent_result.mappings().all()]

    for page in page_rows:
        page["is_favorite"] = page["page_key"] in favorites

    groups_by_id = {}
    for row in group_rows:
        group = {
            "group_id": row["c_group_id"],
            "group_code": row["c_group_code"],
            "parent_group_id": row["c_parent_group_id"],
            "title": row["c_title"],
            "icon": row["c_icon"] or "folder",
            "items": [],
            "children": [],
        }
        groups_by_id[row["c_group_id"]] = group

    roots = []
    for group in groups_by_id.values():
        parent_id = group["parent_group_id"]
        if parent_id in groups_by_id:
            groups_by_id[parent_id]["children"].append(group)
        else:
            roots.append(group)

    for page in page_rows:
        group = groups_by_id.get(page["group_id"])
        if group is not None:
            group["items"].append(page)

    recent = [
        {
            "page_key": row["page_key"],
            "page_level": row["page_level"],
            "title": row["title"],
            "icon": row["icon"],
            "item_order": row["item_order"],
            "group_id": row["group_id"],
            "last_opened_at": row["c_last_opened_at"],
            "open_count": row["c_open_count"],
        }
        for row in recent_rows
    ]

    return {
        "groups": roots,
        "favorites": [
            page for page in page_rows
            if page["is_favorite"]
        ],
        "recent": recent,
        "page_count": len(page_rows),
    }


@router.put("/favorites/{page_key}")
async def update_favorite(
    page_key: str,
    payload: FavoriteUpdate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Add or remove a favorite only for a page the caller can currently view."""
    user_id = str(current_user.id)
    await _ensure_page_access(session, user_id, page_key)

    if payload.is_favorite:
        await session.execute(
            text(
                """
                INSERT INTO pulsar.t_user_navigation_favorite
                    (c_user_id, page_key)
                VALUES (CAST(:user_id AS uuid), :page_key)
                ON CONFLICT (c_user_id, page_key) DO NOTHING
                """
            ),
            {"user_id": user_id, "page_key": page_key},
        )
    else:
        await session.execute(
            text(
                """
                DELETE FROM pulsar.t_user_navigation_favorite
                WHERE c_user_id = CAST(:user_id AS uuid)
                  AND page_key = :page_key
                """
            ),
            {"user_id": user_id, "page_key": page_key},
        )

    await session.commit()
    return {"page_key": page_key, "is_favorite": payload.is_favorite}


@router.post("/recent/{page_key}")
async def record_recent_page(
    page_key: str,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Record a visit only after verifying current page-view access."""
    user_id = str(current_user.id)
    await _ensure_page_access(
        session,
        user_id,
        page_key,
        allow_subpages=True,
    )

    await session.execute(
        text(
            """
            INSERT INTO pulsar.t_user_navigation_recent AS recent_row
                (c_user_id, page_key, c_last_opened_at, c_open_count)
            VALUES (CAST(:user_id AS uuid), :page_key, CURRENT_TIMESTAMP, 1)
            ON CONFLICT (c_user_id, page_key)
            DO UPDATE SET
                c_last_opened_at = EXCLUDED.c_last_opened_at,
                c_open_count = recent_row.c_open_count + 1
            """
        ),
        {"user_id": user_id, "page_key": page_key},
    )
    await session.commit()
    return {"page_key": page_key, "recorded": True}
