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


validate_api_registry(router)
