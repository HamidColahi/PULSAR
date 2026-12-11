# ============================================================
# File: backend/template/routes.py
# Description: Authenticated API for the coded Template Workbench page
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# Last Modified: 2026-12-12 (Asia/Baku)
# ============================================================
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from core.database import get_async_session
from general.auth.dependencies import get_current_user
from template.schemas import TemplateCreate, TemplateUpdate
from template.service import create_template, deactivate_template, list_templates, update_template

router = APIRouter(prefix="/template", tags=["Coded Page Template"])
PAGE_KEY = "page_template_workbench"


async def _require_page_access(session: AsyncSession, user_id, flag: str = "c_page_view"):
    if flag not in {"c_page_view", "c_page_insert", "c_page_update", "c_page_delete"}:
        raise HTTPException(status_code=500, detail="Invalid page permission selector.")
    result = await session.execute(text(f"""
        SELECT {flag}
        FROM pulsar.t_page_usracc
        WHERE c_user_id = :user_id AND page_key = :page_key
          AND c_page_state = 'active' AND c_page_view IS TRUE
          AND CURRENT_TIMESTAMP >= COALESCE(c_page_acc_start, '-infinity'::timestamptz)
          AND CURRENT_TIMESTAMP <= COALESCE(c_page_acc_end, 'infinity'::timestamptz)
        LIMIT 1
    """), {"user_id": user_id, "page_key": PAGE_KEY})
    if result.scalar_one_or_none() is not True:
        raise HTTPException(status_code=403, detail="Template Workbench access denied.")


@router.get("/access")
async def get_access(current_user=Depends(get_current_user), session: AsyncSession = Depends(get_async_session)):
    result = await session.execute(text("""
        SELECT c_page_view, c_page_insert, c_page_update, c_page_delete
        FROM pulsar.t_page_usracc
        WHERE c_user_id = :user_id AND page_key = :page_key AND c_page_state = 'active'
          AND CURRENT_TIMESTAMP >= COALESCE(c_page_acc_start, '-infinity'::timestamptz)
          AND CURRENT_TIMESTAMP <= COALESCE(c_page_acc_end, 'infinity'::timestamptz)
        LIMIT 1
    """), {"user_id": current_user.id, "page_key": PAGE_KEY})
    row = result.mappings().first()
    if not row or row["c_page_view"] is not True:
        raise HTTPException(status_code=403, detail="Template Workbench access denied.")
    return {"view": bool(row["c_page_view"]), "insert": bool(row["c_page_insert"]),
            "update": bool(row["c_page_update"]), "delete": bool(row["c_page_delete"])}


@router.get("/records")
async def get_records(search: str = Query(default="", max_length=200),
                      template_type: str | None = Query(default=None, max_length=80),
                      template_id: int | None = Query(default=None, ge=1),
                      current_user=Depends(get_current_user), session: AsyncSession = Depends(get_async_session)):
    await _require_page_access(session, current_user.id)
    return await list_templates(session, search=search.strip(), template_type=template_type, template_id=template_id)


@router.post("/records", status_code=201)
async def post_record(payload: TemplateCreate, current_user=Depends(get_current_user),
                      session: AsyncSession = Depends(get_async_session)):
    await _require_page_access(session, current_user.id, "c_page_insert")
    import json
    values = payload.model_dump()
    values["template_code"] = values["template_code"].strip().upper()
    values["template_name"] = values["template_name"].strip()
    values["template_type"] = values["template_type"].strip().upper()
    if len(values["template_code"]) < 2 or not values["template_name"] or not values["template_type"]:
        raise HTTPException(status_code=422, detail="Template code, name, and type are required.")
    values["parameters"] = json.dumps(values["parameters"])
    try:
        return {"template_id": await create_template(session, values, current_user.id)}
    except IntegrityError as exc:
        await session.rollback()
        raise HTTPException(status_code=409, detail="Template code already exists.") from exc


@router.put("/records/{template_id}")
async def put_record(template_id: int, payload: TemplateUpdate, current_user=Depends(get_current_user),
                     session: AsyncSession = Depends(get_async_session)):
    await _require_page_access(session, current_user.id, "c_page_update")
    values = payload.model_dump(exclude_unset=True)
    for required_field in ("template_name", "template_type", "is_active", "parameters"):
        if required_field in values and values[required_field] is None:
            raise HTTPException(status_code=422, detail=f"{required_field} cannot be null.")
    if values.get("template_name") is not None:
        values["template_name"] = values["template_name"].strip()
    if values.get("template_type") is not None:
        values["template_type"] = values["template_type"].strip().upper()
    if values.get("template_name") == "" or values.get("template_type") == "":
        raise HTTPException(status_code=422, detail="Template name and type cannot be empty.")
    if not await update_template(session, template_id, values, current_user.id):
        raise HTTPException(status_code=404, detail="Template record was not found.")
    return {"template_id": template_id, "updated": True}


@router.delete("/records/{template_id}")
async def delete_record(template_id: int, current_user=Depends(get_current_user),
                        session: AsyncSession = Depends(get_async_session)):
    await _require_page_access(session, current_user.id, "c_page_delete")
    if not await deactivate_template(session, template_id, current_user.id):
        raise HTTPException(status_code=404, detail="Template record was not found.")
    return {"template_id": template_id, "deactivated": True}
