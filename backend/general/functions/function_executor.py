# =================================================
# File: backend/general/functions/function_executor.py
#
# Description:
# Metadata-driven PostgreSQL Panel Function executor.
# Resolves function parameters and output presentation
# from registered function metadata and output configuration.
#
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# Modified: 2026-12-03 (Asia/Baku)
# =================================================

import json
import logging
import re
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.auth.dependencies import get_current_user
from general.functions.function_result_formatter import (
    SUPPORTED_DISPLAY_TYPES,
    format_function_result,
)


logger = logging.getLogger(__name__)

router = APIRouter(tags=["Panel Functions"])

IDENTIFIER_PATTERN = re.compile(r"^[A-Za-z_][A-Za-z0-9_$]*$")
TYPE_PATTERN = re.compile(r"^[A-Za-z_][A-Za-z0-9_$.]*(?:\s+[A-Za-z_][A-Za-z0-9_$]*)*(?:\(\s*\d+(?:\s*,\s*\d+)?\s*\))?(?:\[\])?$")


class PanelFunctionRequest(BaseModel):
    function_name: str = Field(min_length=1, max_length=255)
    cartable_key: str | None = None
    context: dict[str, Any] = Field(default_factory=dict)
    selected_record: dict[str, Any] | None = None
    parameters: dict[str, Any] = Field(default_factory=dict)
    display_options: dict[str, Any] = Field(default_factory=dict)


def _validate_identifier(value: str, label: str) -> str:
    if not isinstance(value, str) or not IDENTIFIER_PATTERN.fullmatch(value):
        raise HTTPException(
            status_code=500,
            detail=f"Invalid {label} in function metadata.",
        )
    return value


def _quote_identifier(value: str) -> str:
    return f'"{value}"'


def _read_binding_path(source: Any, path: str) -> tuple[bool, Any]:
    current = source
    for part in path.split(".") if path else []:
        if isinstance(current, dict) and part in current:
            current = current[part]
        elif isinstance(current, list) and part.isdigit():
            index = int(part)
            if index >= len(current):
                return False, None
            current = current[index]
        else:
            return False, None
    return (bool(path), current)


def _resolve_panel_binding(
    binding: dict[str, Any],
    parameter_name: str,
    request: PanelFunctionRequest,
    current_user: Any,
) -> tuple[bool, Any]:
    source_type = str(binding.get("source_type") or "").upper()
    source_path = binding.get("source_path") or ""

    if source_type == "STATIC":
        return True, binding.get("static_value")
    if source_type == "USER_INPUT":
        return (
            (True, request.parameters[parameter_name])
            if parameter_name in request.parameters
            else (False, None)
        )
    if source_type == "SELECTED_RECORD":
        return _read_binding_path(request.selected_record or {}, source_path)
    if source_type == "RUNTIME_CONTEXT":
        return _read_binding_path(request.context or {}, source_path)
    if source_type == "PROFILE":
        profile = {
            "user_id": getattr(current_user, "id", None),
            "email": getattr(current_user, "email", None),
            "profile_id": getattr(current_user, "profile_id", None),
        }
        return _read_binding_path(profile, source_path)
    if source_type == "PARENT_RECORD":
        parents = (request.context or {}).get("parent_record_context", [])
        if not isinstance(parents, list):
            return False, None
        parts = source_path.split(".", 1)
        if len(parts) == 2:
            component_name, field_name = parts
            for parent in parents:
                if parent.get("component_name") == component_name:
                    return _read_binding_path(parent.get("values", {}), field_name)
            return False, None
        for parent in parents:
            if not isinstance(parent, dict):
                continue
            found, value = _read_binding_path(parent.get("values", {}), source_path)
            if found:
                return True, value
        return False, None
    raise HTTPException(
        status_code=500,
        detail=f"Unsupported Panel binding source '{source_type}'.",
    )


PANEL_BINDING_SOURCE_TYPES = {
    "SELECTED_RECORD",
    "PARENT_RECORD",
    "RUNTIME_CONTEXT",
    "PROFILE",
    "STATIC",
    "USER_INPUT",
}
PANEL_BINDING_PATH_PATTERN = re.compile(
    r"^[A-Za-z_][A-Za-z0-9_]*(?:\.(?:[A-Za-z_][A-Za-z0-9_]*|[0-9]+))*$"
)


def _declared_panel_binding(parameter: dict[str, Any]) -> dict[str, Any] | None:
    """Validate an explicit parameter_definition.panel_binding declaration."""
    declaration = parameter.get("panel_binding")
    if declaration is None:
        return None
    if not isinstance(declaration, dict):
        raise HTTPException(
            status_code=409,
            detail=f"panel_binding metadata for '{parameter.get('name')}' must be an object.",
        )

    source_type = str(declaration.get("source_type") or "").strip().upper()
    source_path = declaration.get("source_path")
    static_value = declaration.get("static_value")
    binding_options = declaration.get("binding_options", {})

    if source_type not in PANEL_BINDING_SOURCE_TYPES:
        raise HTTPException(
            status_code=409,
            detail=f"Unsupported panel_binding source for '{parameter.get('name')}'.",
        )
    if not isinstance(binding_options, dict):
        raise HTTPException(
            status_code=409,
            detail=f"binding_options for '{parameter.get('name')}' must be an object.",
        )

    if source_type in {
        "SELECTED_RECORD", "PARENT_RECORD", "RUNTIME_CONTEXT", "PROFILE"
    }:
        if not isinstance(source_path, str) or not PANEL_BINDING_PATH_PATTERN.fullmatch(source_path):
            raise HTTPException(
                status_code=409,
                detail=f"A valid source_path is required for '{parameter.get('name')}'.",
            )
        if source_type == "PROFILE" and source_path not in {
            "user_id", "email", "profile_id"
        }:
            raise HTTPException(
                status_code=409,
                detail="PROFILE source_path must be user_id, email, or profile_id.",
            )
    else:
        source_path = None

    if source_type == "STATIC" and declaration.get("static_value") is None:
        raise HTTPException(
            status_code=409,
            detail=f"STATIC binding '{parameter.get('name')}' requires static_value.",
        )

    return {
        "source_type": source_type,
        "source_path": source_path,
        "static_value": static_value,
        "binding_options": binding_options,
    }


async def _ensure_panel_parameter_bindings(
    session: AsyncSession,
    cartable_key: str,
    function_name: str,
    parameter_definition: list[dict[str, Any]],
    current_user: Any,
) -> list[str]:
    """Provision missing Panel bindings only from explicit Function metadata."""
    created: list[str] = []

    for parameter in parameter_definition:
        if not isinstance(parameter, dict):
            raise HTTPException(status_code=500, detail="Invalid parameter metadata.")
        if str(parameter.get("mode", "IN")).upper() == "OUT":
            continue

        parameter_name = _validate_identifier(
            str(parameter.get("name") or ""),
            "parameter name",
        )
        declaration = _declared_panel_binding(parameter)
        if declaration is None:
            continue

        existing_result = await session.execute(
            text("""
                SELECT source_type, source_path, static_value,
                       binding_options, is_active
                FROM pulsar.t_cartable_panel_function_parameter
                WHERE c_cartable_key = :cartable_key
                  AND c_panel_key = :function_name
                  AND parameter_name = :parameter_name
            """),
            {
                "cartable_key": cartable_key,
                "function_name": function_name,
                "parameter_name": parameter_name,
            },
        )
        existing = existing_result.mappings().first()

        def matches(row: Any) -> bool:
            return (
                row is not None
                and row["is_active"] is True
                and row["source_type"] == declaration["source_type"]
                and row["source_path"] == declaration["source_path"]
                and row["static_value"] == declaration["static_value"]
                and (row["binding_options"] or {}) == declaration["binding_options"]
            )

        if existing is not None:
            if matches(existing):
                continue
            raise HTTPException(
                status_code=409,
                detail=(
                    f"Existing Panel binding for '{parameter_name}' is inactive "
                    "or conflicts with explicit Function metadata; it was preserved."
                ),
            )

        await session.execute(
            text("SELECT set_config('pulsar.log_user', :user_id, true)"),
            {"user_id": str(current_user.id)},
        )
        binding_insert_result = await session.execute(
            text("""
                INSERT INTO pulsar.t_cartable_panel_function_parameter
                (
                    c_cartable_key, c_panel_key, parameter_name,
                    source_type, source_path, static_value,
                    binding_options, is_active, log_state, log_user
                )
                VALUES
                (
                    :cartable_key, :function_name, :parameter_name,
                    :source_type, :source_path,
                    CASE WHEN :has_static_value
                         THEN CAST(:static_value AS jsonb)
                         ELSE NULL END,
                    CAST(:binding_options AS jsonb),
                    TRUE, 'inserted', :log_user
                )
                ON CONFLICT (c_cartable_key, c_panel_key, parameter_name) DO NOTHING
                RETURNING parameter_name
            """),
            {
                "cartable_key": cartable_key,
                "function_name": function_name,
                "parameter_name": parameter_name,
                "source_type": declaration["source_type"],
                "source_path": declaration["source_path"],
                "has_static_value": declaration["source_type"] == "STATIC",
                "static_value": json.dumps(
                    declaration["static_value"], ensure_ascii=False
                ),
                "binding_options": json.dumps(
                    declaration["binding_options"], ensure_ascii=False
                ),
                "log_user": str(current_user.id),
            },
        )

        verify_result = await session.execute(
            text("""
                SELECT source_type, source_path, static_value,
                       binding_options, is_active
                FROM pulsar.t_cartable_panel_function_parameter
                WHERE c_cartable_key = :cartable_key
                  AND c_panel_key = :function_name
                  AND parameter_name = :parameter_name
            """),
            {
                "cartable_key": cartable_key,
                "function_name": function_name,
                "parameter_name": parameter_name,
            },
        )
        saved = verify_result.mappings().first()
        if not matches(saved):
            raise HTTPException(
                status_code=409,
                detail=(
                    f"Concurrent or conflicting Panel binding for '{parameter_name}' "
                    "was preserved; automatic provisioning did not overwrite it."
                ),
            )
        if binding_insert_result.scalar_one_or_none() is not None:
            created.append(parameter_name)

    return created


async def _load_panel_parameter_bindings(
    session: AsyncSession,
    cartable_key: str,
    function_name: str,
) -> dict[str, dict[str, Any]]:
    result = await session.execute(
        text("""
            SELECT parameter_name, source_type, source_path,
            static_value, binding_options
            FROM pulsar.t_cartable_panel_function_parameter
            WHERE c_cartable_key = :cartable_key
            AND c_panel_key = :function_name
            AND is_active IS TRUE
        """),
        {"cartable_key": cartable_key, "function_name": function_name},
    )
    bindings: dict[str, dict[str, Any]] = {}
    for row in result.mappings().all():
        name = row["parameter_name"]
        if name in bindings:
            raise HTTPException(
                status_code=500,
                detail=f"Duplicate active binding for parameter '{name}'.",
            )
        bindings[name] = dict(row)
    return bindings


async def _inject_component_runtime_context(
    session: AsyncSession,
    request: PanelFunctionRequest,
) -> None:
    """
    Add trusted component metadata to the runtime context.

    The active Grid component is supplied by ContextPanel as source_component.
    Its schema is resolved server-side from components_base; a client-provided
    schema_name is never trusted.
    """
    runtime_context = dict(request.context or {})
    runtime_context.pop("schema_name", None)

    source_component = runtime_context.get("source_component")
    if isinstance(source_component, str) and source_component.strip():
        result = await session.execute(
            text("""
                SELECT schm_name
                FROM pulsar.components_base
                WHERE component_name = :component_name
            """),
            {"component_name": source_component.strip()},
        )
        row = result.mappings().first()
        if row is not None and row["schm_name"]:
            runtime_context["schema_name"] = row["schm_name"]

    request.context = runtime_context


def _validate_panel_binding_contract(
    bindings: dict[str, dict[str, Any]],
    declared_names: set[str],
) -> None:
    """Reject bindings that do not map one-to-one to declared Function parameters."""
    unknown_names = sorted(set(bindings) - declared_names)
    if not unknown_names:
        return

    if any("," in name for name in unknown_names):
        raise HTTPException(
            status_code=409,
            detail=(
                "A Panel binding must map to exactly one Function parameter. "
                "Comma-separated parameter names are not supported. Create one "
                "binding row per parameter, with its own source_type and source_path."
            ),
        )

    raise HTTPException(
        status_code=409,
        detail=(
            "Panel bindings contain parameters absent from the Function contract: "
            + ", ".join(unknown_names)
        ),
    )


def _returns_rows(return_type: str | None) -> bool:
    normalized_type = (return_type or "").strip().lower()

    return (
        normalized_type.startswith("setof ")
        or normalized_type.startswith("table")
        or normalized_type.startswith("record")
    )


def _get_result_kind(
    return_type: str | None,
    returns_rows: bool,
) -> str:
    normalized_type = (return_type or "").strip().lower()

    if returns_rows:
        return "rows"

    if normalized_type in {"json", "jsonb"}:
        return "json"

    if normalized_type == "void":
        return "none"

    return "value"


async def _load_output_configuration(
    session: AsyncSession,
    schema_name: str,
    function_name: str,
) -> tuple[set[str], dict[str, Any]]:
    """
    Load active output configurations for a registered function.

    output_type_code identifies the output category.
    renderer_key identifies the frontend renderer.
    presentation_code identifies the presentation mode.
    display_options supplies renderer-specific metadata.
    """

    query = text(
        """
        SELECT
            oc.output_config_id,
            oc.output_type_code,
            oc.renderer_key,
            oc.presentation_code,
            oc.display_options,
            oc.is_default,
            oc.priority,
            oc.config_code,
            oc.c_avatar_manager_id,
            am.c_avatar_manager_desc
        FROM pulsar.t_function_output_config oc
        LEFT JOIN pulsar.t_avatar_manager am
          ON am.c_avatar_manager_id = oc.c_avatar_manager_id
        WHERE oc.schema_name = :schema_name
          AND oc.function_name = :function_name
          AND oc.is_active = TRUE
        ORDER BY
            is_default DESC,
            priority ASC,
            config_code ASC
        """
    )

    result = await session.execute(
        query,
        {
            "schema_name": schema_name,
            "function_name": function_name,
        },
    )

    configurations = result.mappings().all()

    if not configurations:
        raise HTTPException(
            status_code=422,
            detail=(
                "No active output configuration exists "
                "for this function."
            ),
        )

    allowed_types: set[str] = set()
    normalized_configs: list[dict[str, Any]] = []

    for config in configurations:
        output_type = str(
            config["output_type_code"] or ""
        ).strip().lower()

        renderer_key = str(
            config["renderer_key"] or ""
        ).strip().lower()

        presentation_code = str(
            config["presentation_code"] or ""
        ).strip().lower()

        options = config["display_options"] or {}

        if not isinstance(options, dict):
            raise HTTPException(
                status_code=500,
                detail=(
                    "Invalid display_options in function output metadata."
                ),
            )

        if output_type not in SUPPORTED_DISPLAY_TYPES:
            continue

        allowed_types.add(output_type)

        configured_display_type = str(
            options.get("display_type", "")
        ).strip().lower()

        if configured_display_type in SUPPORTED_DISPLAY_TYPES:
            allowed_types.add(configured_display_type)

        normalized_configs.append({
            "output_config_id": config["output_config_id"],
            "output_type_code": output_type,
            "renderer_key": renderer_key,
            "presentation_code": presentation_code,
            "display_options": options,
            "is_default": bool(config["is_default"]),
            "priority": config["priority"],
            "config_code": config["config_code"],
            "avatar_manager_id": config["c_avatar_manager_id"],
            "avatar_manager_desc": config["c_avatar_manager_desc"],
        })

    if not allowed_types:
        raise HTTPException(
            status_code=422,
            detail=(
                "No supported output types are configured "
                "for this function."
            ),
        )

    selected_options: dict[str, Any] = {}

    for config in normalized_configs:
        if config["is_default"]:
            selected_options = dict(config["display_options"])
            selected_options.setdefault(
                "display_type",
                config["output_type_code"],
            )
            selected_options["renderer_key"] = config["renderer_key"]
            selected_options["presentation_code"] = (
                config["presentation_code"]
            )
            selected_options["config_code"] = config["config_code"]
            selected_options["output_config_id"] = config["output_config_id"]
            selected_options["avatar_manager_id"] = config["avatar_manager_id"]
            selected_options["avatar_manager_desc"] = config["avatar_manager_desc"]
            break

    if not selected_options:
        first_config = normalized_configs[0]
        selected_options = dict(first_config["display_options"])
        selected_options.setdefault(
            "display_type",
            first_config["output_type_code"],
        )
        selected_options["renderer_key"] = first_config["renderer_key"]
        selected_options["presentation_code"] = (
            first_config["presentation_code"]
        )
        selected_options["config_code"] = first_config["config_code"]
        selected_options["output_config_id"] = first_config["output_config_id"]
        selected_options["avatar_manager_id"] = first_config["avatar_manager_id"]
        selected_options["avatar_manager_desc"] = first_config["avatar_manager_desc"]

    return allowed_types, selected_options



@router.post("/functions/prepare")
async def prepare_panel_function(
    request: PanelFunctionRequest,
    session: AsyncSession = Depends(get_async_session),
    current_user: Any = Depends(get_current_user),
):
    """Provision explicit Panel bindings before presenting USER_INPUT controls."""
    function_name = request.function_name.strip()
    cartable_key = (request.cartable_key or "").strip()
    if not function_name or not cartable_key:
        raise HTTPException(
            status_code=400,
            detail="Function name and Cartable key are required.",
        )

    authorization_result = await session.execute(
        text("""
            SELECT 1
            FROM pulsar.t_cartable_panel cp
            INNER JOIN pulsar.t_function_usracc fa
                ON fa.function_name = cp.c_panel_key
               AND fa.c_user_id = :user_id
            INNER JOIN pulsar.t_page_usracc pa
                ON pa.page_key = cp.c_cartable_key
               AND pa.c_user_id = :user_id
            WHERE cp.c_cartable_key = :cartable_key
              AND cp.c_panel_key = :function_name
              AND cp.c_panel_type = 'FUNCTION'
              AND cp.c_panel_state = 'active'
              AND fa.c_func_state = 'active'
              AND fa.c_func_renderer IS TRUE
              AND CURRENT_TIMESTAMP BETWEEN fa.c_func_acc_start AND fa.c_func_acc_end
              AND pa.c_page_state = 'active'
              AND pa.c_page_view IS TRUE
              AND CURRENT_TIMESTAMP BETWEEN pa.c_page_acc_start AND pa.c_page_acc_end
            LIMIT 1
        """),
        {
            "user_id": current_user.id,
            "cartable_key": cartable_key,
            "function_name": function_name,
        },
    )
    if authorization_result.first() is None:
        raise HTTPException(
            status_code=403,
            detail="Function Panel access denied.",
        )

    definition_result = await session.execute(
        text("""
            SELECT parameter_definition, state, is_active
            FROM pulsar.t_function_definition
            WHERE function_name = :function_name
        """),
        {"function_name": function_name},
    )
    definition = definition_result.mappings().first()
    if definition is None:
        raise HTTPException(status_code=404, detail="Function metadata was not found.")
    if definition["state"] != "ACTIVE" or not definition["is_active"]:
        raise HTTPException(status_code=403, detail="Function is not active.")
    if not isinstance(definition["parameter_definition"], list):
        raise HTTPException(status_code=500, detail="Invalid function parameter metadata.")

    try:
        created = await _ensure_panel_parameter_bindings(
            session=session,
            cartable_key=cartable_key,
            function_name=function_name,
            parameter_definition=definition["parameter_definition"],
            current_user=current_user,
        )
        await session.commit()
        return {
            "status": "SUCCESS",
            "function_name": function_name,
            "cartable_key": cartable_key,
            "created_bindings": created,
        }
    except Exception:
        await session.rollback()
        raise


@router.get("/functions/metadata")
async def get_panel_function_metadata(
    cartable_key: str,
    function_name: str,
    session: AsyncSession = Depends(get_async_session),
    current_user: Any = Depends(get_current_user),
):
    """Return user-input definitions after checking the exact Panel grant."""
    authorization_result = await session.execute(
        text("""
            SELECT 1
            FROM pulsar.t_cartable_panel cp
            INNER JOIN pulsar.t_function_usracc fa
                ON fa.function_name = cp.c_panel_key
               AND fa.c_user_id = :user_id
            INNER JOIN pulsar.t_page_usracc pa
                ON pa.page_key = cp.c_cartable_key
               AND pa.c_user_id = :user_id
            WHERE cp.c_cartable_key = :cartable_key
              AND cp.c_panel_key = :function_name
              AND cp.c_panel_type = 'FUNCTION'
              AND cp.c_panel_state = 'active'
              AND fa.c_func_state = 'active'
              AND fa.c_func_renderer IS TRUE
              AND CURRENT_TIMESTAMP BETWEEN fa.c_func_acc_start AND fa.c_func_acc_end
              AND pa.c_page_state = 'active'
              AND pa.c_page_view IS TRUE
              AND CURRENT_TIMESTAMP BETWEEN pa.c_page_acc_start AND pa.c_page_acc_end
            LIMIT 1
        """),
        {
            "user_id": current_user.id,
            "cartable_key": cartable_key,
            "function_name": function_name,
        },
    )
    if authorization_result.first() is None:
        raise HTTPException(status_code=403, detail="Function Panel access denied.")

    definition_result = await session.execute(
        text("""
            SELECT parameter_definition, state, is_active
            FROM pulsar.t_function_definition
            WHERE function_name = :function_name
        """),
        {"function_name": function_name},
    )
    definition = definition_result.mappings().first()
    if definition is None:
        raise HTTPException(status_code=404, detail="Function metadata was not found.")
    if definition["state"] != "ACTIVE" or not definition["is_active"]:
        raise HTTPException(status_code=403, detail="Function is not active.")

    bindings = await _load_panel_parameter_bindings(
        session, cartable_key, function_name
    )
    declared_names = {
        item.get("name") for item in (definition["parameter_definition"] or [])
        if isinstance(item, dict)
    }
    _validate_panel_binding_contract(bindings, declared_names)
    parameters = []
    for parameter in definition["parameter_definition"] or []:
        if not isinstance(parameter, dict):
            raise HTTPException(status_code=500, detail="Invalid parameter metadata.")
        name = parameter.get("name")
        binding = bindings.get(name)
        if binding and binding["source_type"] == "USER_INPUT":
            options = binding.get("binding_options") or {}
            input_config = parameter.get("input") or {}
            parameters.append({
                "name": name,
                "type": parameter.get("type"),
                "required": bool(parameter.get("required", True)),
                "label_code": input_config.get("label_code") or options.get("label_code"),
                "control": input_config.get("control") or options.get("control"),
                "validation": input_config.get("validation") or options.get("validation") or {},
                "default_value": options.get("default_value"),
            })
    return {"function_name": function_name, "parameters": parameters}


@router.post("/functions/execute")
async def execute_panel_function(
    request: PanelFunctionRequest,
    session: AsyncSession = Depends(get_async_session),
    current_user: Any = Depends(get_current_user),
):
    """
    Execute an active PostgreSQL function and format its result.

    Function arguments are resolved only through active per-Panel
    binding metadata. Output presentation is constrained by active
    function output configuration metadata.
    """

    function_name = request.function_name.strip()

    if not function_name:
        raise HTTPException(
            status_code=400,
            detail="Function name is required.",
        )

    if not request.cartable_key:
        raise HTTPException(
            status_code=400,
            detail="Cartable key is required.",
        )

    authorization_result = await session.execute(
        text("""
            SELECT 1
            FROM pulsar.t_cartable_panel cp
            INNER JOIN pulsar.t_function_usracc fa
                ON fa.function_name = cp.c_panel_key
               AND fa.c_user_id = :user_id
            INNER JOIN pulsar.t_page_usracc pa
                ON pa.page_key = cp.c_cartable_key
               AND pa.c_user_id = :user_id
            WHERE cp.c_cartable_key = :cartable_key
              AND cp.c_panel_key = :function_name
              AND cp.c_panel_type = 'FUNCTION'
              AND cp.c_panel_state = 'active'
              AND fa.c_func_state = 'active'
              AND fa.c_func_renderer IS TRUE
              AND CURRENT_TIMESTAMP >= fa.c_func_acc_start
              AND CURRENT_TIMESTAMP <= fa.c_func_acc_end
              AND pa.c_page_state = 'active'
              AND pa.c_page_view IS TRUE
              AND CURRENT_TIMESTAMP >= pa.c_page_acc_start
              AND CURRENT_TIMESTAMP <= pa.c_page_acc_end
            LIMIT 1
        """),
        {
            "user_id": current_user.id,
            "cartable_key": request.cartable_key,
            "function_name": function_name,
        },
    )
    if authorization_result.first() is None:
        raise HTTPException(
            status_code=403,
            detail="You are not authorized to execute this Function from this Cartable.",
        )

    try:
        metadata_result = await session.execute(
            text(
                """
                SELECT
                    function_name,
                    schema_name,
                    parameter_definition,
                    output_definition,
                    return_type,
                    state,
                    is_active
                FROM pulsar.t_function_definition
                WHERE function_name = :function_name
                """
            ),
            {"function_name": function_name},
        )

        definition = metadata_result.mappings().first()

        if definition is None:
            raise HTTPException(
                status_code=404,
                detail="Function metadata was not found.",
            )

        if (
            not definition["is_active"]
            or definition["state"] != "ACTIVE"
        ):
            raise HTTPException(
                status_code=403,
                detail="Function is not active.",
            )

        schema_name = _validate_identifier(
            definition["schema_name"],
            "schema name",
        )
        db_function_name = _validate_identifier(
            definition["function_name"],
            "function name",
        )

        parameter_definition = definition["parameter_definition"]

        if not isinstance(parameter_definition, list):
            raise HTTPException(
                status_code=500,
                detail="Invalid function parameter metadata.",
            )


        await _ensure_panel_parameter_bindings(
            session=session,
            cartable_key=request.cartable_key,
            function_name=function_name,
            parameter_definition=parameter_definition,
            current_user=current_user,
        )
        bindings = await _load_panel_parameter_bindings(
            session,
            request.cartable_key,
            function_name,
        )
        declared_names = {
            item.get("name") for item in parameter_definition
            if isinstance(item, dict)
        }
        _validate_panel_binding_contract(bindings, declared_names)
        await _inject_component_runtime_context(session, request)

        call_arguments: list[str] = []
        bind_values: dict[str, Any] = {}
        parameter_names: set[str] = set()
        variadic_seen = False

        for parameter in parameter_definition:
            if not isinstance(parameter, dict):
                raise HTTPException(
                    status_code=500,
                    detail="Invalid parameter entry in function metadata.",
                )
            parameter_name = _validate_identifier(
                parameter.get("name", ""),
                "parameter name",
            )
            if parameter_name in parameter_names:
                raise HTTPException(
                    status_code=500,
                    detail="Duplicate parameter name in function metadata.",
                )
            parameter_names.add(parameter_name)

            parameter_mode = str(parameter.get("mode", "IN")).upper()
            if parameter_mode == "OUT":
                continue
            if parameter_mode not in ("IN", "VARIADIC"):
                raise HTTPException(
                    status_code=422,
                    detail=f"Unsupported parameter mode '{parameter_mode}'.",
                )
            if variadic_seen:
                raise HTTPException(
                    status_code=500,
                    detail="A VARIADIC parameter must be the final parameter.",
                )

            binding = bindings.get(parameter_name)
            if binding is None:
                if parameter.get("required", True):
                    raise HTTPException(
                        status_code=422,
                        detail=f"No active Panel binding exists for required parameter '{parameter_name}'.",
                    )
                continue

            found, value = _resolve_panel_binding(
                binding,
                parameter_name,
                request,
                current_user,
            )
            if not found:
                if parameter.get("required", True):
                    raise HTTPException(
                        status_code=422,
                        detail=f"Value for required parameter '{parameter_name}' was not supplied by its configured source.",
                    )
                continue
            if value is None and parameter.get("required", True):
                raise HTTPException(
                    status_code=422,
                    detail=f"Required parameter '{parameter_name}' cannot be NULL.",
                )

            parameter_type = str(parameter.get("type") or "").strip()
            if not TYPE_PATTERN.fullmatch(parameter_type):
                raise HTTPException(
                    status_code=500,
                    detail=f"Invalid PostgreSQL type metadata for parameter '{parameter_name}'.",
                )

            bind_key = f"arg_{len(bind_values)}"
            if parameter_type.lower() in ("json", "jsonb") and not isinstance(value, str):
                value = json.dumps(value, ensure_ascii=False)
            bind_values[bind_key] = value
            typed_value = f"CAST(:{bind_key} AS {parameter_type})"
            if parameter_mode == "VARIADIC":
                if parameter is not parameter_definition[-1] or call_arguments:
                    raise HTTPException(
                        status_code=422,
                        detail="VARIADIC parameters must be the only input argument in the current Panel Function runtime.",
                    )
                call_arguments.append(f"VARIADIC {typed_value}")
                variadic_seen = True
            else:
                call_arguments.append(
                    f"{_quote_identifier(parameter_name)} => {typed_value}"
                )

        qualified_function = (
            f"{_quote_identifier(schema_name)}."
            f"{_quote_identifier(db_function_name)}"
        )

        call_sql = (
            f"SELECT {qualified_function}"
            f"({', '.join(call_arguments)})"
        )

        result = await session.execute(
            text(call_sql),
            bind_values,
        )

        return_type = definition["return_type"]
        returns_rows = _returns_rows(return_type)

        if returns_rows:
            output = [
                dict(row)
                for row in result.mappings().all()
            ]
        elif (return_type or "").strip().lower() == "void":
            output = None
        else:
            output = result.scalar_one_or_none()

        result_kind = _get_result_kind(
            return_type,
            returns_rows,
        )

        allowed_display_types, configured_options = (
            await _load_output_configuration(
                session=session,
                schema_name=schema_name,
                function_name=db_function_name,
            )
        )

        effective_options = dict(configured_options)
        effective_options.update(request.display_options)

        # Output configuration identity and Avatar assignment are trusted
        # database metadata and cannot be overridden by request options.
        effective_options["output_config_id"] = configured_options.get(
            "output_config_id"
        )
        effective_options["avatar_manager_id"] = configured_options.get(
            "avatar_manager_id"
        )
        effective_options["avatar_manager_desc"] = configured_options.get(
            "avatar_manager_desc"
        )
        for metadata_key in (
            "display_type",
            "presentation_definition",
            "renderer_key",
            "presentation_code",
            "config_code",
        ):
            effective_options[metadata_key] = configured_options.get(
                metadata_key
            )

        formatted_result = format_function_result(
            result=output,
            result_kind=result_kind,
            display_options=effective_options,
            allowed_display_types=allowed_display_types,
        )

        formatted_result["metadata"].update({
            "schema_name": schema_name,
            "function_name": db_function_name,
            "return_type": return_type,
            "result_kind": result_kind,
            "output_definition": definition["output_definition"],
            "renderer_key": effective_options.get("renderer_key"),
            "presentation_code": effective_options.get(
                "presentation_code"
            ),
            "config_code": effective_options.get("config_code"),
            "output_config_id": effective_options.get("output_config_id"),
            "avatar_manager_id": effective_options.get("avatar_manager_id"),
            "avatar_manager_desc": effective_options.get("avatar_manager_desc"),
        })

        response_payload = {
            "status": "SUCCESS",
            "function_name": function_name,
            "return_type": return_type,
            "result_kind": result_kind,
            "result": output,
            "display": formatted_result,
        }

        # Commit the transaction only after execution and formatting succeed.
        await session.commit()

        return response_payload
    
    except HTTPException:
        await session.rollback()
        raise

    except ValueError as exc:
        raise HTTPException(
            status_code=422,
            detail=str(exc),
        ) from exc

    except SQLAlchemyError as exc:
        await session.rollback()
        logger.exception(
            "Panel function execution failed: %s",
            function_name,
        )
        raise HTTPException(
            status_code=500,
            detail="Database error while executing Panel Function.",
        ) from exc

    except Exception as exc:
        await session.rollback()
        logger.exception(
            "Unexpected Panel function execution error: %s",
            function_name,
        )
        raise HTTPException(
            status_code=500,
            detail="Unexpected error while executing Panel Function.",
        ) from exc