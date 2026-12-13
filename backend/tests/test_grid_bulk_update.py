# ===============================================
# File: backend/tests/test_grid_bulk_update.py
# Description: Validation tests for metadata-driven Grid bulk updates
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import pytest
from fastapi import HTTPException

from core.component_data import (
    _normalize_grid_bulk_changes,
    _validate_grid_bulk_field_configs,
)


def test_bulk_update_normalizes_changes_and_unique_field_names():
    normalized, field_names = _normalize_grid_bulk_changes(
        [
            {"identity": "1001", "field": "status", "value": "ACTIVE"},
            {"identity": "1002", "field": "description", "value": "Ready"},
            {"identity": "1002", "field": "status", "value": "ACTIVE"},
        ]
    )

    assert normalized == [
        ("1001", "status", "ACTIVE"),
        ("1002", "description", "Ready"),
        ("1002", "status", "ACTIVE"),
    ]
    assert field_names == ["description", "status"]


@pytest.mark.parametrize(
    "changes",
    [
        None,
        [],
        "not-a-list",
        [{}],
        [{"identity": "", "field": "status", "value": "ACTIVE"}],
        [{"identity": "1001", "field": "", "value": "ACTIVE"}],
        [
            {"identity": "1001", "field": "status", "value": "ACTIVE"},
            {"identity": "1001", "field": "status", "value": "INACTIVE"},
        ],
    ],
)
def test_bulk_update_rejects_invalid_or_duplicate_changes(changes):
    with pytest.raises(HTTPException) as error:
        _normalize_grid_bulk_changes(changes)

    assert error.value.status_code == 422


def test_bulk_update_rejects_more_than_one_thousand_cell_changes():
    changes = [
        {"identity": str(index), "field": "status", "value": "ACTIVE"}
        for index in range(1001)
    ]

    with pytest.raises(HTTPException) as error:
        _normalize_grid_bulk_changes(changes)

    assert error.value.status_code == 422


def test_bulk_update_accepts_only_explicitly_editable_fields():
    _validate_grid_bulk_field_configs(
        ["status"],
        {
            "status": {
                "grid_editable": True,
                "is_readonly": False,
                "visible_in_grid": True,
                "aggregate_enabled": False,
            }
        },
    )


@pytest.mark.parametrize(
    "config",
    [
        None,
        {
            "grid_editable": False,
            "is_readonly": False,
            "visible_in_grid": True,
            "aggregate_enabled": False,
        },
        {
            "grid_editable": True,
            "is_readonly": True,
            "visible_in_grid": True,
            "aggregate_enabled": False,
        },
        {
            "grid_editable": True,
            "is_readonly": False,
            "visible_in_grid": False,
            "aggregate_enabled": False,
        },
        {
            "grid_editable": True,
            "is_readonly": False,
            "visible_in_grid": True,
            "aggregate_enabled": True,
        },
    ],
)
def test_bulk_update_rejects_missing_or_ineligible_field_metadata(config):
    field_configs = {} if config is None else {"status": config}

    with pytest.raises(HTTPException) as error:
        _validate_grid_bulk_field_configs(["status"], field_configs)

    assert error.value.status_code == 403
