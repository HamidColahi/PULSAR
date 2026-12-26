# ============================================================
# File: backend/template_component_demo/routes.py
# Description: Authenticated API for the Template Component Developer Example
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ============================================================
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.auth.dependencies import get_current_user
from template_component_demo.schemas import ComponentDemoInspectRequest
from template_component_demo.service import inspect_runtime_payload

router = APIRouter(
    prefix="/template-component-demo",
    tags=["Template Component Developer Example"],
)

PAGE_KEY = "page_template_component_demo"


async def _require_page_view(
    session: AsyncSession,
    user_id,
) -> None:
    result = await session.execute(
        text("""
            SELECT c_page_view
            FROM pulsar.t_page_usracc
            WHERE c_user_id = :user_id
              AND page_key = :page_key
              AND c_page_state = 'active'
              AND c_page_view IS TRUE
              AND CURRENT_TIMESTAMP >= COALESCE(
                    c_page_acc_start, '-infinity'::timestamptz
                  )
              AND CURRENT_TIMESTAMP <= COALESCE(
                    c_page_acc_end, 'infinity'::timestamptz
                  )
            LIMIT 1
        """),
        {"user_id": user_id, "page_key": PAGE_KEY},
    )
    if result.scalar_one_or_none() is not True:
        raise HTTPException(
            status_code=403,
            detail="Template Component Developer Example access denied.",
        )


@router.post("/inspect")
async def inspect_runtime(
    payload: ComponentDemoInspectRequest,
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_async_session),
):
    # The browser supplies launch context, never the authenticated identity.
    await _require_page_view(session, current_user.id)

    return inspect_runtime_payload(
        user_id=current_user.id,
        parameters=payload.parameters,
        selected_record=payload.selected_record,
        context=payload.context,
    )
