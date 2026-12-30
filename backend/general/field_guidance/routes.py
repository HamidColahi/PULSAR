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
