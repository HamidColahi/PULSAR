# ===============================================
# File: backend/renderer/routes.py
# Description: Authorized Grid and Report Generator exports
# Modified: 2026-12-05 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from __future__ import annotations

from decimal import Decimal, InvalidOperation
from typing import Any
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.responses import Response
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession
from starlette.concurrency import run_in_threadpool

from core.audit_context import get_audited_session
from core.component_data import (
    _apply_grid_search_filters,
    _build_model,
    _convert_value_for_column,
    _load_base,
    _parse_grid_search_filters,
    _is_binary_column,
    apply_scope_query,
)
from core.component_where import resolve_where_request_scope
from general.auth.dependencies import get_current_user
from general.user.schemas.user import UserProfileResponse
from general.permissions.service import require_page_view_access, require_permission
from reporting.routes import (
    ReportColumnInput,
    ReportFilterNode,
    _collect_existing_filter_nodes,
    _filter_permissions,
    _load_field_metadata,
    _validate_columns,
    _validate_filters,
)
from reporting.service import (
    execute_report,
    load_report,
    load_report_definition,
    require_report_view_access,
    validate_report_page,
)
from renderer.service import (
    MAX_EXPORT_ROWS,
    MAX_EXPORT_CELLS,
    append_total_row,
    render_export,
    resolve_handler,
    safe_filename,
)

router = APIRouter(prefix="/renderer", tags=["Renderer"])


class GridExportInput(BaseModel):
    model_config = ConfigDict(extra="forbid")
    page_key: str = Field(min_length=1, max_length=255)
    component_name: str = Field(min_length=1, max_length=255)
    renderer_type: str = Field(min_length=1, max_length=80)
    where_filters: dict[str, Any] = Field(default_factory=dict)
    grid_search: dict[str, Any] = Field(default_factory=dict)
    field_order: list[str] = Field(default_factory=list, max_length=200)
    field_labels: dict[str, str] = Field(default_factory=dict, max_length=200)
    title: str | None = Field(default=None, max_length=255)
    rtl: bool = False


class ReportExportInput(BaseModel):
    model_config = ConfigDict(extra="forbid")
    page_key: str = Field(min_length=1, max_length=255)
    source_component_name: str = Field(min_length=1, max_length=255)
    renderer_type: str = Field(min_length=1, max_length=80)
    report_id: UUID | None = None
    columns: list[ReportColumnInput] = Field(default_factory=list, max_length=200)
    filters: list[ReportFilterNode] = Field(default_factory=list, max_length=200)
    selected_record: dict[str, Any] = Field(default_factory=dict)
    runtime_context: dict[str, Any] = Field(default_factory=dict)
    field_labels: dict[str, str] = Field(default_factory=dict)
    title: str | None = Field(default=None, max_length=255)
    rtl: bool = False


class RendererAccessUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")
    c_user_id: UUID
    page_key: str = Field(min_length=1, max_length=255)
    c_renderer_type: str = Field(min_length=1, max_length=80)
    enabled: bool


class RendererStateUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")
    c_state: str = Field(pattern="^(active|inactive)$")


async def _load_authorized_renderer(
    session: AsyncSession,
    user_id: str,
    page_key: str,
    renderer_type: str,
) -> dict[str, Any]:
    """Require active page access, page Renderer capability, and an exact user grant."""
    result = await session.execute(
        text(
            """
            SELECT
                rt.c_renderer_type,
                rt.c_title,
                rt.c_handler_name,
                rt.c_description
            FROM pulsar.t_page_usracc AS ua
            INNER JOIN pulsar.t_renderer_usracc AS ra
                ON ra.c_user_id = ua.c_user_id
               AND ra.page_key = ua.page_key
            INNER JOIN pulsar.t_renderer_type AS rt
                ON rt.c_renderer_type = ra.c_renderer_type
            WHERE ua.c_user_id = :user_id
              AND ua.page_key = :page_key
              AND ra.c_renderer_type = :renderer_type
              AND ua.c_page_state = 'active'
              AND ua.c_page_view IS TRUE
              AND ua.c_page_renderer IS TRUE
              AND CURRENT_TIMESTAMP >= COALESCE(
                    ua.c_page_acc_start,
                    '-infinity'::timestamptz
                  )
              AND CURRENT_TIMESTAMP <= COALESCE(
                    ua.c_page_acc_end,
                    'infinity'::timestamptz
                  )
              AND rt.c_state = 'active'
            LIMIT 1
            """
        ),
        {
            "user_id": str(user_id),
            "page_key": page_key,
            "renderer_type": renderer_type,
        },
    )
    renderer = result.mappings().first()
    if renderer is None:
        raise HTTPException(
            status_code=403,
            detail="The selected Renderer is not available to this user on this page.",
        )
    renderer = dict(renderer)
    resolve_handler(renderer["c_handler_name"])
    return renderer


async def _validate_page_component(
    session: AsyncSession,
    page_key: str,
    component_name: str,
) -> None:
    result = await session.execute(
        text(
            """
            SELECT 1
            FROM pulsar.dynamic_components
            WHERE page_key = :page_key
              AND component_name = :component_name
              AND field_mode = 'list'
            LIMIT 1
            """
        ),
        {"page_key": page_key, "component_name": component_name},
    )
    if result.scalar_one_or_none() is None:
        raise HTTPException(
            status_code=403,
            detail="The source component does not belong to the requested page.",
        )


def _response(
    content: bytes,
    extension: str,
    content_type: str,
    title: str,
) -> Response:
    filename = safe_filename(title, extension)
    ascii_filename = filename.encode("ascii", "ignore").decode("ascii") or f"PULSAR.{extension}"
    from urllib.parse import quote
    return Response(
        content=content,
        media_type=content_type,
        headers={
            "Content-Disposition": (
                f"attachment; filename=\"{ascii_filename}\"; "
                f"filename*=UTF-8''{quote(filename)}"
            ),
            "Content-Length": str(len(content)),
            "Cache-Control": "no-store",
            "X-Content-Type-Options": "nosniff",
        },
    )


async def _render_or_report_error(
    handler_name: str,
    columns: list[dict],
    rows: list[dict],
    title: str,
    rtl: bool = False,
) -> Response:
    try:
        content, extension, content_type = await run_in_threadpool(
            render_export,
            handler_name,
            columns,
            rows,
            title,
            rtl,
        )
    except ImportError as exc:
        raise HTTPException(
            status_code=503,
            detail=f"Renderer dependency is not installed: {exc.name}",
        ) from exc
    except HTTPException:
        raise
    except Exception as exc:
        raise HTTPException(
            status_code=500,
            detail="The selected Renderer could not create the requested file.",
        ) from exc
    return _response(content, extension, content_type, title)


@router.get("/admin/pages")
async def list_renderer_admin_pages(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List dynamic pages covered by the caller's effective permission-grant authority."""
    result = await session.execute(
        text(
            """
            SELECT DISTINCT
                dp.page_key,
                COALESCE(NULLIF(BTRIM(dp."Page_desc"::text), ''), dp.page_key) AS page_title
            FROM pulsar.dynamic_page AS dp
            WHERE pulsar.get_page_type(dp.page_key) IN ('O', 'RG')
              AND EXISTS (
                    SELECT 1
                    FROM pulsar.t_permit_usracc AS grant_row
                    INNER JOIN pulsar.t_permission AS permission_row
                        ON permission_row.permission_id = grant_row.permission_id
                    WHERE grant_row.c_user_id = :user_id
                      AND permission_row.permission_code = 'SECURITY.PERMISSION.GRANT'
                      AND permission_row.is_active IS TRUE
                      AND grant_row.is_active IS TRUE
                      AND grant_row.valid_from <= CURRENT_TIMESTAMP
                      AND (
                            grant_row.valid_until IS NULL
                            OR CURRENT_TIMESTAMP < grant_row.valid_until
                      )
                      AND (
                            (
                                grant_row.page_key IS NULL
                                AND grant_row.global_confirmed IS TRUE
                            )
                            OR grant_row.page_key = dp.page_key
                      )
              )
              AND EXISTS (
                    SELECT 1
                    FROM pulsar.t_permit_usracc capability_grant
                    INNER JOIN pulsar.t_permission capability_permission
                        ON capability_permission.permission_id = capability_grant.permission_id
                    WHERE capability_grant.c_user_id = :user_id
                      AND capability_permission.permission_code = 'RENDERER.ACCESS.MANAGE'
                      AND capability_permission.is_active IS TRUE
                      AND capability_grant.is_active IS TRUE
                      AND capability_grant.valid_from <= CURRENT_TIMESTAMP
                      AND (capability_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < capability_grant.valid_until)
                      AND (
                            (capability_grant.page_key IS NULL AND capability_grant.global_confirmed IS TRUE)
                            OR capability_grant.page_key = dp.page_key
                      )
              )
            ORDER BY page_title, dp.page_key
            """
        ),
        {"user_id": str(current_user.id)},
    )
    return [dict(row) for row in result.mappings().all()]


@router.get("/admin/access")
async def list_renderer_access(
    page_key: str,
    search: str = "",
    limit: int = 50,
    offset: int = 0,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return a searchable, paginated Renderer grant list for one authorized page."""
    await require_permission(
        session, str(current_user.id), "RENDERER.ACCESS.MANAGE", page_key
    )
    await require_permission(
        session, str(current_user.id), "SECURITY.PERMISSION.GRANT", page_key
    )
    safe_limit = min(max(limit, 1), 100)
    safe_offset = max(offset, 0)
    search_term = search.strip()

    count_result = await session.execute(
        text(
            """
            SELECT COUNT(DISTINCT ua.c_user_id)
            FROM pulsar.t_page_usracc AS ua
            INNER JOIN pulsar.t_user AS u
                ON u.c_user_id = ua.c_user_id
               AND u.c_user_active IS TRUE
            WHERE ua.page_key = :page_key
              AND ua.c_page_state = 'active'
              AND ua.c_page_view IS TRUE
              AND CURRENT_TIMESTAMP >= COALESCE(ua.c_page_acc_start, '-infinity'::timestamptz)
              AND CURRENT_TIMESTAMP <= COALESCE(ua.c_page_acc_end, 'infinity'::timestamptz)
              AND (
                    :search_term = ''
                    OR u.c_user_full_name ILIKE '%' || :search_term || '%'
                    OR u.c_user_email ILIKE '%' || :search_term || '%'
                    OR CAST(ua.c_user_id AS text) ILIKE '%' || :search_term || '%'
              )
            """
        ),
        {"page_key": page_key, "search_term": search_term},
    )
    total = int(count_result.scalar() or 0)

    result = await session.execute(
        text(
            """
            WITH target_users AS (
                SELECT
                    ua.c_user_id,
                    ua.page_key,
                    ua.c_page_renderer,
                    u.c_user_full_name,
                    u.c_user_email
                FROM pulsar.t_page_usracc AS ua
                INNER JOIN pulsar.t_user AS u
                    ON u.c_user_id = ua.c_user_id
                   AND u.c_user_active IS TRUE
                WHERE ua.page_key = :page_key
                  AND ua.c_page_state = 'active'
                  AND ua.c_page_view IS TRUE
                  AND CURRENT_TIMESTAMP >= COALESCE(ua.c_page_acc_start, '-infinity'::timestamptz)
                  AND CURRENT_TIMESTAMP <= COALESCE(ua.c_page_acc_end, 'infinity'::timestamptz)
                  AND (
                        :search_term = ''
                        OR u.c_user_full_name ILIKE '%' || :search_term || '%'
                        OR u.c_user_email ILIKE '%' || :search_term || '%'
                        OR CAST(ua.c_user_id AS text) ILIKE '%' || :search_term || '%'
                  )
                ORDER BY u.c_user_full_name, u.c_user_email, ua.c_user_id
                LIMIT :limit OFFSET :offset
            )
            SELECT
                target.c_user_id,
                target.c_user_full_name,
                target.c_user_email,
                target.page_key,
                rt.c_renderer_type,
                rt.c_title,
                rt.c_state,
                target.c_page_renderer AS page_renderer_enabled,
                (ra.c_user_id IS NOT NULL) AS is_granted
            FROM target_users AS target
            CROSS JOIN pulsar.t_renderer_type AS rt
            LEFT JOIN pulsar.t_renderer_usracc AS ra
                ON ra.c_user_id = target.c_user_id
               AND ra.page_key = target.page_key
               AND ra.c_renderer_type = rt.c_renderer_type
            ORDER BY target.c_user_full_name, target.c_user_email, rt.c_title, rt.c_renderer_type
            """
        ),
        {
            "page_key": page_key,
            "search_term": search_term,
            "limit": safe_limit,
            "offset": safe_offset * safe_limit,
        },
    )
    items = [
        {**dict(row), "c_user_id": str(row["c_user_id"])}
        for row in result.mappings().all()
    ]
    return {
        "items": items,
        "total": total,
        "limit": safe_limit,
        "offset": safe_offset,
    }


@router.put("/admin/access")
async def update_renderer_access(
    payload: RendererAccessUpdate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Grant or revoke one Renderer format for a user/page pair."""
    user_id = str(current_user.id)
    await require_permission(
        session, user_id, "RENDERER.ACCESS.MANAGE", payload.page_key
    )
    await require_permission(
        session, user_id, "SECURITY.PERMISSION.GRANT", payload.page_key
    )
    page_result = await session.execute(
        text(
            """
            SELECT 1
            FROM pulsar.t_page_usracc AS ua
            INNER JOIN pulsar.t_user AS u
                ON u.c_user_id = ua.c_user_id
               AND u.c_user_active IS TRUE
            WHERE ua.c_user_id = :target_user_id
              AND ua.page_key = :page_key
              AND ua.c_page_state = 'active'
              AND ua.c_page_view IS TRUE
              AND CURRENT_TIMESTAMP >= COALESCE(
                    ua.c_page_acc_start,
                    '-infinity'::timestamptz
                  )
              AND CURRENT_TIMESTAMP <= COALESCE(
                    ua.c_page_acc_end,
                    'infinity'::timestamptz
                  )
            LIMIT 1
            """
        ),
        {"target_user_id": str(payload.c_user_id), "page_key": payload.page_key},
    )
    if page_result.scalar_one_or_none() is None:
        raise HTTPException(
            status_code=404,
            detail="The target user does not have an active grant for this page.",
        )
    type_result = await session.execute(
        text("SELECT 1 FROM pulsar.t_renderer_type WHERE c_renderer_type = :renderer_type"),
        {"renderer_type": payload.c_renderer_type},
    )
    if type_result.scalar_one_or_none() is None:
        raise HTTPException(status_code=404, detail="Renderer type was not found.")

    await session.execute(
        text("SELECT set_config('pulsar.log_user', :user_id, true)"),
        {"user_id": user_id},
    )
    if payload.enabled:
        await session.execute(
            text(
                """
                INSERT INTO pulsar.t_renderer_usracc
                    (c_user_id, page_key, c_renderer_type)
                VALUES
                    (:target_user_id, :page_key, :renderer_type)
                ON CONFLICT (c_user_id, page_key, c_renderer_type) DO NOTHING
                """
            ),
            {
                "target_user_id": str(payload.c_user_id),
                "page_key": payload.page_key,
                "renderer_type": payload.c_renderer_type,
            },
        )
    else:
        await session.execute(
            text(
                """
                DELETE FROM pulsar.t_renderer_usracc
                WHERE c_user_id = :target_user_id
                  AND page_key = :page_key
                  AND c_renderer_type = :renderer_type
                """
            ),
            {
                "target_user_id": str(payload.c_user_id),
                "page_key": payload.page_key,
                "renderer_type": payload.c_renderer_type,
            },
        )
    await session.commit()
    return {
        "c_user_id": str(payload.c_user_id),
        "page_key": payload.page_key,
        "c_renderer_type": payload.c_renderer_type,
        "is_granted": payload.enabled,
    }


@router.patch("/admin/types/{renderer_type}/state")
async def update_renderer_type_state(
    renderer_type: str,
    payload: RendererStateUpdate,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Enable or disable a registered Renderer handler."""
    user_id = str(current_user.id)
    await require_permission(
        session, user_id, "RENDERER.ACCESS.MANAGE", None
    )
    await require_permission(
        session, user_id, "SECURITY.PERMISSION.GRANT", None
    )
    if payload.c_state == "active":
        result = await session.execute(
            text("SELECT c_handler_name FROM pulsar.t_renderer_type WHERE c_renderer_type = :renderer_type"),
            {"renderer_type": renderer_type},
        )
        row = result.mappings().first()
        if row is None:
            raise HTTPException(status_code=404, detail="Renderer type was not found.")
        resolve_handler(row["c_handler_name"])
    await session.execute(
        text("SELECT set_config('pulsar.log_user', :user_id, true)"),
        {"user_id": user_id},
    )
    result = await session.execute(
        text(
            """
            UPDATE pulsar.t_renderer_type
            SET c_state = :state
            WHERE c_renderer_type = :renderer_type
            RETURNING c_renderer_type, c_state
            """
        ),
        {"state": payload.c_state, "renderer_type": renderer_type},
    )
    row = result.mappings().first()
    if row is None:
        raise HTTPException(status_code=404, detail="Renderer type was not found.")
    await session.commit()
    return dict(row)


@router.get("/types")
async def list_available_renderers(
    page_key: str,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """List only active Renderer types explicitly granted to this user and page."""
    await require_page_view_access(session, str(current_user.id), page_key)
    result = await session.execute(
        text(
            """
            SELECT
                rt.c_renderer_type,
                rt.c_title,
                rt.c_handler_name,
                rt.c_description
            FROM pulsar.t_renderer_usracc AS ra
            INNER JOIN pulsar.t_page_usracc AS ua
                ON ua.c_user_id = ra.c_user_id
               AND ua.page_key = ra.page_key
            INNER JOIN pulsar.t_renderer_type AS rt
                ON rt.c_renderer_type = ra.c_renderer_type
            WHERE ra.c_user_id = :user_id
              AND ra.page_key = :page_key
              AND ua.c_page_state = 'active'
              AND ua.c_page_renderer IS TRUE
              AND rt.c_state = 'active'
              AND CURRENT_TIMESTAMP >= COALESCE(
                    ua.c_page_acc_start,
                    '-infinity'::timestamptz
                  )
              AND CURRENT_TIMESTAMP <= COALESCE(
                    ua.c_page_acc_end,
                    'infinity'::timestamptz
                  )
            ORDER BY rt.c_title, rt.c_renderer_type
            """
        ),
        {"user_id": str(current_user.id), "page_key": page_key},
    )
    available = []
    for row in result.mappings().all():
        item = dict(row)
        try:
            resolve_handler(item["c_handler_name"])
        except HTTPException:
            continue
        available.append(item)
    return available


@router.post("/export/grid")
async def export_grid(
    payload: GridExportInput,
    request: Request,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Export all filtered Grid rows, applying the user's current persisted sort."""
    await require_page_view_access(session, str(current_user.id), payload.page_key)
    renderer = await _load_authorized_renderer(
        session, str(current_user.id), payload.page_key, payload.renderer_type
    )
    await _validate_page_component(session, payload.page_key, payload.component_name)

    base = await _load_base(session, payload.component_name, "list")
    Model = await _build_model(
        session, base, payload.component_name, request, "RENDERER_GRID"
    )

    config_result = await session.execute(
        text(
            """
            SELECT field_name, field_sort, field_sort_order, visible_in_grid, aggregate_enabled
            FROM pulsar.components_config
            WHERE component_name = :component_name
              AND field_mode = 'list'
            ORDER BY field_name
            """
        ),
        {"component_name": payload.component_name},
    )
    all_field_configs = {
        row["field_name"]: dict(row)
        for row in config_result.mappings().all()
        if row["field_name"] in Model.__table__.columns
    }
    field_configs = {
        field_name: metadata
        for field_name, metadata in all_field_configs.items()
        if metadata.get("visible_in_grid") is not False
        and not _is_binary_column(Model.__table__.columns[field_name])
    }
    if not field_configs:
        raise HTTPException(status_code=422, detail="The Grid has no exportable fields.")

    requested_order = payload.field_order or list(field_configs)
    if (
        len(requested_order) > 200
        or len(set(requested_order)) != len(requested_order)
        or set(requested_order) - set(all_field_configs)
        or any(
            all_field_configs[field_name].get("visible_in_grid") is False
            for field_name in requested_order
        )
    ):
        raise HTTPException(status_code=422, detail="Renderer columns contain fields that are not visible in the Grid.")
    requested_order = [
        field_name for field_name in requested_order
        if field_name in field_configs
    ]
    if not requested_order:
        raise HTTPException(status_code=422, detail="The Grid has no visible, exportable columns.")

    scope_filters, raw_sql = await resolve_where_request_scope(
        where_clause=(base.get("where_clause") or "").strip(),
        component_name=payload.component_name,
        resolver=payload.where_filters,
        model=Model,
        converter=_convert_value_for_column,
    )
    grid_search_filters = _parse_grid_search_filters(
        __import__("json").dumps(payload.grid_search)
    )
    query = select(*[
        getattr(Model, field_name)
        for field_name in requested_order
    ])
    if scope_filters:
        query = apply_scope_query(query, Model, scope_filters)
    elif raw_sql:
        query = query.where(text(raw_sql))
    query = await _apply_grid_search_filters(
        query,
        Model,
        session,
        payload.component_name,
        base,
        grid_search_filters,
    )

    forced_sort = []
    user_sortable_fields = set()
    for field_name, metadata in all_field_configs.items():
        if _is_binary_column(Model.__table__.columns[field_name]):
            continue
        sort_mode = int(metadata.get("field_sort") or 0)
        if sort_mode == 1:
            user_sortable_fields.add(field_name)
        elif sort_mode in (2, 3):
            sort_order = metadata.get("field_sort_order")
            if sort_order is None or int(sort_order) < 1:
                raise HTTPException(
                    status_code=500,
                    detail=f"Invalid forced sort order for field '{field_name}'.",
                )
            forced_sort.append((
                int(sort_order),
                field_name,
                "desc" if sort_mode == 2 else "asc",
            ))
    forced_sort.sort(key=lambda item: item[0])

    user_result = await session.execute(
        text(
            """
            SELECT field_name, direction, field_sort_order
            FROM pulsar.t_user_grid_sort
            WHERE c_user_id = :user_id
              AND component_name = :component_name
              AND field_mode = 'list'
            ORDER BY field_sort_order, field_name
            """
        ),
        {"user_id": str(current_user.id), "component_name": payload.component_name},
    )
    user_sort = [
        (int(row["field_sort_order"]), row["field_name"], row["direction"])
        for row in user_result.mappings().all()
        if row["field_name"] in user_sortable_fields
        and row["direction"] in ("asc", "desc")
    ]
    order_terms = []
    for _, field_name, direction in forced_sort + user_sort:
        if field_name in Model.__table__.columns:
            column = getattr(Model, field_name)
            order_terms.append(column.asc() if direction == "asc" else column.desc())
    primary_key = [
        name.strip()
        for name in str(base.get("primary_key") or "").split(",")
        if name.strip() in Model.__table__.columns
    ]
    if primary_key:
        order_terms.extend(getattr(Model, name).asc() for name in primary_key)
    if order_terms:
        query = query.order_by(*order_terms)

    row_limit = min(
        MAX_EXPORT_ROWS,
        max(1, (MAX_EXPORT_CELLS // (len(requested_order) + 1)) - 1),
    )
    result = await session.execute(query.limit(row_limit + 1))
    rows = [dict(row) for row in result.mappings().all()]
    if len(rows) > row_limit:
        raise HTTPException(
            status_code=413,
            detail=(
                f"Export exceeds its current limit of {row_limit:,} rows "
                f"for {len(requested_order):,} columns. Narrow the Grid filters or reduce visible columns."
            ),
        )

    columns = [
        {"field": field_name, "label": payload.field_labels.get(field_name) or field_name}
        for field_name in requested_order
    ]
    aggregate_values = {}
    for field_name in requested_order:
        if field_configs[field_name].get("aggregate_enabled") is not True:
            continue
        total = Decimal(0)
        for row in rows:
            value = row.get(field_name)
            if value is None or isinstance(value, bool):
                continue
            try:
                number = Decimal(str(value))
                if number.is_finite():
                    total += number
            except (InvalidOperation, TypeError, ValueError):
                continue
        aggregate_values[field_name] = total
    columns, rows = append_total_row(
        columns,
        rows,
        aggregate_values,
        payload.rtl,
    )
    title = payload.title or payload.page_key
    return await _render_or_report_error(
        renderer["c_handler_name"], columns, rows, title, payload.rtl
    )


@router.post("/export/report")
async def export_report(
    payload: ReportExportInput,
    request: Request,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Export the complete filtered Report Generator result, not only its visible page."""
    user_id = str(current_user.id)
    await require_page_view_access(session, user_id, payload.page_key)
    renderer = await _load_authorized_renderer(
        session, user_id, payload.page_key, payload.renderer_type
    )

    existing_nodes_by_signature = {}
    report_definition = {
        "report_id": UUID(int=0),
        "page_key": payload.page_key,
        "source_component_name": payload.source_component_name,
    }
    if payload.report_id is not None:
        saved_report = await load_report(session, payload.report_id)
        if (
            saved_report["page_key"] != payload.page_key
            or saved_report["source_component_name"] != payload.source_component_name
        ):
            raise HTTPException(status_code=422, detail="Report source does not match the saved definition.")
        await require_report_view_access(session, saved_report, user_id)
        await validate_report_page(
            session, user_id, saved_report["page_key"], saved_report["source_component_name"]
        )
        current_definition = await load_report_definition(session, payload.report_id)
        existing_nodes_by_signature = _collect_existing_filter_nodes(current_definition["filters"])
        report_definition = saved_report
    else:
        await validate_report_page(
            session, user_id, payload.page_key, payload.source_component_name
        )

    field_metadata = await _load_field_metadata(session, payload.source_component_name)
    columns = _validate_columns(payload.columns, field_metadata)
    visible_column_count = sum(
        1 for column in columns if column.get("is_visible") is True
    )
    if visible_column_count < 1:
        raise HTTPException(status_code=422, detail="At least one Report Generator column must be visible.")
    row_limit = min(
        MAX_EXPORT_ROWS,
        max(1, (MAX_EXPORT_CELLS // (visible_column_count + 1)) - 1),
    )
    allow_advanced, allow_sql = await _filter_permissions(
        session, user_id, payload.page_key
    )
    filters = _validate_filters(
        payload.filters,
        field_metadata,
        allow_advanced=allow_advanced,
        allow_sql=allow_sql,
        existing_nodes_by_signature=existing_nodes_by_signature,
    )

    result = await execute_report(
        session,
        request,
        report_definition,
        {"columns": columns, "filters": filters},
        user_id=user_id,
        profile_id=str(current_user.profile_id),
        selected_record=payload.selected_record,
        runtime_context=payload.runtime_context,
        limit=row_limit + 1,
        offset=0,
    )
    if result["total"] > row_limit or len(result["rows"]) > row_limit:
        raise HTTPException(
            status_code=413,
            detail=(
                f"Export exceeds its current limit of {row_limit:,} rows "
                f"for {visible_column_count:,} columns. Narrow the report filters or reduce visible columns."
            ),
        )

    report_columns = [
        {
            "field": item["field_name"],
            "label": (
                item.get("custom_label")
                if item.get("label_mode") == "CUSTOM" and item.get("custom_label")
                else payload.field_labels.get(item["field_name"])
                or item["field_name"]
            ),
        }
        for item in result["columns"]
    ]
    aggregate_config_result = await session.execute(
        text(
            """
            SELECT field_name, aggregate_enabled
            FROM pulsar.components_config
            WHERE component_name = :component_name
              AND field_mode = 'list'
            """
        ),
        {"component_name": payload.source_component_name},
    )
    aggregate_enabled_fields = {
        row["field_name"]
        for row in aggregate_config_result.mappings().all()
        if row["aggregate_enabled"] is True
    }
    aggregate_values = {
        field_name: value
        for field_name, value in result["aggregates"].items()
        if field_name in aggregate_enabled_fields
    }
    report_columns, report_rows = append_total_row(
        report_columns,
        result["rows"],
        aggregate_values,
        payload.rtl,
    )
    title = payload.title or "PULSAR_Report"
    return await _render_or_report_error(
        renderer["c_handler_name"], report_columns, report_rows, title, payload.rtl
    )
