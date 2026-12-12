# ===============================================
# File: backend/tests/test_profile_identity_search.py
# Description: Validate safe profile identity search filters and field allow-lists.
# Modified: 2026-12-12 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import pytest
from fastapi import HTTPException

from general.user.routes.profile_identity import (
    FIELD_SQL,
    SORT_SQL,
    ProfileSearchRequest,
    SearchFilter,
    _build_where,
)


def test_search_filter_values_are_parameterized():
    payload = ProfileSearchRequest(
        filters=[
            SearchFilter(field="user_email", operator="contains", value="example.com"),
            SearchFilter(field="document_status", operator="eq", value="VERIFIED"),
        ]
    )

    clauses, params = _build_where(payload)

    assert any("ILIKE :filter_0" in clause for clause in clauses)
    assert any("ILIKE :filter_1" in clause for clause in clauses)
    assert params["filter_0"] == "%example.com%"
    assert params["filter_1"] == "VERIFIED"


def test_search_rejects_unregistered_field_names():
    payload = ProfileSearchRequest(
        filters=[SearchFilter(field="user_email; DROP TABLE pulsar.t_user", operator="eq", value="x")]
    )

    with pytest.raises(HTTPException) as exc:
        _build_where(payload)

    assert exc.value.status_code == 422


def test_search_sort_fields_are_allow_listed():
    assert set(SORT_SQL) == {
        "profile_title",
        "profile_type",
        "user_email",
        "user_full_name",
        "created_at",
    }
    assert all(isinstance(value, str) for value in SORT_SQL.values())


def test_search_field_catalog_maps_only_known_sql_expressions():
    expected = {
        "profile_id",
        "profile_type",
        "profile_title",
        "profile_sector",
        "user_id",
        "user_email",
        "user_full_name",
        "user_active",
        "national_id",
        "legal_national_id",
        "economic_code",
        "registration_number",
        "document_status",
        "document_type_code",
        "contact",
        "description",
    }
    assert set(FIELD_SQL) == expected
