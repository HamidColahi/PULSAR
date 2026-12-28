# ===============================================
# File: Pulsar/backend/colony/api_registry.py
#
# Description:
# Central registry for Colony development APIs
#
# Change Date: 2026-12-11 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from dataclasses import dataclass
from types import MappingProxyType
from typing import Mapping

from fastapi import APIRouter
from fastapi.routing import APIRoute


@dataclass(frozen=True, slots=True)
class APIEndpointDefinition:
    api_code: str
    http_method: str
    path: str
    handler_name: str
    description: str


_ENDPOINTS = (
    APIEndpointDefinition(
        api_code="COLONY_PROJECT_DEVELOPMENT_OPTIONS",
        http_method="GET",
        path="/colony/projects/{project_id}/development-options",
        handler_name="get_project_development_options",
        description="Evaluate Colony Table 1 and project backlog state to return deterministic development options.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_PROJECT_DEVELOPMENT_OPTION_SELECT",
        http_method="POST",
        path="/colony/projects/{project_id}/development-options/select",
        handler_name="select_project_development_option",
        description="Revalidate and atomically execute one or more explicitly selected, compatibility-validated Colony guidance actions.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_ACTIVITY_DIAGRAM_READ",
        http_method="GET",
        path="/colony/activity-diagrams/{pb_id}/{diagram_sb_id}",
        handler_name="get_colony_activity_diagram",
        description="Read an Activity Diagram from Sprint Backlog rows scoped by its Product Backlog identifier.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_ACTIVITY_DIAGRAM_OBJECT_ACTION_CREATE",
        http_method="POST",
        path="/colony/activity-diagrams/{pb_id}/{diagram_sb_id}/object-actions",
        handler_name="create_colony_activity_diagram_object_action",
        description="Create or reuse an Object Action through its authoritative Table 1 SB rule.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_ACTIVITY_DIAGRAM_INQUIRY_CREATE",
        http_method="POST",
        path="/colony/activity-diagrams/{pb_id}/{diagram_sb_id}/inquiries",
        handler_name="create_colony_activity_diagram_inquiry",
        description="Create or reuse a Table 1 Actor or Class Product Backlog inquiry from the Activity Designer.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_CONDITION_TABLE_OPTIONS",
        http_method="GET",
        path="/colony/use-cases/{pb_id}/condition-table/options",
        handler_name="get_colony_condition_table_options",
        description="Return Activity-Diagram-connected Classes and project State Dictionary values for a Use Case.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_CONDITION_TABLE_READ",
        http_method="GET",
        path="/colony/use-cases/{pb_id}/condition-table",
        handler_name="get_colony_condition_table",
        description="Read Condition Table rules for one Use Case, optionally filtered by an eligible Class.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_CONDITION_TABLE_CREATE",
        http_method="POST",
        path="/colony/use-cases/{pb_id}/condition-table",
        handler_name="create_colony_condition_table_rule",
        description="Create a state transition rule after server-side Activity Diagram Class eligibility validation.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_CONDITION_TABLE_UPDATE",
        http_method="PUT",
        path="/colony/use-cases/{pb_id}/condition-table/{condition_id}",
        handler_name="update_colony_condition_table_rule",
        description="Update a state transition rule after server-side Activity Diagram Class eligibility validation.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_CONDITION_TABLE_DELETE",
        http_method="DELETE",
        path="/colony/use-cases/{pb_id}/condition-table/{condition_id}",
        handler_name="delete_colony_condition_table_rule",
        description="Delete a Condition Table rule within its owning Use Case.",
    ),
    APIEndpointDefinition(
        api_code="COLONY_ACTIVITY_DIAGRAM_SAVE",
        http_method="PUT",
        path="/colony/activity-diagrams/{pb_id}/{diagram_sb_id}",
        handler_name="save_colony_activity_diagram",
        description="Atomically save Activity Diagram elements as Sprint Backlog records.",
    ),
)


def _build_registry(
    endpoints: tuple[APIEndpointDefinition, ...],
) -> Mapping[str, APIEndpointDefinition]:
    registry: dict[str, APIEndpointDefinition] = {}
    route_keys: set[tuple[str, str]] = set()

    for endpoint in endpoints:
        api_code = endpoint.api_code.strip()
        method = endpoint.http_method.strip().upper()
        path = endpoint.path.strip()
        handler_name = endpoint.handler_name.strip()

        if not api_code or api_code in registry:
            raise ValueError(f"Invalid or duplicate Colony API code: {api_code}")
        if not method or not path.startswith("/") or not handler_name:
            raise ValueError(f"Invalid Colony API definition: {api_code}")
        if not endpoint.description.strip():
            raise ValueError(f"Colony API description is required: {api_code}")

        route_key = (method, path)
        if route_key in route_keys:
            raise ValueError(f"Duplicate Colony API route: {method} {path}")

        route_keys.add(route_key)
        registry[api_code] = APIEndpointDefinition(
            api_code=api_code,
            http_method=method,
            path=path,
            handler_name=handler_name,
            description=endpoint.description.strip(),
        )

    return MappingProxyType(registry)


API_REGISTRY = _build_registry(_ENDPOINTS)


def validate_api_registry(router: APIRouter) -> None:
    actual_routes: dict[tuple[str, str], list[APIRoute]] = {}

    for route in router.routes:
        if not isinstance(route, APIRoute):
            continue
        for method in route.methods or set():
            actual_routes.setdefault((method.upper(), route.path), []).append(route)

    expected_routes = {
        (definition.http_method, definition.path): definition
        for definition in API_REGISTRY.values()
    }

    for route_key, definition in expected_routes.items():
        matches = actual_routes.get(route_key, [])
        if len(matches) != 1:
            raise RuntimeError(
                f"Colony API registry mismatch for {definition.api_code}: "
                f"expected one route, found {len(matches)}."
            )
        if matches[0].endpoint.__name__ != definition.handler_name:
            raise RuntimeError(
                f"Colony API handler mismatch for {definition.api_code}."
            )

    for route_key, routes in actual_routes.items():
        if route_key not in expected_routes:
            names = ", ".join(route.endpoint.__name__ for route in routes)
            raise RuntimeError(
                f"Unregistered Colony API route {route_key[0]} {route_key[1]}: {names}."
            )
