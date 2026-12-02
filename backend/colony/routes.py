# ===============================================
# File: Pulsar/backend/colony/routes.py
#
# Description:
# Authoritative Colony development guidance API
#
# Change Date: 2026-12-02 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import logging

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.auth.dependencies import get_current_user
from general.permissions.service import require_page_view_access
from general.user.schemas.user import UserProfileResponse
from colony.api_registry import API_REGISTRY, validate_api_registry
from colony.development_guidance_service import (
    ColonyDevelopmentGuidanceError,
    ColonyDevelopmentGuidanceService,
)

logger = logging.getLogger(__name__)


class ColonyOptionSelection(BaseModel):
    action_code: str
    pb_id: int | None = None


router = APIRouter(
    tags=["Colony Development"],
)


@router.get(API_REGISTRY["COLONY_PROJECT_DEVELOPMENT_OPTIONS"].path)
async def get_project_development_options(
    project_id: int,
    pb_id: int | None = None,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    """Return deterministic, read-only development options for one project."""

    if not current_user.is_active:
        raise HTTPException(
            status_code=403,
            detail="Your account is inactive.",
        )

    await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key="page_t_cln_project_grid",
    )

    service = ColonyDevelopmentGuidanceService(session)

    try:
        return await service.evaluate_project(project_id, pb_id)
    except ColonyDevelopmentGuidanceError as exc:
        raise HTTPException(
            status_code=exc.status_code,
            detail=exc.message,
        ) from exc
    except Exception as exc:
        logger.exception(
            "Colony development guidance failed for project %s and user %s.",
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
    """Revalidate the selected action and execute its supported operation."""

    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    access = await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key="page_t_cln_project_grid",
    )
    if not access.get("c_page_insert"):
        raise HTTPException(
            status_code=403,
            detail="You do not have active insert access to this page.",
        )

    service = ColonyDevelopmentGuidanceService(session)
    try:
        return await service.select_option(
            project_id,
            selection.action_code,
            selection.pb_id,
        )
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
