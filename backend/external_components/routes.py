# ===============================================
# File: backend/external_components/routes.py
# Description: Permission-controlled external component placement management
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# Last Modified: 2026-12-10 (Asia/Baku)
# ===============================================

import hashlib
import json
import re
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from core.audit_context import get_audited_session
from general.auth.dependencies import get_current_user
from general.permissions.service import require_permission

router = APIRouter(prefix="/external-components/manager", tags=["External Component Manager"])

MANAGER_PAGE_KEY = "page_external_component_manager"
PLACEMENTS = {"PAGE", "PANEL", "DASHBOARD"}
EVENT_PATTERN = re.compile(r"^[a-z][a-z0-9-]*$")


class PlacementUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page_key: str = Field(min_length=1, max_length=255)
    expected_revision: str = Field(pattern=r"^[0-9a-f]{64}$")
    placements: list[dict[str, Any]] = Field(max_length=200)


def _revision(value: Any) -> str:
    encoded = json.dumps(
        value if isinstance(value, list) else [],
        sort_keys=True,
        separators=(",", ":"),
        ensure_ascii=False,
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


async def _require_manager_access(
    session: AsyncSession,
    user_id: str,
    *,
    write: bool = False,
) -> None:
    await require_permission(session, user_id, "EXTERNAL_COMPONENT.MANAGE")
    result = await session.execute(
        text(
            """
            SELECT c_page_view, c_page_update
            FROM pulsar.t_page_usracc
            WHERE c_user_id = :user_id
              AND page_key = :page_key
              AND c_page_state = 'active'
              AND CURRENT_TIMESTAMP >= COALESCE(c_page_acc_start, '-infinity'::timestamptz)
              AND CURRENT_TIMESTAMP <= COALESCE(c_page_acc_end, 'infinity'::timestamptz)
            LIMIT 1
            """
        ),
        {"user_id": str(user_id), "page_key": MANAGER_PAGE_KEY},
    )
    access = result.mappings().first()
    if not access or not access["c_page_view"]:
        raise HTTPException(status_code=403, detail="External Component Manager view access is required.")
    if write and not access["c_page_update"]:
        raise HTTPException(status_code=403, detail="External Component Manager update access is required.")


async def _validate_placements(
    session: AsyncSession,
    page_key: str,
    placements: list[dict[str, Any]],
) -> None:
    if page_key == MANAGER_PAGE_KEY:
        raise HTTPException(status_code=400, detail="The manager page cannot host external components.")

    keys = {
        str(item.get("component_key", "")).strip()
        for item in placements
        if isinstance(item, dict)
    }
    if any(not key for key in keys) or len(keys) == 0 and placements:
        raise HTTPException(status_code=422, detail="Every placement requires a component_key.")

    if keys:
        result = await session.execute(
            text(
                """
                SELECT component_key
                FROM pulsar.external_component_registry
                WHERE component_key = ANY(CAST(:component_keys AS text[]))
                  AND c_state = 'active'
                """
            ),
            {"component_keys": list(keys)},
        )
        active_keys = {row["component_key"] for row in result.mappings().all()}
        missing = sorted(keys - active_keys)
        if missing:
            raise HTTPException(
                status_code=422,
                detail={"message": "Every placement must reference an active registered component.", "component_keys": missing},
            )

    identities: set[tuple[str, str, str]] = set()
    for index, item in enumerate(placements):
        if not isinstance(item, dict):
            raise HTTPException(status_code=422, detail=f"Placement at index {index} must be an object.")

        component_key = str(item.get("component_key", "")).strip()
        placement = item.get("placement")
        slot_value = item.get("slot", "main")
        if not isinstance(slot_value, str):
            raise HTTPException(status_code=422, detail=f"Invalid slot at index {index}.")
        slot = slot_value.strip()

        if not component_key or item.get("component_key") != component_key:
            raise HTTPException(status_code=422, detail=f"Invalid component_key at index {index}.")
        if not isinstance(placement, str) or placement not in PLACEMENTS:
            raise HTTPException(status_code=422, detail=f"Invalid placement value at index {index}.")
        if not slot or len(slot) > 160:
            raise HTTPException(status_code=422, detail=f"Placement slot at index {index} must contain 1 to 160 characters.")
        if placement == "DASHBOARD" and page_key != "dashboard_page":
            raise HTTPException(status_code=422, detail="DASHBOARD placement is only valid on dashboard_page.")
        if page_key == "dashboard_page" and placement != "DASHBOARD":
            raise HTTPException(status_code=422, detail="dashboard_page accepts only DASHBOARD placements.")

        identity = (component_key, placement, slot)
        if identity in identities:
            raise HTTPException(status_code=422, detail=f"Duplicate component/placement/slot identity at index {index}.")
        identities.add(identity)

        ordering_index = item.get("ordering_index", 1000)
        if isinstance(ordering_index, bool) or not isinstance(ordering_index, int) or not -100000 <= ordering_index <= 100000:
            raise HTTPException(status_code=422, detail=f"Invalid ordering_index at index {index}.")

        if "enabled" in item and not isinstance(item["enabled"], bool):
            raise HTTPException(status_code=422, detail=f"enabled must be boolean at index {index}.")
        for field in ("attributes", "properties"):
            if field in item and not isinstance(item[field], dict):
                raise HTTPException(status_code=422, detail=f"{field} must be an object at index {index}.")
        if "events" in item:
            events = item["events"]
            if not isinstance(events, list) or any(
                not isinstance(event, str) or not EVENT_PATTERN.fullmatch(event)
                for event in events
            ):
                raise HTTPException(status_code=422, detail=f"events must contain valid lowercase DOM event names at index {index}.")


@router.get("/access")
async def get_external_component_manager_access(
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _require_manager_access(session, str(current_user.id))
    result = await session.execute(
        text(
            """
            SELECT c_page_update
            FROM pulsar.t_page_usracc
            WHERE c_user_id = :user_id
              AND page_key = :page_key
              AND c_page_state = 'active'
              AND CURRENT_TIMESTAMP >= COALESCE(c_page_acc_start, '-infinity'::timestamptz)
              AND CURRENT_TIMESTAMP <= COALESCE(c_page_acc_end, 'infinity'::timestamptz)
            LIMIT 1
            """
        ),
        {"user_id": str(current_user.id), "page_key": MANAGER_PAGE_KEY},
    )
    access = result.mappings().first()
    return {"can_view": True, "can_update": bool(access and access["c_page_update"])}


@router.get("/catalog")
async def get_external_component_manager_catalog(
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _require_manager_access(session, str(current_user.id))

    pages_result = await session.execute(
        text(
            """
            SELECT page_key, COALESCE(NULLIF(BTRIM("Page_desc"::text), ''), page_key) AS page_title
            FROM pulsar.dynamic_page
            WHERE page_key <> :manager_page_key
            ORDER BY page_key
            """
        ),
        {"manager_page_key": MANAGER_PAGE_KEY},
    )
    access_result = await session.execute(
        text(
            """
            SELECT c_page_update
            FROM pulsar.t_page_usracc
            WHERE c_user_id = :user_id
              AND page_key = :page_key
              AND c_page_state = 'active'
              AND CURRENT_TIMESTAMP >= COALESCE(c_page_acc_start, '-infinity'::timestamptz)
              AND CURRENT_TIMESTAMP <= COALESCE(c_page_acc_end, 'infinity'::timestamptz)
            LIMIT 1
            """
        ),
        {"user_id": str(current_user.id), "page_key": MANAGER_PAGE_KEY},
    )
    manager_access = access_result.mappings().first()
    registry_result = await session.execute(
        text(
            """
            SELECT component_key, tag_name, c_description, c_state
            FROM pulsar.external_component_registry
            ORDER BY component_key
            """
        )
    )
    return {
        "pages": [dict(row) for row in pages_result.mappings().all()],
        "components": [dict(row) for row in registry_result.mappings().all()],
        "manager_page_key": MANAGER_PAGE_KEY,
        "can_update": bool(manager_access and manager_access["c_page_update"]),
    }


@router.get("/placements")
async def get_external_component_placements(
    page_key: str = Query(min_length=1, max_length=255),
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    await _require_manager_access(session, str(current_user.id))
    result = await session.execute(
        text(
            """
            SELECT c_external_components
            FROM pulsar.dynamic_page
            WHERE page_key = :page_key
            """
        ),
        {"page_key": page_key},
    )
    row = result.mappings().first()
    if row is None:
        raise HTTPException(status_code=404, detail="The selected page was not found.")
    placements = row["c_external_components"] or []
    return {"page_key": page_key, "placements": placements, "revision": _revision(placements)}


@router.put("/placements")
async def update_external_component_placements(
    payload: PlacementUpdate,
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_manager_access(session, str(current_user.id), write=True)

    result = await session.execute(
        text(
            """
            SELECT c_external_components
            FROM pulsar.dynamic_page
            WHERE page_key = :page_key
            FOR UPDATE
            """
        ),
        {"page_key": payload.page_key},
    )
    row = result.mappings().first()
    if row is None:
        raise HTTPException(status_code=404, detail="The selected page was not found.")

    current_placements = row["c_external_components"] or []
    if _revision(current_placements) != payload.expected_revision:
        raise HTTPException(
            status_code=409,
            detail="Placement metadata changed after it was loaded. Reload the page before saving.",
        )

    await _validate_placements(session, payload.page_key, payload.placements)

    saved_result = await session.execute(
        text(
            """
            UPDATE pulsar.dynamic_page
            SET c_external_components = CAST(:placements AS jsonb)
            WHERE page_key = :page_key
            RETURNING c_external_components
            """
        ),
        {
            "page_key": payload.page_key,
            "placements": json.dumps(payload.placements, ensure_ascii=False),
        },
    )
    saved_row = saved_result.mappings().one()
    saved_placements = saved_row["c_external_components"] or []
    await session.commit()
    return {
        "saved": True,
        "page_key": payload.page_key,
        "placements": saved_placements,
        "revision": _revision(saved_placements),
    }
