# ===============================================
# File: Pulsar/backend/colony/routes.py
#
# Description:
# Permission-protected, context-aware Colony development guidance API
#
# Change Date: 2026-12-11 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import logging
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.auth.dependencies import get_current_user
from general.permissions.service import (
    require_page_view_access,
    require_permission,
)
from general.user.schemas.user import UserProfileResponse
from colony.api_registry import API_REGISTRY, validate_api_registry
from colony.activity_designer_service import (
    ColonyActivityDesignerError,
    ColonyActivityDesignerService,
)
from colony.development_guidance_service import (
    ColonyDevelopmentGuidanceError,
    ColonyDevelopmentGuidanceService,
)

logger = logging.getLogger(__name__)
GUIDANCE_PERMISSION = "COLONY.GUIDANCE.VIEW"


class ColonyOptionSelection(BaseModel):
    action_code: str | None = Field(default=None, min_length=1, max_length=100)
    action_codes: list[str] | None = Field(default=None, min_length=1, max_length=20)
    pb_id: int | None = Field(default=None, ge=1)
    sb_id: int | None = Field(default=None, ge=1)
    context_type: str = Field(default="PROJECT", max_length=20)
    page_key: str = Field(min_length=1, max_length=128)


class ColonyActivityDiagramSave(BaseModel):
    elements: list[dict[str, Any]] = Field(default_factory=list, max_length=250)
    page_key: str = Field(min_length=1, max_length=128)


class ColonyActivityDesignerInquiryCreate(BaseModel):
    object_type: str = Field(min_length=1, max_length=10)
    title: str = Field(min_length=1, max_length=500)
    description: str = Field(min_length=1, max_length=10000)


class ColonyActivityDesignerObjectActionCreate(BaseModel):
    title: str = Field(min_length=1, max_length=500)
    description: str = Field(min_length=1, max_length=10000)


router = APIRouter(tags=["Colony Development"])


def _validate_colony_page_key(page_key: str) -> str:
    normalized = (page_key or "").strip()
    if not normalized.startswith("page_t_cln_"):
        raise HTTPException(
            status_code=422,
            detail="Colony guidance requires a Colony page context.",
        )
    return normalized


async def _require_guidance_access(
    session: AsyncSession,
    current_user: UserProfileResponse,
    page_key: str,
) -> dict:
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    access = await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key=page_key,
    )
    await require_permission(
        session=session,
        user_id=str(current_user.id),
        permission_code=GUIDANCE_PERMISSION,
        page_key=page_key,
    )
    return access


@router.get(API_REGISTRY["COLONY_PROJECT_DEVELOPMENT_OPTIONS"].path)
async def get_project_development_options(
    project_id: int,
    pb_id: int | None = Query(default=None, ge=1),
    sb_id: int | None = Query(default=None, ge=1),
    context_type: str = Query(default="PROJECT", max_length=20),
    page_key: str = Query(default="page_t_cln_project_grid", min_length=1, max_length=128),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Return read-only Colony guidance for a validated Project, PB, or SB context."""
    page_key = _validate_colony_page_key(page_key)
    await _require_guidance_access(session, current_user, page_key)

    service = ColonyDevelopmentGuidanceService(session)
    try:
        return await service.evaluate_context(
            project_id=project_id,
            context_type=context_type,
            pb_id=pb_id,
            sb_id=sb_id,
        )
    except ColonyDevelopmentGuidanceError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc
    except Exception as exc:
        logger.exception(
            "Colony guidance failed for project %s and user %s.",
            project_id,
            current_user.id,
        )
        raise HTTPException(
            status_code=500,
            detail="Colony development options could not be evaluated.",
        ) from exc


@router.post(API_REGISTRY["COLONY_PROJECT_DEVELOPMENT_OPTION_SELECT"].path)
async def select_project_development_option(
    project_id: int,
    selection: ColonyOptionSelection,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Revalidate the current guidance and execute only an explicitly selected action."""
    page_key = _validate_colony_page_key(selection.page_key)
    access = await _require_guidance_access(session, current_user, page_key)
    if not access.get("c_page_insert"):
        raise HTTPException(
            status_code=403,
            detail="You do not have active insert access to this page.",
        )

    action_codes = selection.action_codes or (
        [selection.action_code] if selection.action_code else []
    )
    if not action_codes:
        raise HTTPException(
            status_code=422,
            detail="At least one development option must be selected.",
        )

    service = ColonyDevelopmentGuidanceService(session)
    try:
        context_payload = await service.evaluate_context(
            project_id=project_id,
            context_type=selection.context_type,
            pb_id=selection.pb_id,
            sb_id=selection.sb_id,
        )
        decision_engine = context_payload.get("decision_engine") or {}
        decision = decision_engine.get("development_decision") or {}
        decision_options = decision.get("options") or []
        legacy_executable_codes = {
            "RUN_COLONY_INCEPTION",
            "CREATE_PRIMARY_USECASE",
        }
        available_actions = {
            action.get("action_code")
            for action in (context_payload.get("recommended_actions") or [])
            if isinstance(action, dict)
            and action.get("action_code") in legacy_executable_codes
        }
        available_actions.update(
            option.get("action_code")
            for option in decision_options
            if isinstance(option, dict) and option.get("selectable") is True
        )
        if any(code not in available_actions for code in action_codes):
            raise HTTPException(
                status_code=409,
                detail="One or more selected actions are not currently offered for this Colony context.",
            )
        return await service.select_options(
            project_id,
            action_codes,
            selection.pb_id,
        )
    except HTTPException:
        raise
    except ColonyDevelopmentGuidanceError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc
    except Exception as exc:
        logger.exception(
            "Colony option selection failed for project %s and user %s.",
            project_id,
            current_user.id,
        )
        raise HTTPException(
            status_code=500,
            detail="The selected Colony action could not be completed.",
        ) from exc



async def _require_activity_designer_access(
    session: AsyncSession,
    current_user: UserProfileResponse,
    page_key: str,
) -> dict:
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")
    page_key = _validate_colony_page_key(page_key)
    return await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key=page_key,
    )


@router.get(API_REGISTRY["COLONY_ACTIVITY_DIAGRAM_READ"].path)
async def get_colony_activity_diagram(
    pb_id: int,
    diagram_sb_id: int,
    page_key: str = Query(min_length=1, max_length=128),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Read the Activity Diagram and its elements from the owning PB's SB rows."""
    await _require_activity_designer_access(session, current_user, page_key)
    service = ColonyActivityDesignerService(session)
    try:
        return await service.load_diagram(pb_id, diagram_sb_id)
    except ColonyActivityDesignerError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc


@router.post(API_REGISTRY["COLONY_ACTIVITY_DIAGRAM_OBJECT_ACTION_CREATE"].path)
async def create_colony_activity_diagram_object_action(
    pb_id: int,
    diagram_sb_id: int,
    payload: ColonyActivityDesignerObjectActionCreate,
    page_key: str = Query(min_length=1, max_length=128),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Create/reuse an Object Action through the matching Table 1 rule."""
    access = await _require_activity_designer_access(session, current_user, page_key)
    if not access.get("c_page_insert"):
        raise HTTPException(status_code=403, detail="Insert access is required to create an Object Action.")

    service = ColonyActivityDesignerService(session)
    try:
        result = await service.create_object_action(
            pb_id=pb_id,
            diagram_sb_id=diagram_sb_id,
            title=payload.title,
            description=payload.description,
            actor_user_id=str(current_user.id),
        )
        await session.commit()
        return result
    except ColonyActivityDesignerError as exc:
        await session.rollback()
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc
    except Exception as exc:
        await session.rollback()
        logger.exception(
            "Activity Designer Object Action creation failed. pb_id=%s diagram_sb_id=%s user_id=%s",
            pb_id, diagram_sb_id, current_user.id,
        )
        raise HTTPException(
            status_code=500,
            detail="The Object Action could not be created. No changes were committed.",
        ) from exc


@router.post(API_REGISTRY["COLONY_ACTIVITY_DIAGRAM_INQUIRY_CREATE"].path)
async def create_colony_activity_diagram_inquiry(
    pb_id: int,
    diagram_sb_id: int,
    payload: ColonyActivityDesignerInquiryCreate,
    page_key: str = Query(min_length=1, max_length=128),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Create/reuse an Actor or Class PB inquiry using its authoritative Table 1 rule."""
    access = await _require_activity_designer_access(session, current_user, page_key)
    if not access.get("c_page_insert"):
        raise HTTPException(status_code=403, detail="Insert access is required to create a PB inquiry.")

    service = ColonyActivityDesignerService(session)
    try:
        result = await service.create_temporary_inquiry(
            pb_id=pb_id,
            diagram_sb_id=diagram_sb_id,
            object_type=payload.object_type,
            title=payload.title,
            description=payload.description,
            actor_user_id=str(current_user.id),
        )
        await session.commit()
        return result
    except ColonyActivityDesignerError as exc:
        await session.rollback()
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc
    except Exception as exc:
        await session.rollback()
        logger.exception(
            "Activity Designer PB inquiry failed. pb_id=%s diagram_sb_id=%s user_id=%s",
            pb_id, diagram_sb_id, current_user.id,
        )
        raise HTTPException(
            status_code=500,
            detail="The PB inquiry could not be created. No changes were committed.",
        ) from exc


@router.put(API_REGISTRY["COLONY_ACTIVITY_DIAGRAM_SAVE"].path)
async def save_colony_activity_diagram(
    pb_id: int,
    diagram_sb_id: int,
    payload: ColonyActivityDiagramSave,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Atomically save the complete diagram snapshot into Sprint Backlog records."""
    access = await _require_activity_designer_access(
        session, current_user, payload.page_key
    )
    service = ColonyActivityDesignerService(session)
    try:
        await service.lock_diagram(pb_id, diagram_sb_id)
        current = await service.load_diagram(pb_id, diagram_sb_id)
        current_ids = {
            int(item["c_sb_id"]) for item in current["elements"]
        }
        submitted_ids = {
            item["c_sb_id"]
            for item in payload.elements
            if item.get("c_sb_id") is not None
        }
        needs_insert = any(item.get("c_sb_id") is None for item in payload.elements)
        needs_update = bool(submitted_ids)
        needs_delete = bool(current_ids - submitted_ids)

        if needs_insert and not access.get("c_page_insert"):
            raise HTTPException(status_code=403, detail="Insert access is required to add diagram elements.")
        if needs_update and not access.get("c_page_update"):
            raise HTTPException(status_code=403, detail="Update access is required to edit diagram elements.")
        if needs_delete and not access.get("c_page_delete"):
            raise HTTPException(status_code=403, detail="Delete access is required to remove diagram elements.")

        result = await service.save_diagram(
            pb_id, diagram_sb_id, payload.elements, str(current_user.id)
        )
        await session.commit()
        return result
    except HTTPException:
        await session.rollback()
        raise
    except ColonyActivityDesignerError as exc:
        await session.rollback()
        raise HTTPException(status_code=exc.status_code, detail=exc.message) from exc
    except Exception as exc:
        await session.rollback()
        logger.exception(
            "Activity Diagram save failed. pb_id=%s diagram_sb_id=%s user_id=%s",
            pb_id, diagram_sb_id, current_user.id,
        )
        raise HTTPException(
            status_code=500,
            detail="The Activity Diagram could not be saved. No changes were committed.",
        ) from exc


validate_api_registry(router)
