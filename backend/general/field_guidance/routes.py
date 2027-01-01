# ===============================================
# File: backend/general/field_guidance/routes.py
# Description: Authorized metadata-driven field guidance designer API
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field, model_validator
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from core.audit_context import get_audited_session
from core.field_guidance import (
    SUPPORTED_FIELD_MODES,
    build_component_guidance_key,
    build_field_guidance_key,
)
from general.auth.dependencies import get_current_user
from general.config.models import ComponentsBase, ComponentsConfig
from general.permissions.service import require_permission
from general.translation.models import TranslationDictionary
from general.user.schemas.user import UserProfileResponse


router = APIRouter(
    prefix="/field-guidance",
    tags=["Field Guidance"],
)

MANAGE_PERMISSION = "DEVELOPER.FIELD_GUIDANCE.MANAGE"
MAX_GUIDANCE_LENGTH = 50000


class GuidanceSaveRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    component_name: str = Field(min_length=1, max_length=255)
    field_name: str = Field(min_length=1, max_length=255)
    field_mode: str = Field(min_length=1, max_length=20)
    language_code: str = Field(min_length=2, max_length=10)
    markdown: str = Field(max_length=MAX_GUIDANCE_LENGTH)

    @model_validator(mode="after")
    def validate_markdown(self):
        if not self.markdown.strip():
            raise ValueError("Guidance content must not be empty. Use DELETE to remove it.")
        return self


class GuidanceDeleteRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    component_name: str = Field(min_length=1, max_length=255)
    field_name: str = Field(min_length=1, max_length=255)
    field_mode: str = Field(min_length=1, max_length=20)
    language_code: str = Field(min_length=2, max_length=10)

class ComponentGuidanceSaveRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page_key: str = Field(min_length=1, max_length=160)
    component_name: str = Field(min_length=1, max_length=255)
    field_mode: str = Field(min_length=1, max_length=20)
    language_code: str = Field(min_length=2, max_length=10)
    markdown: str = Field(max_length=MAX_GUIDANCE_LENGTH)

    @model_validator(mode="after")
    def validate_markdown(self):
        if not self.markdown.strip():
            raise ValueError("Guidance content must not be empty. Use DELETE to remove it.")
        return self


class ComponentGuidanceDeleteRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page_key: str = Field(min_length=1, max_length=160)
    component_name: str = Field(min_length=1, max_length=255)
    field_mode: str = Field(min_length=1, max_length=20)
    language_code: str = Field(min_length=2, max_length=10)


async def _validate_component_identity(
    session: AsyncSession,
    page_key: str,
    component_name: str,
    field_mode: str,
) -> str:
    mode = str(field_mode or "").strip().lower()
    if mode not in SUPPORTED_FIELD_MODES:
        raise HTTPException(status_code=422, detail="Unsupported field mode.")

    result = await session.execute(
        text("""
            SELECT 1
            FROM pulsar.dynamic_components
            WHERE page_key = :page_key
              AND component_name = :component_name
              AND field_mode = :field_mode
            LIMIT 1
        """),
        {
            "page_key": page_key,
            "component_name": component_name,
            "field_mode": mode,
        },
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(
            status_code=404,
            detail="Component mode is not registered on the selected page.",
        )

    return build_component_guidance_key(component_name, mode, page_key)


@router.get("/component")
async def get_component_guidance(
    page_key: str = Query(min_length=1, max_length=160),
    component_name: str = Query(min_length=1, max_length=255),
    field_mode: str = Query(min_length=1, max_length=20),
    language_code: str = Query(min_length=2, max_length=10),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Read localized page-scoped guidance for one registered Form or Grid."""
    await _authorize_guidance_manager(current_user, session)
    key = await _validate_component_identity(session, page_key, component_name, field_mode)
    await _validate_language(session, language_code)
    result = await session.execute(
        select(TranslationDictionary.translated_text).where(
            TranslationDictionary.item_code == key,
            TranslationDictionary.language_code == language_code,
        )
    )
    return {
        "guidance_key": key,
        "guidance": result.scalar_one_or_none(),
    }


@router.put("/component")
async def save_component_guidance(
    payload: ComponentGuidanceSaveRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Create or update localized Markdown guidance for a registered Form or Grid."""
    await _authorize_guidance_manager(current_user, session)
    key = await _validate_component_identity(
        session, payload.page_key, payload.component_name, payload.field_mode
    )
    await _validate_language(session, payload.language_code)
    await session.execute(
        text("""
            INSERT INTO pulsar.translation_dictionary
                (item_code, language_code, translated_text,
                 context_type, owner_column_table, form_name)
            VALUES
                (:item_code, :language_code, :translated_text,
                 'component_guidance', 'dynamic_components', :form_name)
            ON CONFLICT (item_code, language_code)
            DO UPDATE SET
                translated_text = EXCLUDED.translated_text,
                context_type = EXCLUDED.context_type,
                owner_column_table = EXCLUDED.owner_column_table,
                form_name = EXCLUDED.form_name
        """),
        {
            "item_code": key,
            "language_code": payload.language_code,
            "translated_text": payload.markdown.strip(),
            "form_name": payload.component_name,
        },
    )
    await session.commit()
    return {"item_code": key, "language_code": payload.language_code, "saved": True}


@router.delete("/component")
async def delete_component_guidance(
    payload: ComponentGuidanceDeleteRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Delete one localized page-scoped component guidance entry."""
    await _authorize_guidance_manager(current_user, session)
    key = await _validate_component_identity(
        session, payload.page_key, payload.component_name, payload.field_mode
    )
    await _validate_language(session, payload.language_code)
    result = await session.execute(
        text("""
            DELETE FROM pulsar.translation_dictionary
            WHERE item_code = :item_code
              AND language_code = :language_code
              AND context_type = 'component_guidance'
        """),
        {"item_code": key, "language_code": payload.language_code},
    )
    await session.commit()
    return {"item_code": key, "language_code": payload.language_code, "deleted": result.rowcount > 0}



async def _authorize_guidance_manager(
    current_user: UserProfileResponse,
    session: AsyncSession,
) -> None:
    if not current_user.is_active:
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    await require_permission(
        session,
        str(current_user.id),
        MANAGE_PERMISSION,
    )


async def _validate_field_identity(
    session: AsyncSession,
    component_name: str,
    field_name: str,
    field_mode: str,
) -> str:
    mode = str(field_mode or "").strip().lower()
    if mode not in SUPPORTED_FIELD_MODES:
        raise HTTPException(status_code=422, detail="Unsupported field mode.")

    component_result = await session.execute(
        select(ComponentsBase.component_name).where(
            ComponentsBase.component_name == component_name
        )
    )
    if component_result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Registered component was not found.")

    field_result = await session.execute(
        select(ComponentsConfig.field_name).where(
            ComponentsConfig.component_name == component_name,
            ComponentsConfig.field_name == field_name,
            ComponentsConfig.field_mode == mode,
        )
    )
    if field_result.scalar_one_or_none() is None:
        raise HTTPException(
            status_code=404,
            detail="The selected field is not configured for this component and mode.",
        )

    return build_field_guidance_key(component_name, field_name, mode)


async def _validate_language(
    session: AsyncSession,
    language_code: str,
) -> None:
    result = await session.execute(
        text(
            """
            SELECT language_code
            FROM pulsar.t_language
            WHERE language_code = :language_code
            LIMIT 1
            """
        ),
        {"language_code": language_code},
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(status_code=422, detail="The selected language is not registered.")


@router.get("/catalog/pages")
async def list_guidance_pages(
    language_code: str = Query(min_length=2, max_length=10),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List dynamic pages with localized titles for the guidance workspace."""
    await _authorize_guidance_manager(current_user, session)
    await _validate_language(session, language_code)
    result = await session.execute(text("""
        SELECT page.page_key,
               COALESCE(NULLIF(BTRIM(td.translated_text), ''),
                        NULLIF(BTRIM(ni.c_title), ''),
                        NULLIF(BTRIM(page."Page_desc"::text), ''),
                        page.page_key) AS page_title,
               page.page_level, COUNT(DISTINCT dc.component_name) AS component_count
        FROM pulsar.dynamic_page page
        INNER JOIN pulsar.dynamic_components dc ON dc.page_key = page.page_key
        LEFT JOIN pulsar.translation_dictionary td
          ON td.item_code = page.page_key AND td.language_code = :language_code
        LEFT JOIN LATERAL (
            SELECT item.c_title FROM pulsar.t_navigation_item item
            WHERE item.page_key = page.page_key AND item.c_state = 'active'
            ORDER BY item.c_order, item.c_navigation_item_id LIMIT 1
        ) ni ON TRUE
        GROUP BY page.page_key, td.translated_text, ni.c_title, page."Page_desc", page.page_level
        ORDER BY page_title, page.page_key
    """), {"language_code": language_code})
    return [dict(row) for row in result.mappings().all()]

@router.get("/catalog/pages/{page_key}/components")
async def list_guidance_page_components(
    page_key: str,
    language_code: str = Query(min_length=2, max_length=10),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List Grid and Form components actually registered on a dynamic page."""
    await _authorize_guidance_manager(current_user, session)
    await _validate_language(session, language_code)
    result = await session.execute(text("""
        SELECT dc.component_name, dc.field_mode, cb.schm_name AS schema_name,
               cb.tbl_name AS table_name,
               COALESCE(NULLIF(BTRIM(td.translated_text), ''), dc.component_name) AS component_title
        FROM pulsar.dynamic_components dc
        INNER JOIN pulsar.components_base cb ON cb.component_name = dc.component_name
        LEFT JOIN pulsar.translation_dictionary td
          ON td.item_code = dc.component_name AND td.language_code = :language_code
        WHERE dc.page_key = :page_key
          AND dc.field_mode IN ('list', 'view', 'insert', 'update', 'delete')
        ORDER BY CASE dc.field_mode WHEN 'list' THEN 0 WHEN 'view' THEN 1
                 WHEN 'insert' THEN 2 WHEN 'update' THEN 3 WHEN 'delete' THEN 4 ELSE 5 END,
                 dc.component_name
    """), {"page_key": page_key, "language_code": language_code})
    rows = result.mappings().all()
    if not rows:
        exists = await session.execute(text("SELECT 1 FROM pulsar.dynamic_page WHERE page_key = :page_key"), {"page_key": page_key})
        if exists.scalar_one_or_none() is None:
            raise HTTPException(status_code=404, detail="Dynamic page was not found.")
    grouped = {}
    for row in rows:
        item = grouped.setdefault(row["component_name"], {
            "component_name": row["component_name"], "component_title": row["component_title"],
            "schema_name": row["schema_name"], "table_name": row["table_name"], "field_modes": [],
        })
        if row["field_mode"] not in item["field_modes"]:
            item["field_modes"].append(row["field_mode"])
    return list(grouped.values())

@router.get("/components")
async def list_guidance_components(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List only registered components that have configured fields."""
    await _authorize_guidance_manager(current_user, session)

    result = await session.execute(
        select(
            ComponentsBase.component_name,
            ComponentsBase.schm_name,
            ComponentsBase.tbl_name,
            ComponentsConfig.field_mode,
        )
        .join(
            ComponentsConfig,
            ComponentsConfig.component_name == ComponentsBase.component_name,
        )
        .order_by(
            ComponentsBase.component_name,
            ComponentsConfig.field_mode,
        )
    )

    components = {}
    for row in result.all():
        item = components.setdefault(
            row.component_name,
            {
                "component_name": row.component_name,
                "schema_name": row.schm_name,
                "table_name": row.tbl_name,
                "field_modes": [],
            },
        )
        if row.field_mode not in item["field_modes"]:
            item["field_modes"].append(row.field_mode)

    return list(components.values())


@router.get("/fields")
async def list_guidance_fields(
    component_name: str = Query(min_length=1, max_length=255),
    field_mode: str = Query(min_length=1, max_length=20),
    language_code: str = Query(min_length=2, max_length=10),
    page_key: str | None = Query(default=None, min_length=1, max_length=160),
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List configured fields and localized guidance for one registered component mode."""
    await _authorize_guidance_manager(current_user, session)
    await _validate_language(session, language_code)

    mode = field_mode.strip().lower()
    if mode not in SUPPORTED_FIELD_MODES:
        raise HTTPException(status_code=422, detail="Unsupported field mode.")

    component_result = await session.execute(
        select(ComponentsBase.component_name).where(
            ComponentsBase.component_name == component_name
        )
    )
    if component_result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Registered component was not found.")

    if page_key:
        page_component = await session.execute(
            text("""SELECT 1 FROM pulsar.dynamic_components
                    WHERE page_key = :page_key
                      AND component_name = :component_name
                      AND field_mode = :field_mode LIMIT 1"""),
            {"page_key": page_key, "component_name": component_name, "field_mode": mode},
        )
        if page_component.scalar_one_or_none() is None:
            raise HTTPException(status_code=404, detail="Component mode is not registered on this page.")
    result = await session.execute(
        select(
            ComponentsConfig.field_name,
            ComponentsConfig.ordering_index,
            ComponentsConfig.visible_in_form,
            ComponentsConfig.control_type,
        )
        .where(
            ComponentsConfig.component_name == component_name,
            ComponentsConfig.field_mode == mode,
        )
        .order_by(
            ComponentsConfig.ordering_index,
            ComponentsConfig.field_name,
        )
    )
    rows = result.all()
    if not rows:
        raise HTTPException(
            status_code=404,
            detail="No configured fields were found for the selected component and mode.",
        )

    guidance_keys = [
        build_field_guidance_key(component_name, row.field_name, mode)
        for row in rows
    ]
    label_keys = [f"{component_name}.{row.field_name}" for row in rows]
    dictionary_result = await session.execute(
        select(
            TranslationDictionary.item_code,
            TranslationDictionary.translated_text,
        ).where(
            TranslationDictionary.item_code.in_(guidance_keys + label_keys),
            TranslationDictionary.language_code == language_code,
        )
    )
    dictionary = dict(dictionary_result.all())

    return [
        {
            "field_name": row.field_name,
            "label": dictionary.get(f"{component_name}.{row.field_name}") or row.field_name,
            "field_mode": mode,
            "ordering_index": row.ordering_index,
            "visible_in_form": row.visible_in_form,
            "control_type": row.control_type,
            "guidance_key": build_field_guidance_key(
                component_name,
                row.field_name,
                mode,
            ),
            "guidance": (
                dictionary.get(
                    build_field_guidance_key(component_name, row.field_name, mode)
                )
                or None
            ),
        }
        for row in rows
    ]


@router.put("")
async def save_field_guidance(
    payload: GuidanceSaveRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Create or update one localized Markdown guidance entry after backend authorization."""
    await _authorize_guidance_manager(current_user, session)
    guidance_key = await _validate_field_identity(
        session,
        payload.component_name,
        payload.field_name,
        payload.field_mode,
    )
    await _validate_language(session, payload.language_code)

    markdown = payload.markdown.strip()
    await session.execute(
        text(
            """
            INSERT INTO pulsar.translation_dictionary
                (item_code, language_code, translated_text,
                 context_type, owner_column_table, form_name)
            VALUES
                (:item_code, :language_code, :translated_text,
                 'field_guidance', 'components_config', :form_name)
            ON CONFLICT (item_code, language_code)
            DO UPDATE SET
                translated_text = EXCLUDED.translated_text,
                context_type = EXCLUDED.context_type,
                owner_column_table = EXCLUDED.owner_column_table,
                form_name = EXCLUDED.form_name
            """
        ),
        {
            "item_code": guidance_key,
            "language_code": payload.language_code,
            "translated_text": markdown,
            "form_name": payload.component_name,
        },
    )
    await session.commit()

    return {
        "item_code": guidance_key,
        "language_code": payload.language_code,
        "saved": True,
    }


@router.delete("")
async def delete_field_guidance(
    payload: GuidanceDeleteRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Delete one localized guidance entry without affecting other languages."""
    await _authorize_guidance_manager(current_user, session)
    guidance_key = await _validate_field_identity(
        session,
        payload.component_name,
        payload.field_name,
        payload.field_mode,
    )
    await _validate_language(session, payload.language_code)

    result = await session.execute(
        text(
            """
            DELETE FROM pulsar.translation_dictionary
            WHERE item_code = :item_code
              AND language_code = :language_code
              AND context_type = 'field_guidance'
            """
        ),
        {
            "item_code": guidance_key,
            "language_code": payload.language_code,
        },
    )
    await session.commit()

    return {
        "item_code": guidance_key,
        "language_code": payload.language_code,
        "deleted": result.rowcount > 0,
    }
