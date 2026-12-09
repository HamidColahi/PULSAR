# ===============================================
# File: Pulsar/backend/general/functions/function_onboarding.py
# Description: Function Onboarding validation and deterministic metadata provisioning
# Modified: 2026-12-09 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from __future__ import annotations

import json
import re
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.auth.dependencies import get_current_user
from general.permissions.service import (
    require_page_view_access,
    require_permission,
)
from general.functions.function_result_formatter import (
    SUPPORTED_DISPLAY_TYPES,
)

router = APIRouter(
    prefix="/functions/onboarding",
    tags=["Function Onboarding"],
)

ONBOARDING_PERMISSION = "FUNCTION.ONBOARDING.MANAGE"

TYPE_ALIASES = {
    "int2": "smallint",
    "int4": "integer",
    "int8": "bigint",
    "bool": "boolean",
    "varchar": "character varying",
    "decimal": "numeric",
    "float4": "real",
    "float8": "double precision",
}


class FunctionOnboardingValidationRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    function_name: str = Field(min_length=1, max_length=255)
    page_key: str = Field(min_length=1, max_length=255)
    selected_pb_id: int | None = Field(default=None, ge=1)


class FunctionOnboardingBinding(BaseModel):
    model_config = ConfigDict(extra="forbid")

    parameter_name: str = Field(min_length=1, max_length=255)
    source_type: str = Field(min_length=1, max_length=32)
    source_path: str | None = Field(default=None, max_length=512)
    static_value: Any = None
    binding_options: dict[str, Any] = Field(default_factory=dict)


class FunctionOnboardingApplyRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    function_name: str = Field(min_length=1, max_length=255)
    page_key: str = Field(min_length=1, max_length=255)
    cartable_key: str = Field(min_length=1, max_length=255)
    selected_pb_id: int | None = Field(default=None, ge=1)
    bindings: list[FunctionOnboardingBinding] = Field(min_length=1, max_length=100)


def validate_binding_source(binding: FunctionOnboardingBinding) -> str | None:
    """Validate a binding source and return its normalized source path."""
    source_type = binding.source_type.strip().upper()
    source_path = (binding.source_path or "").strip() or None

    if source_type in {"SELECTED_RECORD", "PARENT_RECORD", "RUNTIME_CONTEXT", "PROFILE"}:
        if not source_path or not re.fullmatch(
            r"[A-Za-z_][A-Za-z0-9_]*(?:\.(?:[A-Za-z_][A-Za-z0-9_]*|[0-9]+))*",
            source_path,
        ):
            raise HTTPException(
                status_code=422,
                detail=f"A valid explicit source_path is required for '{binding.parameter_name}'.",
            )
        if source_type == "PROFILE" and source_path not in {
            "user_id", "email", "profile_id"
        }:
            raise HTTPException(
                status_code=422,
                detail="PROFILE source_path must be user_id, email, or profile_id.",
            )
    elif source_type == "STATIC":
        if binding.static_value is None:
            raise HTTPException(
                status_code=422,
                detail=f"STATIC binding '{binding.parameter_name}' requires a non-null JSON value.",
            )
        source_path = None
    elif source_type == "USER_INPUT":
        source_path = None
    else:
        raise HTTPException(
            status_code=422,
            detail=f"Unsupported binding source '{source_type}'.",
        )

    return source_path


def normalize_postgres_type(value: Any) -> str:
    """Normalize PostgreSQL type aliases and typmods for catalog comparison."""
    normalized = re.sub(r"\s+", " ", str(value or "").strip().lower())
    normalized = re.sub(r"\s*\(\s*\d+(?:\s*,\s*\d+)?\s*\)", "", normalized)
    return TYPE_ALIASES.get(normalized, normalized)


def compare_function_contract(
    definition: dict[str, Any],
    catalog: dict[str, Any],
) -> list[dict[str, Any]]:
    """Compare registered input parameters and return type with pg_catalog evidence."""
    checks: list[dict[str, Any]] = []
    parameters = definition.get("parameter_definition")

    if not isinstance(parameters, list):
        return [{
            "code": "PARAMETER_CONTRACT",
            "status": "BLOCKED",
            "message": "Registry parameter_definition must be a JSON array.",
        }]

    expected = [
        item for item in parameters
        if isinstance(item, dict)
        and str(item.get("mode", "IN")).upper() != "OUT"
    ]
    expected_names = [str(item.get("name") or "") for item in expected]
    input_modes = [
        str(item.get("mode", "IN")).upper()
        for item in expected
    ]
    unsupported_modes = [
        mode for mode in input_modes
        if mode not in {"IN", "VARIADIC"}
    ]
    variadic_count = input_modes.count("VARIADIC")
    mode_supported = not unsupported_modes and (
        variadic_count == 0
        or (variadic_count == 1 and len(expected) == 1)
    )
    checks.append({
        "code": "PARAMETER_MODE_SUPPORT",
        "status": "PASS" if mode_supported else "BLOCKED",
        "message": (
            "All input parameter modes are supported by the current Panel Function runtime."
            if mode_supported
            else "The current Panel Function runtime supports IN parameters and a sole VARIADIC input only; INOUT and other modes are unsupported."
        ),
        "unsupported_modes": unsupported_modes,
        "variadic_count": variadic_count,
        "input_parameter_count": len(expected),
    })
    expected_types = [
        normalize_postgres_type(item.get("type"))
        for item in expected
    ]
    actual_names = list(catalog.get("parameter_names") or [])
    actual_types = [
        normalize_postgres_type(item)
        for item in (catalog.get("parameter_types") or [])
    ]

    names_match = expected_names == actual_names
    types_match = expected_types == actual_types
    if names_match and types_match:
        checks.append({
            "code": "PARAMETER_CONTRACT",
            "status": "PASS",
            "message": "Registered parameter names and types match pg_catalog.",
        })
    else:
        checks.append({
            "code": "PARAMETER_CONTRACT",
            "status": "BLOCKED",
            "message": "Registered parameter names or types differ from the installed PostgreSQL signature.",
            "expected": [
                {"name": name, "type": expected_types[index]}
                for index, name in enumerate(expected_names)
            ],
            "actual": [
                {"name": name, "type": actual_types[index] if index < len(actual_types) else None}
                for index, name in enumerate(actual_names)
            ],
        })

    default_count = int(catalog.get("default_count") or 0)
    optional_indexes = [
        index for index, item in enumerate(expected)
        if item.get("required", True) is False
    ]
    required_indexes = [
        index for index, item in enumerate(expected)
        if item.get("required", True) is True
    ]
    first_default_index = len(expected) - default_count
    defaults_match = (
        all(index >= first_default_index for index in optional_indexes)
        and all(index < first_default_index for index in required_indexes)
    )
    checks.append({
        "code": "PARAMETER_DEFAULTS",
        "status": "PASS" if defaults_match else "BLOCKED",
        "message": (
            "Required/optional metadata is compatible with PostgreSQL defaults."
            if defaults_match
            else "Required/optional metadata is inconsistent with PostgreSQL trailing default arguments."
        ),
        "registered_optional_parameters": len(optional_indexes),
        "postgres_default_count": default_count,
    })

    expected_return = normalize_postgres_type(definition.get("return_type"))
    actual_return = normalize_postgres_type(catalog.get("return_type"))
    checks.append({
        "code": "RETURN_TYPE",
        "status": "PASS" if expected_return == actual_return else "BLOCKED",
        "message": (
            "Registered return type matches pg_catalog."
            if expected_return == actual_return
            else "Registered return type differs from the installed PostgreSQL function."
        ),
        "expected": expected_return,
        "actual": actual_return,
    })

    return checks


def _check(
    code: str,
    status: str,
    message: str,
    **details: Any,
) -> dict[str, Any]:
    result = {
        "code": code,
        "status": status,
        "message": message,
    }
    if details:
        result["details"] = details
    return result


OUTPUT_PROFILES = {
    "document": {
        "output_type_code": "json",
        "renderer_key": "json-view",
        "presentation_code": "json",
        "display_options": {"pretty": True},
    },
    "collection": {
        "output_type_code": "table",
        "renderer_key": "data-grid",
        "presentation_code": "table",
        "display_options": {},
    },
    "scalar": {
        "output_type_code": "value",
        "renderer_key": "json-view",
        "presentation_code": "value",
        "display_options": {},
    },
}


SCALAR_COLLECTION_TYPES = {
    "smallint", "integer", "bigint", "numeric", "real",
    "double precision", "boolean", "text", "character varying",
    "character", "date", "time", "time without time zone",
    "time with time zone", "timestamp",
    "timestamp without time zone", "timestamp with time zone",
    "interval", "uuid", "bytea", "json", "jsonb", "xml",
    "inet", "cidr", "macaddr", "money",
}


def resolve_output_profile(output_definition: Any) -> dict[str, Any] | None:
    """Resolve only output profiles whose presentation is deterministic."""
    if not isinstance(output_definition, dict):
        return None
    kind = str(output_definition.get("kind") or "").strip().lower()
    data_type = normalize_postgres_type(output_definition.get("data_type"))
    if kind == "none" or data_type == "void":
        return None
    if kind == "collection":
        if data_type in {"record", "table"}:
            return dict(OUTPUT_PROFILES["collection"])
        if data_type in SCALAR_COLLECTION_TYPES:
            return {
                "output_type_code": "json",
                "renderer_key": "json-view",
                "presentation_code": "json",
                "display_options": {"pretty": True},
            }
        return None
    profile = OUTPUT_PROFILES.get(kind)
    if profile is None:
        return None
    if kind == "document" and data_type not in {"json", "jsonb"}:
        return None
    return dict(profile)


def resolve_parameter_panel_binding(parameter: dict[str, Any]) -> dict[str, Any] | None:
    """Read an explicit panel_binding declaration without inferring from names."""
    declaration = parameter.get("panel_binding")
    if declaration is None:
        return None
    if not isinstance(declaration, dict):
        raise HTTPException(
            status_code=409,
            detail=f"panel_binding metadata for '{parameter.get('name')}' must be an object.",
        )
    source_type = declaration.get("source_type")
    source_path = declaration.get("source_path")
    binding_options = declaration.get("binding_options", {})
    if not isinstance(source_type, str) or (
        source_path is not None and not isinstance(source_path, str)
    ):
        raise HTTPException(
            status_code=409,
            detail=f"panel_binding source metadata for '{parameter.get('name')}' has invalid types.",
        )
    if not isinstance(binding_options, dict):
        raise HTTPException(
            status_code=409,
            detail=f"panel_binding binding_options for '{parameter.get('name')}' must be an object.",
        )
    binding = FunctionOnboardingBinding(
        parameter_name=str(parameter.get("name") or ""),
        source_type=source_type,
        source_path=source_path,
        static_value=declaration.get("static_value"),
        binding_options=binding_options,
    )
    source_path = validate_binding_source(binding)
    return {
        "parameter_name": binding.parameter_name,
        "source_type": binding.source_type.strip().upper(),
        "source_path": source_path,
        "static_value": binding.static_value,
        "binding_options": binding.binding_options,
    }


@router.post("/validate")
async def validate_function_onboarding(
    request: FunctionOnboardingValidationRequest,
    session: AsyncSession = Depends(get_async_session),
    current_user: Any = Depends(get_current_user),
):
    """Inspect Function readiness without executing or mutating the Function or Panel."""
    function_name = request.function_name.strip()
    page_key = request.page_key.strip()

    if not getattr(current_user, "is_active", False):
        raise HTTPException(
            status_code=403,
            detail="Your account is inactive.",
        )

    if not function_name or not page_key:
        raise HTTPException(
            status_code=422,
            detail="Function name and source page key are required.",
        )

    await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key=page_key,
    )
    await require_permission(
        session=session,
        user_id=str(current_user.id),
        permission_code=ONBOARDING_PERMISSION,
        page_key=page_key,
    )

    registry_result = await session.execute(
        text(
            """
            SELECT
                function_name,
                schema_name,
                return_type,
                parameter_definition,
                description,
                documentation,
                state,
                is_active,
                c_pb_id
            FROM pulsar.t_function_definition
            WHERE function_name = :function_name
            """
        ),
        {"function_name": function_name},
    )
    definition_row = registry_result.mappings().first()

    if definition_row is None:
        raise HTTPException(
            status_code=404,
            detail="The selected Function was not found in t_function_definition.",
        )

    definition = dict(definition_row)
    if (
        request.selected_pb_id is not None
        and int(definition["c_pb_id"]) != request.selected_pb_id
    ):
        raise HTTPException(
            status_code=409,
            detail="The selected Function does not belong to the current Product Backlog context.",
        )

    catalog_result = await session.execute(
        text(
            """
            SELECT
                p.oid::bigint AS function_oid,
                p.pronargs AS input_argument_count,
                p.pronargdefaults AS default_count,
                ARRAY(
                    SELECT p.proargnames[argument_mode.ordinality]
                    FROM unnest(
                        COALESCE(
                            p.proargmodes,
                            array_fill('i'::"char", ARRAY[p.pronargs])
                        )
                    ) WITH ORDINALITY
                      AS argument_mode(mode, ordinality)
                    WHERE argument_mode.mode IN ('i', 'b', 'v')
                    ORDER BY argument_mode.ordinality
                ) AS parameter_names,
                ARRAY(
                    SELECT format_type(argument_type.argument_type, NULL)
                    FROM unnest(
                        COALESCE(p.proallargtypes, p.proargtypes::oid[])
                    ) WITH ORDINALITY
                      AS argument_type(argument_type, ordinality)
                    INNER JOIN unnest(
                        COALESCE(
                            p.proargmodes,
                            array_fill('i'::"char", ARRAY[p.pronargs])
                        )
                    ) WITH ORDINALITY
                      AS argument_mode(mode, ordinality)
                        USING (ordinality)
                    WHERE argument_mode.mode IN ('i', 'b', 'v')
                    ORDER BY argument_type.ordinality
                ) AS parameter_types,
                pg_get_function_arguments(p.oid) AS actual_parameters,
                pg_get_function_result(p.oid) AS return_type,
                p.prokind::text AS function_kind,
                obj_description(p.oid, 'pg_proc') AS function_comment
            FROM pg_catalog.pg_proc p
            INNER JOIN pg_catalog.pg_namespace n
                ON n.oid = p.pronamespace
            WHERE n.nspname = :schema_name
              AND p.proname = :function_name
            ORDER BY p.oid
            """
        ),
        {
            "schema_name": definition["schema_name"],
            "function_name": function_name,
        },
    )
    catalog_rows = [
        dict(row) for row in catalog_result.mappings().all()
    ]

    checks: list[dict[str, Any]] = []
    questions: list[dict[str, str]] = []

    if not catalog_rows:
        checks.append(_check(
            "POSTGRES_FUNCTION",
            "BLOCKED",
            "No installed PostgreSQL function with the registered schema and name was found.",
        ))
    elif len(catalog_rows) > 1:
        checks.append(_check(
            "POSTGRES_FUNCTION",
            "BLOCKED",
            "Multiple PostgreSQL overloads were found; the current PULSAR registry identifies Functions by name only.",
            overload_count=len(catalog_rows),
        ))
    else:
        catalog = catalog_rows[0]
        if str(catalog.get("function_kind") or "").strip().lower() != "f":
            checks.append(_check(
                "POSTGRES_FUNCTION",
                "BLOCKED",
                "The registered database object is not a normal PostgreSQL function.",
                function_kind=catalog["function_kind"],
            ))
        else:
            checks.append(_check(
                "POSTGRES_FUNCTION",
                "PASS",
                "Exactly one normal PostgreSQL function was found.",
                function_oid=catalog["function_oid"],
                actual_parameters=catalog["actual_parameters"],
            ))
            checks.extend(compare_function_contract(definition, catalog))

        comment = str(catalog.get("function_comment") or "").strip()
        checks.append(_check(
            "FUNCTION_COMMENT",
            "PASS" if comment else "NEEDS_DEVELOPER_INPUT",
            "An English function comment is present."
            if comment
            else "A meaningful English COMMENT ON FUNCTION is required by the PULSAR NewFunc lifecycle.",
        ))
        if not comment:
            questions.append({
                "code": "FUNCTION_COMMENT",
                "question": "Add a meaningful English COMMENT ON FUNCTION describing purpose, behavior, and side effects or read-only guarantees.",
            })

    checks.append(_check(
        "REGISTRY_STATE",
        "PASS",
        "The Function has a registered lifecycle state.",
        state=definition["state"],
        is_active=bool(definition["is_active"]),
    ))

    missing_docs = []
    if not str(definition.get("description") or "").strip():
        missing_docs.append("description")
    if not str(definition.get("documentation") or "").strip():
        missing_docs.append("documentation")
    checks.append(_check(
        "REGISTRY_DOCUMENTATION",
        "PASS" if not missing_docs else "NEEDS_DEVELOPER_INPUT",
        "Function description and documentation are present."
        if not missing_docs
        else "Function registry documentation is incomplete.",
        missing_fields=missing_docs,
    ))
    if missing_docs:
        questions.append({
            "code": "REGISTRY_DOCUMENTATION",
            "question": "Provide the missing Function description/documentation fields: "
            + ", ".join(missing_docs) + ".",
        })

    output_result = await session.execute(
        text(
            """
            SELECT
                output_config_id,
                config_code,
                output_type_code,
                renderer_key,
                presentation_code,
                is_default,
                priority
            FROM pulsar.t_function_output_config
            WHERE schema_name = :schema_name
              AND function_name = :function_name
              AND is_active IS TRUE
            ORDER BY is_default DESC, priority, config_code
            """
        ),
        {
            "schema_name": definition["schema_name"],
            "function_name": function_name,
        },
    )
    output_configs = [
        dict(row) for row in output_result.mappings().all()
    ]
    supported_output_types = set(SUPPORTED_DISPLAY_TYPES)
    unsupported_output_types = [
        item["output_type_code"]
        for item in output_configs
        if str(item.get("output_type_code") or "").strip().lower()
        not in supported_output_types
    ]
    has_default_output = any(
        item.get("is_default") is True
        for item in output_configs
    )
    if not output_configs:
        output_status = "NEEDS_DEVELOPER_INPUT"
        output_message = "No active Function output configuration exists."
    elif unsupported_output_types:
        output_status = "BLOCKED"
        output_message = "One or more output configurations use unsupported output types."
    elif not has_default_output:
        output_status = "NEEDS_DEVELOPER_INPUT"
        output_message = "No active output configuration is marked as default."
    else:
        output_status = "PASS"
        output_message = "Active output configuration exists with supported output types and a default."
    checks.append(_check(
        "OUTPUT_CONFIGURATION",
        output_status,
        output_message,
        configurations=output_configs,
        unsupported_output_types=unsupported_output_types,
    ))
    if not output_configs or not has_default_output:
        questions.append({
            "code": "OUTPUT_CONFIGURATION",
            "question": "Select an output type, supported renderer, presentation mode, and one active default configuration for this Function.",
        })
    if unsupported_output_types:
        questions.append({
            "code": "OUTPUT_TYPE_SUPPORT",
            "question": (
                "Replace unsupported output types with a supported presentation type: "
                + ", ".join(str(item) for item in unsupported_output_types)
                + "."
            ),
        })

    panel_result = await session.execute(
        text(
            """
            SELECT
                cp.c_cartable_key,
                cp.c_panel_type,
                cp.c_panel_state,
                COALESCE(
                    ARRAY_AGG(binding.parameter_name)
                        FILTER (WHERE binding.is_active IS TRUE),
                    ARRAY[]::text[]
                ) AS active_binding_names
            FROM pulsar.t_cartable_panel cp
            LEFT JOIN pulsar.t_cartable_panel_function_parameter binding
                ON binding.c_cartable_key = cp.c_cartable_key
               AND binding.c_panel_key = cp.c_panel_key
            WHERE cp.c_panel_key = :function_name
            GROUP BY
                cp.c_cartable_key,
                cp.c_panel_type,
                cp.c_panel_state
            ORDER BY cp.c_cartable_key
            """
        ),
        {"function_name": function_name},
    )
    panels = [
        dict(row) for row in panel_result.mappings().all()
    ]

    binding_detail_result = await session.execute(
        text(
            """
            SELECT
                c_cartable_key,
                parameter_name,
                source_type,
                source_path,
                static_value,
                binding_options,
                is_active
            FROM pulsar.t_cartable_panel_function_parameter
            WHERE c_panel_key = :function_name
            ORDER BY c_cartable_key, parameter_name
            """
        ),
        {"function_name": function_name},
    )
    bindings_by_cartable: dict[str, dict[str, dict[str, Any]]] = {}
    for binding_row in binding_detail_result.mappings().all():
        binding = dict(binding_row)
        bindings_by_cartable.setdefault(
            binding["c_cartable_key"], {}
        )[binding["parameter_name"]] = binding

    input_parameters = [
        item for item in (definition.get("parameter_definition") or [])
        if isinstance(item, dict)
        and str(item.get("mode", "IN")).upper() in {"IN", "VARIADIC"}
    ]
    binding_targets = []
    for panel in panels:
        panel_bindings = bindings_by_cartable.get(
            panel["c_cartable_key"], {}
        )
        active_names = {
            name for name, binding in panel_bindings.items()
            if binding.get("is_active") is True
        }
        missing_required = [
            {
                "name": item.get("name"),
                "type": item.get("type"),
                "mode": str(item.get("mode", "IN")).upper(),
                "required": True,
            }
            for item in input_parameters
            if item.get("required", True)
            and item.get("name") not in active_names
        ]
        optional_unbound = [
            {
                "name": item.get("name"),
                "type": item.get("type"),
                "mode": str(item.get("mode", "IN")).upper(),
                "required": False,
            }
            for item in input_parameters
            if item.get("required", True) is False
            and item.get("name") not in active_names
        ]
        binding_targets.append({
            "cartable_key": panel["c_cartable_key"],
            "panel_type": panel["c_panel_type"],
            "panel_state": panel["c_panel_state"],
            "missing_required_parameters": missing_required,
            "optional_unbound_parameters": optional_unbound,
            "existing_bindings": [
                {
                    "parameter_name": name,
                    "source_type": binding.get("source_type"),
                    "source_path": binding.get("source_path"),
                    "is_active": bool(binding.get("is_active")),
                }
                for name, binding in panel_bindings.items()
            ],
        })

    if not panels:
        checks.append(_check(
            "PANEL_PLACEMENT",
            "NEEDS_DEVELOPER_INPUT",
            "The Function is not configured in a Cartable Panel.",
        ))
        questions.append({
            "code": "PANEL_PLACEMENT",
            "question": "Which host Cartable page should expose this Function Panel?",
        })
    else:
        panel_summaries = []
        input_parameters = [
            item for item in (definition.get("parameter_definition") or [])
            if isinstance(item, dict)
            and str(item.get("mode", "IN")).upper() != "OUT"
        ]
        for panel in panels:
            active_names = set(panel.get("active_binding_names") or [])
            missing_required = [
                item.get("name")
                for item in input_parameters
                if item.get("required", True)
                and item.get("name") not in active_names
            ]
            unknown_bindings = sorted(
                active_names
                - {item.get("name") for item in input_parameters}
            )
            panel_summaries.append({
                "cartable_key": panel["c_cartable_key"],
                "panel_type": panel["c_panel_type"],
                "panel_state": panel["c_panel_state"],
                "missing_required_bindings": missing_required,
                "unknown_bindings": unknown_bindings,
            })
            if panel["c_panel_type"] != "FUNCTION":
                questions.append({
                    "code": "PANEL_TYPE",
                    "question": (
                        f"Cartable '{panel['c_cartable_key']}' has a non-FUNCTION entry for this Function; "
                        "confirm the intended Panel type."
                    ),
                })
            if panel["c_panel_state"] != "active":
                questions.append({
                    "code": "PANEL_STATE",
                    "question": (
                        f"Review the inactive Panel entry on Cartable "
                        f"'{panel['c_cartable_key']}' before making it available."
                    ),
                })
            if missing_required:
                questions.append({
                    "code": "PARAMETER_BINDINGS",
                    "question": (
                        f"Configure sources for required parameters on "
                        f"Cartable '{panel['c_cartable_key']}': "
                        + ", ".join(str(item) for item in missing_required)
                        + "."
                    ),
                })
            if unknown_bindings:
                questions.append({
                    "code": "UNKNOWN_PARAMETER_BINDINGS",
                    "question": (
                        f"Remove or correct bindings not declared by the Function contract on "
                        f"Cartable '{panel['c_cartable_key']}': "
                        + ", ".join(unknown_bindings)
                        + "."
                    ),
                })

        panels_valid = all(
            item["panel_type"] == "FUNCTION"
            and item["panel_state"] == "active"
            and not item["missing_required_bindings"]
            and not item["unknown_bindings"]
            for item in panel_summaries
        )
        checks.append(_check(
            "PANEL_CONFIGURATION",
            "PASS" if panels_valid else "NEEDS_DEVELOPER_INPUT",
            "Existing Panel entries use FUNCTION type and have complete required bindings."
            if panels_valid
            else "Existing Panel entries require configuration review.",
            panels=panel_summaries,
        ))

    grant_result = await session.execute(
        text(
            """
            SELECT EXISTS (
                SELECT 1
                FROM pulsar.t_function_usracc
                WHERE function_name = :function_name
                  AND c_user_id = :user_id
                  AND c_func_state = 'active'
                  AND c_func_renderer IS TRUE
                  AND CURRENT_TIMESTAMP BETWEEN c_func_acc_start AND c_func_acc_end
            )
            """
        ),
        {
            "function_name": function_name,
            "user_id": str(current_user.id),
        },
    )
    has_runtime_grant = bool(grant_result.scalar())
    checks.append(_check(
        "CURRENT_USER_FUNCTION_ACCESS",
        "PASS" if has_runtime_grant else "WARNING",
        "The current user has an active Function renderer grant."
        if has_runtime_grant
        else "The current user does not currently have an active Function renderer grant; onboarding validation remains available, but runtime execution will require an authorized grant.",
    ))

    existing_question_codes = {
        item["code"] for item in questions
    }
    for check in checks:
        if (
            check.get("status") == "BLOCKED"
            and check.get("code") not in existing_question_codes
        ):
            questions.append({
                "code": check["code"],
                "question": (
                    "Resolve this blocked validation finding with the development team: "
                    + str(check.get("message") or check["code"])
                ),
            })

    statuses = {item["status"] for item in checks}
    if "BLOCKED" in statuses:
        overall_status = "INVALID"
    elif questions or "NEEDS_DEVELOPER_INPUT" in statuses:
        overall_status = "NEEDS_DEVELOPER_INPUT"
    elif "WARNING" in statuses:
        overall_status = "READY_FOR_REVIEW"
    else:
        overall_status = "READY_FOR_REVIEW"

    return {
        "workflow": "PULSAR_FUNCTION_ONBOARDING",
        "version": 1,
        "function": {
            "function_name": function_name,
            "schema_name": definition["schema_name"],
            "return_type": definition["return_type"],
            "c_pb_id": definition["c_pb_id"],
            "state": definition["state"],
            "is_active": bool(definition["is_active"]),
        },
        "source_page_key": page_key,
        "status": overall_status,
        "checks": checks,
        "developer_questions": questions,
        "binding_targets": binding_targets,
        "execution_performed": False,
        "database_mutations_performed": False,
        "next_step": (
            "Resolve blocked contract issues before configuring the Panel."
            if overall_status == "INVALID"
            else "Collect developer decisions, then continue with metadata generation and verification."
            if overall_status == "NEEDS_DEVELOPER_INPUT"
            else "Review the validation report and continue with controlled Panel configuration."
        ),
    }


@router.post("/provision")
async def provision_function_onboarding(
    request: FunctionOnboardingValidationRequest,
    http_request: Request,
    session: AsyncSession = Depends(get_async_session),
    current_user: Any = Depends(get_current_user),
):
    """Provision deterministic output configs and explicitly declared Panel bindings."""
    function_name = request.function_name.strip()
    page_key = request.page_key.strip()
    if not function_name or not page_key:
        raise HTTPException(status_code=422, detail="Function name and source page key are required.")
    if not getattr(current_user, "is_active", False):
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    await require_page_view_access(session, str(current_user.id), page_key)
    await require_permission(
        session=session,
        user_id=str(current_user.id),
        permission_code=ONBOARDING_PERMISSION,
        page_key=page_key,
    )

    definition_result = await session.execute(
        text("""
            SELECT function_name, schema_name, return_type, parameter_definition,
                   output_definition, state, is_active, c_pb_id
            FROM pulsar.t_function_definition
            WHERE function_name = :function_name
        """),
        {"function_name": function_name},
    )
    definition_row = definition_result.mappings().first()
    if definition_row is None:
        raise HTTPException(status_code=404, detail="Function definition was not found.")
    definition = dict(definition_row)
    if request.selected_pb_id is not None and (
        definition["c_pb_id"] is None
        or int(definition["c_pb_id"]) != request.selected_pb_id
    ):
        raise HTTPException(status_code=409, detail="Function Product Backlog context does not match.")

    catalog_result = await session.execute(
        text("""
            SELECT
                p.pronargdefaults AS default_count,
                ARRAY(
                    SELECT p.proargnames[argument_mode.ordinality]
                    FROM unnest(
                        COALESCE(
                            p.proargmodes,
                            array_fill('i'::"char", ARRAY[p.pronargs])
                        )
                    ) WITH ORDINALITY
                      AS argument_mode(mode, ordinality)
                    WHERE argument_mode.mode IN ('i', 'b', 'v')
                    ORDER BY argument_mode.ordinality
                ) AS parameter_names,
                ARRAY(
                    SELECT format_type(argument_type.argument_type, NULL)
                    FROM unnest(
                        COALESCE(p.proallargtypes, p.proargtypes::oid[])
                    ) WITH ORDINALITY
                      AS argument_type(argument_type, ordinality)
                    INNER JOIN unnest(
                        COALESCE(
                            p.proargmodes,
                            array_fill('i'::"char", ARRAY[p.pronargs])
                        )
                    ) WITH ORDINALITY
                      AS argument_mode(mode, ordinality)
                        USING (ordinality)
                    WHERE argument_mode.mode IN ('i', 'b', 'v')
                    ORDER BY argument_type.ordinality
                ) AS parameter_types,
                pg_get_function_result(p.oid) AS return_type,
                p.prokind::text AS function_kind
            FROM pg_catalog.pg_proc p
            INNER JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
            WHERE n.nspname = :schema_name
              AND p.proname = :function_name
            ORDER BY p.oid
        """),
        {
            "schema_name": definition["schema_name"],
            "function_name": function_name,
        },
    )
    catalog_rows = [dict(row) for row in catalog_result.mappings().all()]
    if (
        len(catalog_rows) != 1
        or str(catalog_rows[0].get("function_kind") or "").strip().lower() != "f"
    ):
        raise HTTPException(
            status_code=409,
            detail="Provisioning requires exactly one installed normal PostgreSQL Function.",
        )
    contract_failures = [
        item for item in compare_function_contract(definition, catalog_rows[0])
        if item.get("status") == "BLOCKED"
    ]
    if contract_failures:
        raise HTTPException(
            status_code=409,
            detail={
                "message": "Function contract validation failed; no onboarding metadata was provisioned.",
                "checks": contract_failures,
            },
        )

    # Provisioning never activates or changes the lifecycle state of a Function.
    if not isinstance(definition.get("parameter_definition"), list):
        raise HTTPException(status_code=409, detail="Function parameter metadata must be a JSON array.")

    created_output_configs: list[str] = []
    unchanged_output_configs: list[str] = []
    unresolved_output: list[dict[str, str]] = []
    created_bindings: list[dict[str, str]] = []
    unchanged_bindings: list[dict[str, str]] = []
    unresolved_bindings: list[dict[str, str]] = []
    client_ip = http_request.client.host if http_request.client else None

    try:
        # Output Configuration: create one deterministic default only when none is active.
        existing_output_result = await session.execute(
            text("""
                SELECT config_code, is_default
                FROM pulsar.t_function_output_config
                WHERE schema_name = :schema_name
                  AND function_name = :function_name
                  AND is_active IS TRUE
                ORDER BY is_default DESC, priority, config_code
            """),
            {"schema_name": definition["schema_name"], "function_name": function_name},
        )
        existing_outputs = [dict(row) for row in existing_output_result.mappings().all()]
        if any(row.get("is_default") is True for row in existing_outputs):
            unchanged_output_configs.extend(
                str(row["config_code"]) for row in existing_outputs
            )
            profile = None
        else:
            profile = resolve_output_profile(definition.get("output_definition"))
            if profile is None:
                unresolved_output.append({
                    "code": "OUTPUT_CONFIGURATION",
                    "reason": "The Function output contract has no deterministic supported presentation profile.",
                })
            else:
                safe_identity = re.sub(
                    r"[^A-Z0-9_]+",
                    "_",
                    f"{definition['schema_name']}_{function_name}".upper(),
                ).strip("_")
                config_code = f"FUNCTION_{safe_identity}_AUTO"[:100]
                config_group = f"FUNCTION_{safe_identity}_AUTO"[:100]
                insert_result = await session.execute(
                    text("""
                        INSERT INTO pulsar.t_function_output_config
                        (
                            config_code, config_group, schema_name, function_name,
                            match_condition, output_type_code, renderer_key,
                            presentation_code, label_code, display_options,
                            is_default, priority, is_active
                        )
                        VALUES
                        (
                            :config_code, :config_group, :schema_name, :function_name,
                            '{}'::jsonb, :output_type_code, :renderer_key,
                            :presentation_code, NULL, CAST(:display_options AS jsonb),
                            TRUE, 10, TRUE
                        )
                        ON CONFLICT DO NOTHING
                        RETURNING config_code
                    """),
                    {
                        "config_code": config_code,
                        "config_group": config_group,
                        "schema_name": definition["schema_name"],
                        "function_name": function_name,
                        "output_type_code": profile["output_type_code"],
                        "renderer_key": profile["renderer_key"],
                        "presentation_code": profile["presentation_code"],
                        "display_options": json.dumps(profile["display_options"]),
                    },
                )
                inserted_code = insert_result.scalar_one_or_none()
                if inserted_code:
                    created_output_configs.append(str(inserted_code))
                else:
                    verify_result = await session.execute(
                        text("""
                            SELECT config_code, schema_name, function_name,
                                   output_type_code, renderer_key, presentation_code,
                                   display_options, is_default, is_active
                            FROM pulsar.t_function_output_config
                            WHERE config_code = :config_code
                        """),
                        {"config_code": config_code},
                    )
                    existing = verify_result.mappings().first()
                    if existing is None or (
                        existing["schema_name"] != definition["schema_name"]
                        or existing["function_name"] != function_name
                        or existing["output_type_code"] != profile["output_type_code"]
                        or existing["renderer_key"] != profile["renderer_key"]
                        or existing["presentation_code"] != profile["presentation_code"]
                        or existing["is_active"] is not True
                        or existing["is_default"] is not True
                    ):
                        unresolved_output.append({
                            "code": "OUTPUT_CONFIGURATION_CONFLICT",
                            "reason": "The deterministic config_code already exists with a different or inactive configuration; it was not overwritten.",
                        })
                    else:
                        unchanged_output_configs.append(str(existing["config_code"]))

        # Panel bindings: only explicit parameter_definition.panel_binding declarations are eligible.
        panel_result = await session.execute(
            text("""
                SELECT c_cartable_key, c_panel_key
                FROM pulsar.t_cartable_panel
                WHERE c_panel_key = :function_name
                  AND c_panel_type = 'FUNCTION'
                  AND c_panel_state = 'active'
                ORDER BY c_cartable_key
            """),
            {"function_name": function_name},
        )
        panels = [dict(row) for row in panel_result.mappings().all()]
        parameters = [
            item for item in definition["parameter_definition"]
            if isinstance(item, dict)
            and str(item.get("mode", "IN")).upper() in {"IN", "VARIADIC"}
        ]
        for panel in panels:
            cartable_key = str(panel["c_cartable_key"])
            await require_page_view_access(
                session=session,
                user_id=str(current_user.id),
                page_key=cartable_key,
            )
            for parameter in parameters:
                name = str(parameter.get("name") or "")
                if not name:
                    unresolved_bindings.append({
                        "cartable_key": cartable_key,
                        "parameter_name": "",
                        "reason": "Function parameter metadata contains an empty name.",
                    })
                    continue
                try:
                    declaration = resolve_parameter_panel_binding(parameter)
                except HTTPException as exc:
                    unresolved_bindings.append({
                        "cartable_key": cartable_key,
                        "parameter_name": name,
                        "reason": str(exc.detail),
                    })
                    continue
                if declaration is None:
                    if parameter.get("required", True):
                        configured_result = await session.execute(
                            text("""
                                SELECT is_active
                                FROM pulsar.t_cartable_panel_function_parameter
                                WHERE c_cartable_key = :cartable_key
                                  AND c_panel_key = :function_name
                                  AND parameter_name = :parameter_name
                            """),
                            {
                                "cartable_key": cartable_key,
                                "function_name": function_name,
                                "parameter_name": name,
                            },
                        )
                        configured = configured_result.mappings().first()
                        if configured is not None and configured["is_active"] is True:
                            unchanged_bindings.append({
                                "cartable_key": cartable_key,
                                "parameter_name": name,
                            })
                        else:
                            unresolved_bindings.append({
                                "cartable_key": cartable_key,
                                "parameter_name": name,
                                "reason": (
                                    "An inactive binding requires manual review."
                                    if configured is not None
                                    else "No explicit panel_binding metadata or existing active binding is available."
                                ),
                            })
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
                        "parameter_name": name,
                    },
                )
                current = existing_result.mappings().first()
                if current is not None:
                    same = (
                        current["source_type"] == declaration["source_type"]
                        and current["source_path"] == declaration["source_path"]
                        and current["static_value"] == declaration["static_value"]
                        and (current["binding_options"] or {}) == declaration["binding_options"]
                        and current["is_active"] is True
                    )
                    if same:
                        unchanged_bindings.append({
                            "cartable_key": cartable_key,
                            "parameter_name": name,
                        })
                    else:
                        unresolved_bindings.append({
                            "cartable_key": cartable_key,
                            "parameter_name": name,
                            "reason": "An existing binding differs or is inactive; it was preserved for manual review.",
                        })
                    continue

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
                            binding_options, is_active, log_state, log_user, log_ip
                        )
                        VALUES
                        (
                            :cartable_key, :function_name, :parameter_name,
                            :source_type, :source_path,
                            CASE WHEN :has_static_value THEN CAST(:static_value AS jsonb) ELSE NULL END,
                            CAST(:binding_options AS jsonb), TRUE, 'inserted', :log_user, :log_ip
                        )
                        ON CONFLICT (c_cartable_key, c_panel_key, parameter_name) DO NOTHING
                        RETURNING parameter_name
                    """),
                    {
                        "cartable_key": cartable_key,
                        "function_name": function_name,
                        "parameter_name": name,
                        "source_type": declaration["source_type"],
                        "source_path": declaration["source_path"],
                        "has_static_value": declaration["source_type"] == "STATIC",
                        "static_value": json.dumps(declaration["static_value"], ensure_ascii=False),
                        "binding_options": json.dumps(declaration["binding_options"], ensure_ascii=False),
                        "log_user": str(current_user.id),
                        "log_ip": client_ip,
                    },
                )
                inserted_binding = binding_insert_result.scalar_one_or_none()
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
                        "parameter_name": name,
                    },
                )
                saved = verify_result.mappings().first()
                if saved is not None and (
                    saved["source_type"] == declaration["source_type"]
                    and saved["source_path"] == declaration["source_path"]
                    and saved["static_value"] == declaration["static_value"]
                    and (saved["binding_options"] or {}) == declaration["binding_options"]
                    and saved["is_active"] is True
                ):
                    target_collection = (
                        created_bindings if inserted_binding else unchanged_bindings
                    )
                    target_collection.append({
                        "cartable_key": cartable_key,
                        "parameter_name": name,
                    })
                else:
                    unresolved_bindings.append({
                        "cartable_key": cartable_key,
                        "parameter_name": name,
                        "reason": "A concurrent or conflicting binding exists; no existing value was overwritten.",
                    })

        await session.commit()
    except Exception:
        await session.rollback()
        raise

    return {
        "status": "SUCCESS" if not unresolved_output and not unresolved_bindings else "NEEDS_DEVELOPER_INPUT",
        "function_name": function_name,
        "output_configurations": {
            "created": created_output_configs,
            "unchanged": unchanged_output_configs,
            "unresolved": unresolved_output,
        },
        "panel_bindings": {
            "created": created_bindings,
            "unchanged": unchanged_bindings,
            "unresolved": unresolved_bindings,
        },
        "execution_performed": False,
        "database_mutations_performed": bool(created_output_configs or created_bindings),
    }


@router.post("/bindings/apply")
async def apply_function_onboarding_bindings(
    request: FunctionOnboardingApplyRequest,
    http_request: Request,
    session: AsyncSession = Depends(get_async_session),
    current_user: Any = Depends(get_current_user),
):
    """Insert explicitly reviewed Function Panel bindings without executing the Function."""
    function_name = request.function_name.strip()
    page_key = request.page_key.strip()
    cartable_key = request.cartable_key.strip()

    if not function_name or not page_key or not cartable_key:
        raise HTTPException(status_code=422, detail="Function, source page, and target Cartable are required.")

    if not getattr(current_user, "is_active", False):
        raise HTTPException(status_code=403, detail="Your account is inactive.")

    await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key=page_key,
    )
    await require_page_view_access(
        session=session,
        user_id=str(current_user.id),
        page_key=cartable_key,
    )
    await require_permission(
        session=session,
        user_id=str(current_user.id),
        permission_code=ONBOARDING_PERMISSION,
        page_key=page_key,
    )

    definition_result = await session.execute(
        text(
            """
            SELECT schema_name, return_type, parameter_definition, state, is_active, c_pb_id
            FROM pulsar.t_function_definition
            WHERE function_name = :function_name
            """
        ),
        {"function_name": function_name},
    )
    definition_row = definition_result.mappings().first()
    if definition_row is None:
        raise HTTPException(status_code=404, detail="Function definition was not found.")

    definition = dict(definition_row)
    if definition["state"] != "ACTIVE" or not definition["is_active"]:
        raise HTTPException(status_code=409, detail="Only active registered Functions can be configured.")
    if request.selected_pb_id is not None and (
        definition["c_pb_id"] is None
        or int(definition["c_pb_id"]) != request.selected_pb_id
    ):
        raise HTTPException(status_code=409, detail="Function Product Backlog context does not match.")

    catalog_result = await session.execute(
        text(
            """
            SELECT
                p.pronargdefaults AS default_count,
                ARRAY(
                    SELECT p.proargnames[argument_mode.ordinality]
                    FROM unnest(
                        COALESCE(
                            p.proargmodes,
                            array_fill('i'::"char", ARRAY[p.pronargs])
                        )
                    ) WITH ORDINALITY
                      AS argument_mode(mode, ordinality)
                    WHERE argument_mode.mode IN ('i', 'b', 'v')
                    ORDER BY argument_mode.ordinality
                ) AS parameter_names,
                ARRAY(
                    SELECT format_type(argument_type.argument_type, NULL)
                    FROM unnest(
                        COALESCE(p.proallargtypes, p.proargtypes::oid[])
                    ) WITH ORDINALITY
                      AS argument_type(argument_type, ordinality)
                    INNER JOIN unnest(
                        COALESCE(
                            p.proargmodes,
                            array_fill('i'::"char", ARRAY[p.pronargs])
                        )
                    ) WITH ORDINALITY
                      AS argument_mode(mode, ordinality)
                        USING (ordinality)
                    WHERE argument_mode.mode IN ('i', 'b', 'v')
                    ORDER BY argument_type.ordinality
                ) AS parameter_types,
                pg_get_function_result(p.oid) AS return_type,
                p.prokind::text AS function_kind
            FROM pg_catalog.pg_proc p
            INNER JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
            WHERE n.nspname = :schema_name
              AND p.proname = :function_name
            ORDER BY p.oid
            """
        ),
        {
            "schema_name": definition["schema_name"],
            "function_name": function_name,
        },
    )
    catalog_rows = [dict(row) for row in catalog_result.mappings().all()]
    if len(catalog_rows) != 1 or str(catalog_rows[0].get("function_kind") or "").strip().lower() != "f":
        raise HTTPException(
            status_code=409,
            detail="The registered object must resolve to exactly one normal PostgreSQL function.",
        )

    contract_checks = compare_function_contract(definition, catalog_rows[0])
    blocked_contract_checks = [
        item for item in contract_checks if item.get("status") == "BLOCKED"
    ]
    if blocked_contract_checks:
        raise HTTPException(
            status_code=409,
            detail={
                "message": "Function registry metadata does not match the installed PostgreSQL signature.",
                "checks": blocked_contract_checks,
            },
        )

    panel_result = await session.execute(
        text(
            """
            SELECT c_panel_type, c_panel_state
            FROM pulsar.t_cartable_panel
            WHERE c_cartable_key = :cartable_key
              AND c_panel_key = :function_name
            """
        ),
        {"cartable_key": cartable_key, "function_name": function_name},
    )
    panel = panel_result.mappings().first()
    if panel is None or panel["c_panel_type"] != "FUNCTION" or panel["c_panel_state"] != "active":
        raise HTTPException(
            status_code=409,
            detail="An active FUNCTION Panel entry must exist on the selected Cartable before applying bindings.",
        )

    parameter_definition = definition["parameter_definition"]
    if not isinstance(parameter_definition, list):
        raise HTTPException(status_code=409, detail="Function parameter metadata must be a JSON array.")

    declared_inputs: dict[str, dict[str, Any]] = {}
    for item in parameter_definition:
        if not isinstance(item, dict):
            raise HTTPException(status_code=409, detail="Invalid Function parameter metadata.")
        mode = str(item.get("mode", "IN")).upper()
        if mode == "OUT":
            continue
        if mode not in {"IN", "VARIADIC"}:
            raise HTTPException(status_code=409, detail=f"Unsupported parameter mode '{mode}'.")
        name = str(item.get("name") or "")
        if not name or name in declared_inputs:
            raise HTTPException(status_code=409, detail="Function parameter names must be unique and non-empty.")
        declared_inputs[name] = item

    submitted: dict[str, FunctionOnboardingBinding] = {}
    for binding in request.bindings:
        name = binding.parameter_name.strip()
        if name in submitted:
            raise HTTPException(status_code=422, detail=f"Duplicate binding for parameter '{name}'.")
        if name not in declared_inputs:
            raise HTTPException(status_code=422, detail=f"'{name}' is not an input parameter of this Function.")

        source_type = binding.source_type.strip().upper()
        if source_type not in {"SELECTED_RECORD", "PARENT_RECORD", "RUNTIME_CONTEXT", "PROFILE", "STATIC", "USER_INPUT"}:
            raise HTTPException(status_code=422, detail=f"Unsupported binding source '{source_type}'.")

        source_path = validate_binding_source(binding)
        binding.source_type = source_type
        binding.source_path = source_path
        submitted[name] = binding

    existing_result = await session.execute(
        text(
            """
            SELECT parameter_name, source_type, source_path, static_value,
                   binding_options, is_active
            FROM pulsar.t_cartable_panel_function_parameter
            WHERE c_cartable_key = :cartable_key
              AND c_panel_key = :function_name
            """
        ),
        {"cartable_key": cartable_key, "function_name": function_name},
    )
    existing = {
        row["parameter_name"]: dict(row)
        for row in existing_result.mappings().all()
    }
    unknown_existing = sorted(set(existing) - set(declared_inputs))
    if unknown_existing:
        raise HTTPException(
            status_code=409,
            detail="Existing Panel bindings are not declared by this Function: "
            + ", ".join(unknown_existing),
        )

    for name, binding in submitted.items():
        current = existing.get(name)
        if current is None:
            continue
        proposed_source = binding.source_type.strip().upper()
        proposed_path = (binding.source_path or "").strip() or None
        same_value = (
            current["source_type"] == proposed_source
            and current["source_path"] == proposed_path
            and current["static_value"] == binding.static_value
            and (current["binding_options"] or {}) == binding.binding_options
            and current["is_active"] is True
        )
        if not same_value:
            raise HTTPException(
                status_code=409,
                detail=f"Binding '{name}' already exists with a different or inactive configuration. Review it manually; automatic replacement is not allowed.",
            )

    effective_names = {
        name for name, row in existing.items()
        if row.get("is_active") is True
    } | set(submitted)
    missing_required = [
        name for name, parameter in declared_inputs.items()
        if parameter.get("required", True) and name not in effective_names
    ]
    if missing_required:
        raise HTTPException(
            status_code=422,
            detail="Missing required bindings: " + ", ".join(missing_required),
        )

    created_names: list[str] = []
    unchanged_names: list[str] = []
    client_ip = http_request.client.host if http_request.client else None

    try:
        for name, binding in submitted.items():
            if name in existing:
                unchanged_names.append(name)
                continue
            await session.execute(
                text(
                    """
                    INSERT INTO pulsar.t_cartable_panel_function_parameter
                    (
                        c_cartable_key, c_panel_key, parameter_name,
                        source_type, source_path, static_value,
                        binding_options, is_active, log_state, log_user, log_ip
                    )
                    VALUES
                    (
                        :cartable_key, :function_name, :parameter_name,
                        :source_type, :source_path,
                        CASE WHEN :has_static_value THEN CAST(:static_value AS jsonb) ELSE NULL END,
                        CAST(:binding_options AS jsonb), TRUE, 'inserted', :log_user, :log_ip
                    )
                    """
                ),
                {
                    "cartable_key": cartable_key,
                    "function_name": function_name,
                    "parameter_name": name,
                    "source_type": binding.source_type.strip().upper(),
                    "source_path": (binding.source_path or "").strip() or None,
                    "has_static_value": binding.source_type.strip().upper() == "STATIC",
                    "static_value": json.dumps(binding.static_value, ensure_ascii=False),
                    "binding_options": json.dumps(binding.binding_options, ensure_ascii=False),
                    "log_user": str(current_user.id),
                    "log_ip": client_ip,
                },
            )
            created_names.append(name)

        await session.commit()
    except Exception:
        await session.rollback()
        raise

    return {
        "status": "SUCCESS",
        "function_name": function_name,
        "cartable_key": cartable_key,
        "created": created_names,
        "unchanged": unchanged_names,
        "execution_performed": False,
        "database_mutations_performed": bool(created_names),
    }
