# ===============================================
# File: backend/general/user/routes/profile_identity.py
# Description: Profile identity search, reporting, and identity data access.
# Modified: 2026-12-12 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import csv
import io
from typing import Any, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import Response
from pydantic import BaseModel, Field
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from core.audit_context import get_audited_session
from general.auth.dependencies import get_current_user
from general.permissions.service import has_permission
from general.user.schemas.user import UserProfileResponse


router = APIRouter(tags=["Profile Identity"])
IDENTITY_ADMIN_PERMISSION = "SECURITY.PERMISSION.GRANT"
MAX_REPORT_ROWS = 5000

FIELD_SQL = {
    "profile_id": "p.profile_id::text",
    "profile_type": "p.c_profile_type::text",
    "profile_title": "p.c_profile_title",
    "profile_sector": "p.c_profile_sector::text",
    "user_id": "u.c_user_id::text",
    "user_email": "u.c_user_email",
    "user_full_name": "u.c_user_full_name",
    "user_active": "u.c_user_active",
    "national_id": "COALESCE(ui.c_national_id, pi.c_national_id)",
    "legal_national_id": "COALESCE(pi.c_legal_national_id, ui.c_legal_national_id)",
    "economic_code": "COALESCE(pi.c_economic_code, ui.c_economic_code)",
    "registration_number": "COALESCE(pi.c_registration_number, ui.c_registration_number)",
    "document_status": "EXISTS (SELECT 1 FROM pulsar.t_profile_document fd WHERE fd.profile_id = p.profile_id AND fd.c_status ILIKE :filter_value AND fd.c_deleted_at IS NULL)",
    "document_type_code": "EXISTS (SELECT 1 FROM pulsar.t_profile_document fd JOIN pulsar.t_document_type ft ON ft.c_document_type_id = fd.c_document_type_id WHERE fd.profile_id = p.profile_id AND ft.c_document_code ILIKE :filter_value AND fd.c_deleted_at IS NULL)",
    "contact": "COALESCE(uci.c_contact_data, ci.c_contact_data, '{}'::jsonb)::text",
    "description": "COALESCE(ui.c_description, pi.c_description, '')",
}

SEARCH_FIELDS = [
    {"key": "profile_id", "label": "Profile ID", "sensitive": False},
    {"key": "profile_type", "label": "Profile Type", "sensitive": False},
    {"key": "profile_title", "label": "Profile Title", "sensitive": False},
    {"key": "profile_sector", "label": "Profile Sector", "sensitive": False},
    {"key": "user_id", "label": "User ID", "sensitive": False},
    {"key": "user_email", "label": "User Email", "sensitive": True},
    {"key": "user_full_name", "label": "User Full Name", "sensitive": True},
    {"key": "user_active", "label": "User Active", "sensitive": False},
    {"key": "national_id", "label": "National ID", "sensitive": True},
    {"key": "legal_national_id", "label": "Legal National ID", "sensitive": True},
    {"key": "economic_code", "label": "Economic Code", "sensitive": True},
    {"key": "registration_number", "label": "Registration Number", "sensitive": True},
    {"key": "document_status", "label": "Document Status", "sensitive": False},
    {"key": "document_type_code", "label": "Document Type", "sensitive": False},
    {"key": "contact", "label": "Addresses and Contacts", "sensitive": True},
    {"key": "description", "label": "Description", "sensitive": False},
]

SORT_SQL = {
    "profile_title": "p.c_profile_title",
    "profile_type": "p.c_profile_type",
    "user_email": "u.c_user_email",
    "user_full_name": "u.c_user_full_name",
    "created_at": "u.c_user_created_at",
}


class SearchFilter(BaseModel):
    field: str
    operator: Literal["eq", "contains", "gte", "lte", "is_true", "is_false"]
    value: Any = None


class ProfileSearchRequest(BaseModel):
    search_text: str | None = Field(default=None, max_length=300)
    filters: list[SearchFilter] = Field(default_factory=list, max_length=20)
    page: int = Field(default=1, ge=1, le=100000)
    page_size: int = Field(default=25, ge=1, le=200)
    sort_by: str = "profile_title"
    sort_direction: Literal["asc", "desc"] = "asc"


class ProfileReportRequest(ProfileSearchRequest):
    columns: list[str] = Field(
        default_factory=lambda: ["profile_title", "profile_type", "user_email", "user_full_name"],
        min_length=1,
        max_length=20,
    )


async def _require_identity_admin(
    session: AsyncSession,
    user: UserProfileResponse,
) -> None:
    allowed = await has_permission(
        session=session,
        user_id=str(user.id),
        permission_code=IDENTITY_ADMIN_PERMISSION,
    )
    if not allowed:
        raise HTTPException(
            status_code=403,
            detail="Commercial-system identity search permission is required.",
        )


def _build_where(
    payload: ProfileSearchRequest,
) -> tuple[list[str], dict[str, Any]]:
    clauses = ["u.c_user_active IS NOT NULL"]
    params: dict[str, Any] = {}

    if payload.search_text and payload.search_text.strip():
        clauses.append(
            """
            (
                concat_ws(' ', p.c_profile_title, p.c_profile_type,
                    p.c_profile_sector, u.c_user_email, u.c_user_full_name,
                    ui.c_first_name, ui.c_last_name, pi.c_organization_name,
                    ui.c_national_id, pi.c_national_id, pi.c_legal_national_id,
                    pi.c_economic_code, pi.c_registration_number,
                    ui.c_description, pi.c_description
                ) ILIKE :search_text
                OR COALESCE(uci.c_contact_data, ci.c_contact_data, '{}'::jsonb)::text ILIKE :search_text
                OR EXISTS (
                    SELECT 1
                    FROM pulsar.t_profile_document sd
                    JOIN pulsar.t_document_type st
                      ON st.c_document_type_id = sd.c_document_type_id
                    WHERE sd.profile_id = p.profile_id
                      AND sd.c_deleted_at IS NULL
                      AND concat_ws(' ', sd.c_title, sd.c_document_number,
                          sd.c_description, st.c_document_name,
                          st.c_document_code) ILIKE :search_text
                )
            )
            """
        )
        params["search_text"] = f"%{payload.search_text.strip()}%"

    if len(payload.filters) > 20:
        raise HTTPException(status_code=422, detail="A maximum of 20 search filters is allowed.")

    for index, item in enumerate(payload.filters):
        if item.field not in FIELD_SQL:
            raise HTTPException(status_code=422, detail=f"Unsupported search field: {item.field}")
        expression = FIELD_SQL[item.field].replace(":filter_value", f":{bind_name}")
        bind_name = f"filter_{index}"

        if item.operator in {"is_true", "is_false"}:
            if item.field != "user_active":
                raise HTTPException(status_code=422, detail="Boolean operators are supported only for user_active.")
            clauses.append(f"{expression} IS {'TRUE' if item.operator == 'is_true' else 'FALSE'}")
            continue

        if item.value is None:
            raise HTTPException(status_code=422, detail="A filter value is required.")

        if item.operator == "contains":
            if item.field in {"document_status", "document_type_code"}:
                clauses.append(expression)
                params[bind_name] = f"%{str(item.value).strip()}%"
            elif item.field == "contact":
                clauses.append(f"{expression} ILIKE :{bind_name}")
                params[bind_name] = f"%{str(item.value).strip()}%"
            else:
                clauses.append(f"CAST({expression} AS text) ILIKE :{bind_name}")
                params[bind_name] = f"%{str(item.value).strip()}%"
        elif item.operator == "eq":
            if item.field == "document_status":
                clauses.append(expression)
                params[bind_name] = str(item.value).upper()
            elif item.field == "document_type_code":
                clauses.append(expression)
                params[bind_name] = str(item.value)
            else:
                clauses.append(f"CAST({expression} AS text) = :{bind_name}")
                params[bind_name] = str(item.value)
        elif item.operator in {"gte", "lte"}:
            if item.field not in {"profile_title", "user_email", "user_full_name"}:
                raise HTTPException(status_code=422, detail="Range operators are not supported for this field.")
            comparator = ">=" if item.operator == "gte" else "<="
            clauses.append(f"{expression} {comparator} :{bind_name}")
            params[bind_name] = str(item.value)
        else:
            raise HTTPException(status_code=422, detail="Unsupported filter operator.")

    return clauses, params


BASE_SELECT = """
    SELECT
        p.profile_id,
        p.c_profile_type AS profile_type,
        p.c_profile_sector AS profile_sector,
        p.c_profile_title AS profile_title,
        u.c_user_id AS user_id,
        u.c_user_email AS user_email,
        u.c_user_full_name AS user_full_name,
        u.c_user_active AS user_active,
        COALESCE(ui.c_first_name, pi.c_first_name) AS first_name,
        COALESCE(ui.c_last_name, pi.c_last_name) AS last_name,
        COALESCE(ui.c_national_id, pi.c_national_id) AS national_id,
        pi.c_legal_national_id AS legal_national_id,
        pi.c_economic_code AS economic_code,
        pi.c_registration_number AS registration_number,
        COALESCE(uci.c_contact_data, ci.c_contact_data, '{}'::jsonb) AS contact_data,
        COALESCE(uci.c_contact_data, ci.c_contact_data, '{}'::jsonb)::text AS contact,
        COALESCE(ui.c_description, pi.c_description, '') AS description,
        (SELECT array_agg(DISTINCT ds.c_status ORDER BY ds.c_status)
         FROM pulsar.t_profile_document ds
         WHERE ds.profile_id = p.profile_id AND ds.c_deleted_at IS NULL) AS document_status,
        (SELECT array_agg(DISTINCT dt.c_document_code ORDER BY dt.c_document_code)
         FROM pulsar.t_profile_document dd
         JOIN pulsar.t_document_type dt ON dt.c_document_type_id = dd.c_document_type_id
         WHERE dd.profile_id = p.profile_id AND dd.c_deleted_at IS NULL) AS document_type_code,
        (SELECT COUNT(*) FROM pulsar.t_profile_document d
         WHERE d.profile_id = p.profile_id AND d.c_deleted_at IS NULL) AS document_count,
        (SELECT COUNT(*) FROM pulsar.t_profile_document d
         WHERE d.profile_id = p.profile_id AND d.c_status = 'VERIFIED'
           AND d.c_deleted_at IS NULL
           AND (d.c_expiry_date IS NULL OR d.c_expiry_date >= CURRENT_DATE)) AS verified_document_count
    FROM pulsar.t_profile p
    JOIN pulsar.t_user u ON u.profile_id = p.profile_id
    LEFT JOIN pulsar.t_profile_identity pi
      ON pi.profile_id = p.profile_id AND pi.c_subject_type = 'PROFILE'
    LEFT JOIN pulsar.t_profile_identity ui
      ON ui.c_user_id = u.c_user_id AND ui.c_subject_type = 'USER'
    LEFT JOIN pulsar.t_profile_contact_info ci
      ON ci.profile_id = p.profile_id AND ci.c_subject_type = 'PROFILE'
    LEFT JOIN pulsar.t_profile_contact_info uci
      ON uci.c_user_id = u.c_user_id AND uci.c_subject_type = 'USER'
"""


@router.get("/system/search/fields")
async def get_profile_search_fields(
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_identity_admin(session, current_user)
    return {"fields": SEARCH_FIELDS, "operators": ["eq", "contains", "gte", "lte", "is_true", "is_false"]}


@router.post("/system/search")
async def search_profiles_and_users(
    payload: ProfileSearchRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_identity_admin(session, current_user)
    if payload.sort_by not in SORT_SQL:
        raise HTTPException(status_code=422, detail="Unsupported sort field.")

    clauses, params = _build_where(payload)
    where_sql = " AND ".join(f"({clause})" for clause in clauses)
    count_result = await session.execute(
        text(
            f"""
            SELECT COUNT(*)
            FROM pulsar.t_profile p
            JOIN pulsar.t_user u ON u.profile_id = p.profile_id
            LEFT JOIN pulsar.t_profile_identity pi
              ON pi.profile_id = p.profile_id AND pi.c_subject_type = 'PROFILE'
            LEFT JOIN pulsar.t_profile_identity ui
              ON ui.c_user_id = u.c_user_id AND ui.c_subject_type = 'USER'
            LEFT JOIN pulsar.t_profile_contact_info ci
              ON ci.profile_id = p.profile_id AND ci.c_subject_type = 'PROFILE'
            LEFT JOIN pulsar.t_profile_contact_info uci
              ON uci.c_user_id = u.c_user_id AND uci.c_subject_type = 'USER'
            WHERE {where_sql}
            """
        ),
        params,
    )
    total = int(count_result.scalar() or 0)
    query_params = dict(params)
    query_params.update({"limit": payload.page_size, "offset": (payload.page - 1) * payload.page_size})
    result = await session.execute(
        text(
            f"""
            {BASE_SELECT}
            WHERE {where_sql}
            ORDER BY {SORT_SQL[payload.sort_by]} {payload.sort_direction.upper()}, u.c_user_id
            LIMIT :limit OFFSET :offset
            """
        ),
        query_params,
    )
    rows = [dict(row) for row in result.mappings().all()]
    return {
        "items": rows,
        "pagination": {
            "page": payload.page,
            "page_size": payload.page_size,
            "total": total,
            "pages": (total + payload.page_size - 1) // payload.page_size,
        },
    }


@router.post("/system/search/report")
async def export_profile_search_report(
    payload: ProfileReportRequest,
    current_user: UserProfileResponse = Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    await _require_identity_admin(session, current_user)
    if payload.sort_by not in SORT_SQL:
        raise HTTPException(status_code=422, detail="Unsupported sort field.")
    if any(column not in FIELD_SQL and column not in {
        "first_name", "last_name", "document_count", "verified_document_count"
    } for column in payload.columns):
        raise HTTPException(status_code=422, detail="The report contains an unsupported column.")

    clauses, params = _build_where(payload)
    where_sql = " AND ".join(f"({clause})" for clause in clauses)
    query = f"""
        {BASE_SELECT}
        WHERE {where_sql}
        ORDER BY {SORT_SQL[payload.sort_by]} {payload.sort_direction.upper()}, u.c_user_id
        LIMIT :limit
    """
    result = await session.execute(text(query), {**params, "limit": MAX_REPORT_ROWS})
    rows = [dict(row) for row in result.mappings().all()]

    output = io.StringIO()
    writer = csv.writer(output)
    writer.writerow(payload.columns)
    for row in rows:
        writer.writerow([row.get(column) for column in payload.columns])

    headers = {
        "Content-Disposition": 'attachment; filename="profile_identity_report.csv"',
        "X-Report-Truncated": "true" if len(rows) == MAX_REPORT_ROWS else "false",
    }
    return Response(
        content="\ufeff" + output.getvalue(),
        media_type="text/csv; charset=utf-8",
        headers=headers,
    )
