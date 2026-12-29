# ===============================================
# File: backend/tests/test_grid_personalization.py
# Description: Validation tests for personal Grid preferences
# Modified: 2026-12-04 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import pytest
from fastapi import HTTPException

from general.config.routes import (
    _effective_auto_retrieve,
    _effective_grid_layout,
    _validate_grid_layout,
    _validate_grid_search_filters,
)
from core.component_data import _parse_grid_search_filters


FIELD_METADATA = {
    "c_id": {
        "visible_in_grid": True,
        "visible_in_search": True,
    },
    "c_name": {
        "visible_in_grid": True,
        "visible_in_search": True,
    },
    "c_internal": {
        "visible_in_grid": False,
        "visible_in_search": False,
    },
}


def test_grid_layout_accepts_order_width_visibility_and_header_height():
    result = _validate_grid_layout(
        {
            "column_order": ["c_name", "c_id"],
            "column_widths": {"c_name": 320},
            "hidden_columns": ["c_id"],
            "header_height_px": 72,
        },
        FIELD_METADATA,
    )

    assert result == {
        "column_order": ["c_name", "c_id"],
        "column_widths": {"c_name": 320},
        "hidden_columns": ["c_id"],
        "header_height_px": 72,
    }


def test_grid_layout_rejects_unknown_fields():
    with pytest.raises(HTTPException) as error:
        _validate_grid_layout(
            {"column_order": ["c_internal"]},
            FIELD_METADATA,
        )

    assert error.value.status_code == 422


def test_grid_layout_requires_at_least_one_visible_column():
    with pytest.raises(HTTPException) as error:
        _validate_grid_layout(
            {"hidden_columns": ["c_id", "c_name"]},
            FIELD_METADATA,
        )

    assert error.value.status_code == 422


def test_grid_layout_rejects_out_of_range_width():
    with pytest.raises(HTTPException) as error:
        _validate_grid_layout(
            {"column_widths": {"c_name": 20}},
            FIELD_METADATA,
        )

    assert error.value.status_code == 422


def test_grid_search_filters_accept_only_searchable_fields():
    result = _validate_grid_search_filters(
        {
            "c_name": {
                "from": "Hamid",
                "to": "",
            }
        },
        FIELD_METADATA,
    )

    assert result == {
        "c_name": {
            "from": "Hamid",
            "to": "",
        }
    }


def test_grid_search_filters_reject_hidden_search_fields():
    with pytest.raises(HTTPException) as error:
        _validate_grid_search_filters(
            {"c_internal": {"from": "x"}},
            FIELD_METADATA,
        )

    assert error.value.status_code == 422


def test_grid_search_filters_drop_empty_ranges():
    result = _validate_grid_search_filters(
        {
            "c_name": {
                "from": "",
                "to": None,
            }
        },
        FIELD_METADATA,
    )

    assert result == {}



def test_grid_search_payload_parses_valid_filter_object():
    result = _parse_grid_search_filters(
        '{"c_name":{"from":"PULSAR","to":""}}'
    )

    assert result == {
        "c_name": {
            "from": "PULSAR",
            "to": "",
        }
    }


@pytest.mark.parametrize(
    "raw_value",
    [
        "not-json",
        "[]",
        '"text"',
        '{"c_name":{"from":{"nested":"value"}}}',
    ],
)
def test_grid_search_payload_rejects_invalid_shapes(raw_value):
    with pytest.raises(HTTPException) as error:
        _parse_grid_search_filters(raw_value)

    assert error.value.status_code == 422


def test_grid_search_payload_rejects_oversized_input():
    with pytest.raises(HTTPException) as error:
        _parse_grid_search_filters(" " * 20001)

    assert error.value.status_code == 422


def test_grid_search_payload_accepts_empty_payload():
    assert _parse_grid_search_filters(None) == {}



@pytest.mark.parametrize(
    ("developer_default", "user_override", "expected"),
    [
        (False, None, False),
        (True, None, True),
        (True, False, False),
        (False, True, True),
    ],
)
def test_user_auto_retrieve_override_precedes_developer_default(
    developer_default,
    user_override,
    expected,
):
    assert _effective_auto_retrieve(
        developer_default,
        user_override,
    ) is expected


def test_shared_enforced_layout_overrides_personal_layout():
    personal = {"column_order": ["c_id"]}
    shared = {"column_order": ["c_name"]}
    assert _effective_grid_layout(personal, shared, "ENFORCED") == shared


def test_shared_default_layout_is_fallback_only():
    personal = {"column_order": ["c_id"]}
    shared = {"column_order": ["c_name"]}
    assert _effective_grid_layout(personal, shared, "DEFAULT") == personal
    assert _effective_grid_layout({}, shared, "DEFAULT") == shared


def test_personal_layout_remains_effective_without_shared_layout():
    personal = {"column_order": ["c_id"]}
    assert _effective_grid_layout(personal, {}, None) == personal
