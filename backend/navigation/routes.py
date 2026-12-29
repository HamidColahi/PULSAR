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
                  AND pulsar.get_page_type(ua.page_key) IN ('O', 'RG')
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
                COALESCE(ni.c_group_id, general_group.c_group_id) AS group_id,
                ni.c_action_key AS action_key,
                ni.c_route_path AS route_path,
                (ni.c_action_key IS NOT NULL) AS is_action
            FROM pulsar.t_page_usracc ua
            LEFT JOIN pulsar.dynamic_page dp
                ON dp.page_key = ua.page_key
            LEFT JOIN LATERAL (
                SELECT item.c_group_id, item.c_title, item.c_icon, item.c_order,
                       item.c_action_key, item.c_route_path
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

    action_result = await session.execute(
        text(
            """
            SELECT
                item.page_key,
                NULL::integer AS page_level,
                COALESCE(NULLIF(BTRIM(item.c_title), ''), item.c_action_key) AS title,
                COALESCE(item.c_icon, 'settings') AS icon,
                item.c_order AS item_order,
                item.c_group_id AS group_id,
                item.c_action_key AS action_key,
                item.c_route_path AS route_path,
                TRUE AS is_action
            FROM pulsar.t_navigation_item AS item
            INNER JOIN pulsar.t_navigation_group AS nav_group
                ON nav_group.c_group_id = item.c_group_id
               AND nav_group.c_state = 'active'
            WHERE item.c_state = 'active'
              AND item.c_action_key IS NOT NULL
              AND item.page_key IS NOT NULL
              AND pulsar.get_page_type(item.page_key) IN ('O', 'RG')
              AND (
                    (
                        item.c_permission_code IS NOT NULL
                        AND EXISTS (
                            SELECT 1
                            FROM pulsar.t_permit_usracc AS grant_row
                            INNER JOIN pulsar.t_permission AS permission_row
                                ON permission_row.permission_id = grant_row.permission_id
                            WHERE grant_row.c_user_id = :user_id
                              AND permission_row.permission_code = item.c_permission_code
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
                                    OR grant_row.page_key = item.page_key
                              )
                        )
                    )
                    OR (
                        item.c_access_page_key IS NOT NULL
                        AND EXISTS (
                            SELECT 1
                            FROM pulsar.t_page_usracc AS access_row
                            WHERE access_row.c_user_id = :user_id
                              AND access_row.page_key = item.c_access_page_key
                              AND access_row.c_page_state = 'active'
                              AND access_row.c_page_view IS TRUE
                              AND CURRENT_TIMESTAMP >= COALESCE(
                                    access_row.c_page_acc_start,
                                    '-infinity'::timestamptz
                              )
                              AND CURRENT_TIMESTAMP <= COALESCE(
                                    access_row.c_page_acc_end,
                                    'infinity'::timestamptz
                              )
                        )
                    )
              )
            ORDER BY item.c_order, title, item.page_key
            """
        ),
        {"user_id": user_id},
    )
    page_rows.extend(dict(row) for row in action_result.mappings().all())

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
              AND pulsar.get_page_type(ua.page_key) IN ('O', 'RG')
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


async def _get_accessible_page_type(
    session: AsyncSession,
    user_id: str,
    page_key: str,
) -> str:
    """Return the page type when the caller has active page-view access."""
    result = await session.execute(
        text(
            """
            SELECT pulsar.get_page_type(ua.page_key)
            FROM pulsar.t_page_usracc ua
            WHERE ua.c_user_id = :user_id
              AND ua.page_key = :page_key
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
            LIMIT 1
            """
        ),
        {"user_id": user_id, "page_key": page_key},
    )
    page_type = result.scalar()
    if not page_type:
        raise HTTPException(
            status_code=403,
            detail="The requested page is not available to this user.",
        )
    return str(page_type)


@router.post("/recent/{page_key}")
async def record_recent_page(
    page_key: str,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Record dashboard pages; safely ignore authorized subpage visits."""
    user_id = str(current_user.id)
    page_type = await _get_accessible_page_type(session, user_id, page_key)

    if page_type not in ("O", "RG"):
        return {
            "page_key": page_key,
            "recorded": False,
            "reason": "not_dashboard_page",
        }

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


# ============================================================
# Navigation Management
# ============================================================

from pydantic import BaseModel, Field


class NavigationGroupPayload(BaseModel):
    group_code: str = Field(min_length=2, max_length=80, pattern=r"^[A-Z0-9_]+$")
    title: str = Field(min_length=1, max_length=160)
    icon: str = Field(default="folder", min_length=1, max_length=80)
    parent_group_id: int | None = None
    ordering: int = 100
    state: str = "active"


class NavigationItemPayload(BaseModel):
    page_key: str = Field(min_length=1, max_length=160)
    group_id: int
    title: str | None = Field(default=None, max_length=160)
    icon: str = Field(default="file-text", min_length=1, max_length=80)
    ordering: int = 100
    state: str = "active"


class NavigationItemGroupPayload(BaseModel):
    group_id: int


async def _ensure_navigation_manager(
    session: AsyncSession,
    user_id: str,
) -> None:
    result = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_permit_usracc grant_row
                INNER JOIN pulsar.t_permission permission_row
                    ON permission_row.permission_id = grant_row.permission_id
                WHERE grant_row.c_user_id = CAST(:user_id AS uuid)
                  AND permission_row.permission_code = 'NAVIGATION.MANAGE'
                  AND permission_row.is_active IS TRUE
                  AND grant_row.is_active IS TRUE
                  AND grant_row.valid_from <= CURRENT_TIMESTAMP
                  AND (grant_row.valid_until IS NULL OR CURRENT_TIMESTAMP < grant_row.valid_until)
                  AND grant_row.page_key IS NULL
                  AND grant_row.global_confirmed IS TRUE
            )
            """
        ),
        {"user_id": user_id},
    )
    if not bool(result.scalar()):
        raise HTTPException(status_code=403, detail="Navigation management access is not granted.")


def _validate_navigation_state(state: str) -> str:
    normalized = str(state or "").strip().lower()
    if normalized not in {"active", "inactive"}:
        raise HTTPException(status_code=422, detail="State must be active or inactive.")
    return normalized


@router.get("/admin/catalog")
async def get_navigation_admin_catalog(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    user_id = str(current_user.id)
    await _ensure_navigation_manager(session, user_id)

    groups_result = await session.execute(
        text(
            """
            SELECT c_group_id, c_group_code, c_parent_group_id, c_title,
                   c_icon, c_order, c_state
            FROM pulsar.t_navigation_group
            ORDER BY c_order, c_title, c_group_id
            """
        )
    )
    items_result = await session.execute(
        text(
            """
            SELECT item.c_navigation_item_id, item.page_key, item.c_group_id,
                   item.c_title, item.c_icon, item.c_order, item.c_state,
                   COALESCE(NULLIF(BTRIM(dp."Page_desc"::text), ''), item.page_key) AS physical_page_title,
                   group_row.c_title AS group_title
            FROM pulsar.t_navigation_item item
            LEFT JOIN pulsar.dynamic_page dp ON dp.page_key = item.page_key
            LEFT JOIN pulsar.t_navigation_group group_row
                ON group_row.c_group_id = item.c_group_id
            WHERE item.c_action_key IS NULL
              AND dp.page_type = 'O'
            ORDER BY item.c_order, physical_page_title, item.page_key
            """
        )
    )
    pages_result = await session.execute(
        text(
            """
            SELECT page_key,
                   COALESCE(NULLIF(BTRIM("Page_desc"::text), ''), page_key) AS physical_page_title
            FROM pulsar.dynamic_page
            WHERE page_type = 'O'
            ORDER BY physical_page_title, page_key
            """
        )
    )
    return {
        "groups": [dict(row) for row in groups_result.mappings().all()],
        "items": [dict(row) for row in items_result.mappings().all()],
        "pages": [dict(row) for row in pages_result.mappings().all()],
    }


@router.post("/admin/groups")
async def create_navigation_group(
    payload: NavigationGroupPayload,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _ensure_navigation_manager(session, str(current_user.id))
    state = _validate_navigation_state(payload.state)
    if payload.parent_group_id is not None:
        parent = await session.execute(
            text("SELECT 1 FROM pulsar.t_navigation_group WHERE c_group_id = :group_id AND c_state = 'active'"),
            {"group_id": payload.parent_group_id},
        )
        if parent.scalar() is None:
            raise HTTPException(status_code=404, detail="Parent navigation group was not found.")
    result = await session.execute(
        text(
            """
            INSERT INTO pulsar.t_navigation_group
                (c_group_code, c_parent_group_id, c_title, c_icon, c_order, c_state)
            VALUES (:group_code, :parent_group_id, :title, :icon, :ordering, :state)
            RETURNING c_group_id
            """
        ),
        {
            "group_code": payload.group_code.strip().upper(),
            "parent_group_id": payload.parent_group_id,
            "title": payload.title.strip(),
            "icon": payload.icon.strip(),
            "ordering": payload.ordering,
            "state": state,
        },
    )
    group_id = result.scalar_one()
    await session.commit()
    return {"group_id": group_id}


@router.put("/admin/groups/{group_id}")
async def update_navigation_group(
    group_id: int,
    payload: NavigationGroupPayload,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _ensure_navigation_manager(session, str(current_user.id))
    protected_group = await session.execute(
        text("SELECT c_group_code FROM pulsar.t_navigation_group WHERE c_group_id = :group_id"),
        {"group_id": group_id},
    )
    existing_code = protected_group.scalar()
    if existing_code is None:
        raise HTTPException(status_code=404, detail="Navigation group was not found.")
    if str(existing_code).upper() == "GENERAL":
        if payload.group_code.strip().upper() != "GENERAL" or payload.parent_group_id is not None or str(payload.state).strip().lower() != "active":
            raise HTTPException(status_code=409, detail="The GENERAL fallback group must remain active, root-level, and retain its reserved code.")
    state = _validate_navigation_state(payload.state)
    if state == "inactive":
        active_usage = await session.execute(
            text(
                """
                SELECT
                    EXISTS (SELECT 1 FROM pulsar.t_navigation_group WHERE c_parent_group_id = :group_id AND c_state = 'active')
                    OR EXISTS (SELECT 1 FROM pulsar.t_navigation_item WHERE c_group_id = :group_id AND c_state = 'active')
                """
            ),
            {"group_id": group_id},
        )
        if bool(active_usage.scalar()):
            raise HTTPException(status_code=409, detail="Move or deactivate active child groups and navigation items first.")
    if payload.parent_group_id == group_id:
        raise HTTPException(status_code=422, detail="A navigation group cannot be its own parent.")
    if payload.parent_group_id is not None:
        parent_exists = await session.execute(
            text("SELECT 1 FROM pulsar.t_navigation_group WHERE c_group_id = :parent_id AND c_state = 'active'"),
            {"parent_id": payload.parent_group_id},
        )
        if parent_exists.scalar() is None:
            raise HTTPException(status_code=404, detail="Active parent navigation group was not found.")
        parent = await session.execute(
            text(
                """
                WITH RECURSIVE descendants AS (
                    SELECT c_group_id FROM pulsar.t_navigation_group WHERE c_group_id = :group_id
                    UNION ALL
                    SELECT child.c_group_id
                    FROM pulsar.t_navigation_group child
                    JOIN descendants parent ON child.c_parent_group_id = parent.c_group_id
                )
                SELECT EXISTS (SELECT 1 FROM descendants WHERE c_group_id = :parent_id)
                """
            ),
            {"group_id": group_id, "parent_id": payload.parent_group_id},
        )
        if bool(parent.scalar()):
            raise HTTPException(status_code=422, detail="A group cannot be moved below one of its descendants.")
    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_navigation_group
            SET c_group_code = :group_code,
                c_parent_group_id = :parent_group_id,
                c_title = :title,
                c_icon = :icon,
                c_order = :ordering,
                c_state = :state
            WHERE c_group_id = :group_id
            """
        ),
        {
            "group_id": group_id,
            "group_code": payload.group_code.strip().upper(),
            "parent_group_id": payload.parent_group_id,
            "title": payload.title.strip(),
            "icon": payload.icon.strip(),
            "ordering": payload.ordering,
            "state": state,
        },
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=404, detail="Navigation group was not found.")
    await session.commit()
    return {"group_id": group_id, "updated": True}


@router.delete("/admin/groups/{group_id}")
async def deactivate_navigation_group(
    group_id: int,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _ensure_navigation_manager(session, str(current_user.id))
    group_code_result = await session.execute(
        text("SELECT c_group_code FROM pulsar.t_navigation_group WHERE c_group_id = :group_id"),
        {"group_id": group_id},
    )
    group_code = group_code_result.scalar()
    if group_code is None:
        raise HTTPException(status_code=404, detail="Navigation group was not found.")
    if str(group_code).upper() == "GENERAL":
        raise HTTPException(status_code=409, detail="The GENERAL fallback group cannot be deactivated.")
    usage = await session.execute(
        text(
            """
            SELECT
                EXISTS (SELECT 1 FROM pulsar.t_navigation_group WHERE c_parent_group_id = :group_id AND c_state = 'active')
                OR EXISTS (SELECT 1 FROM pulsar.t_navigation_item WHERE c_group_id = :group_id AND c_state = 'active')
            """
        ),
        {"group_id": group_id},
    )
    if bool(usage.scalar()):
        raise HTTPException(status_code=409, detail="Move or deactivate active child groups and navigation items first.")
    result = await session.execute(
        text("UPDATE pulsar.t_navigation_group SET c_state = 'inactive' WHERE c_group_id = :group_id"),
        {"group_id": group_id},
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=404, detail="Navigation group was not found.")
    await session.commit()
    return {"group_id": group_id, "deactivated": True}


@router.post("/admin/items")
async def create_navigation_item(
    payload: NavigationItemPayload,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _ensure_navigation_manager(session, str(current_user.id))
    state = _validate_navigation_state(payload.state)
    page_result = await session.execute(
        text("SELECT 1 FROM pulsar.dynamic_page WHERE page_key = :page_key"),
        {"page_key": payload.page_key.strip()},
    )
    if page_result.scalar() is None:
        raise HTTPException(status_code=404, detail="Dynamic page was not found.")
    group_result = await session.execute(
        text("SELECT 1 FROM pulsar.t_navigation_group WHERE c_group_id = :group_id AND c_state = 'active'"),
        {"group_id": payload.group_id},
    )
    if group_result.scalar() is None:
        raise HTTPException(status_code=404, detail="Navigation group was not found.")
    existing = await session.execute(
        text(
            """
            SELECT c_navigation_item_id
            FROM pulsar.t_navigation_item
            WHERE page_key = :page_key AND c_action_key IS NULL
            ORDER BY c_navigation_item_id
            LIMIT 1
            """
        ),
        {"page_key": payload.page_key.strip()},
    )
    existing_id = existing.scalar()
    if existing_id is not None:
        raise HTTPException(status_code=409, detail="This page already has a navigation item. Edit the existing item.")
    result = await session.execute(
        text(
            """
            INSERT INTO pulsar.t_navigation_item
                (page_key, c_group_id, c_title, c_icon, c_order, c_state)
            VALUES (:page_key, :group_id, :title, :icon, :ordering, :state)
            RETURNING c_navigation_item_id
            """
        ),
        {
            "page_key": payload.page_key.strip(),
            "group_id": payload.group_id,
            "title": payload.title.strip() if payload.title else None,
            "icon": payload.icon.strip(),
            "ordering": payload.ordering,
            "state": state,
        },
    )
    item_id = result.scalar_one()
    await session.commit()
    return {"navigation_item_id": item_id}


@router.put("/admin/items/{item_id}")
async def update_navigation_item(
    item_id: int,
    payload: NavigationItemPayload,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _ensure_navigation_manager(session, str(current_user.id))
    state = _validate_navigation_state(payload.state)
    page_result = await session.execute(
        text("SELECT 1 FROM pulsar.dynamic_page WHERE page_key = :page_key"),
        {"page_key": payload.page_key.strip()},
    )
    if page_result.scalar() is None:
        raise HTTPException(status_code=404, detail="Dynamic page was not found.")
    group_result = await session.execute(
        text("SELECT 1 FROM pulsar.t_navigation_group WHERE c_group_id = :group_id AND c_state = 'active'"),
        {"group_id": payload.group_id},
    )
    if group_result.scalar() is None:
        raise HTTPException(status_code=404, detail="Navigation group was not found.")
    duplicate = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1 FROM pulsar.t_navigation_item
                WHERE page_key = :page_key
                  AND c_action_key IS NULL
                  AND c_navigation_item_id <> :item_id
            )
            """
        ),
        {"page_key": payload.page_key.strip(), "item_id": item_id},
    )
    if bool(duplicate.scalar()):
        raise HTTPException(status_code=409, detail="This page already has another navigation item.")
    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_navigation_item
            SET page_key = :page_key,
                c_group_id = :group_id,
                c_title = :title,
                c_icon = :icon,
                c_order = :ordering,
                c_state = :state
            WHERE c_navigation_item_id = :item_id
              AND c_action_key IS NULL
            """
        ),
        {
            "item_id": item_id,
            "page_key": payload.page_key.strip(),
            "group_id": payload.group_id,
            "title": payload.title.strip() if payload.title else None,
            "icon": payload.icon.strip(),
            "ordering": payload.ordering,
            "state": state,
        },
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=404, detail="Navigation item was not found.")
    await session.commit()
    return {"navigation_item_id": item_id, "updated": True}


@router.patch("/admin/items/{item_id}/group")
async def update_navigation_item_group(
    item_id: int,
    payload: NavigationItemGroupPayload,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Move a root-page navigation item to another active group."""
    await _ensure_navigation_manager(session, str(current_user.id))
    group_result = await session.execute(
        text(
            "SELECT 1 FROM pulsar.t_navigation_group "
            "WHERE c_group_id = :group_id AND c_state = 'active'"
        ),
        {"group_id": payload.group_id},
    )
    if group_result.scalar() is None:
        raise HTTPException(status_code=404, detail="Active navigation group was not found.")

    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_navigation_item item
            SET c_group_id = :group_id
            FROM pulsar.dynamic_page page
            WHERE item.c_navigation_item_id = :item_id
              AND item.c_action_key IS NULL
              AND page.page_key = item.page_key
              AND page.page_type = 'O'
            """
        ),
        {"item_id": item_id, "group_id": payload.group_id},
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=404, detail="Root-page navigation item was not found.")
    await session.commit()
    return {"navigation_item_id": item_id, "group_id": payload.group_id, "updated": True}


@router.delete("/admin/items/{item_id}")
async def deactivate_navigation_item(
    item_id: int,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _ensure_navigation_manager(session, str(current_user.id))
    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_navigation_item
            SET c_state = 'inactive'
            WHERE c_navigation_item_id = :item_id
              AND c_action_key IS NULL
            """
        ),
        {"item_id": item_id},
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=404, detail="Navigation item was not found.")
    await session.commit()
    return {"navigation_item_id": item_id, "deactivated": True}
