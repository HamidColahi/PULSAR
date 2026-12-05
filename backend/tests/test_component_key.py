# ===============================================
# File: backend/tests/test_component_key.py
# Description: Primary-key metadata and immutability tests
# Modified: 2026-12-05 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import pytest
from fastapi import HTTPException

from core.component_key import (
    analyze_primary_key,
    exclude_primary_key_fields,
)


@pytest.mark.parametrize(
    ("primary_key", "expected"),
    [
        ("c_id", ["c_id"]),
        ("c_parent_id,c_sequence", ["c_parent_id", "c_sequence"]),
        (["c_id"], ["c_id"]),
    ],
)
def test_primary_key_metadata_supports_single_and_composite_keys(
    primary_key,
    expected,
):
    assert analyze_primary_key(primary_key) == expected


def test_update_payload_excludes_single_primary_key_field():
    payload = {
        "c_id": 12,
        "c_name": "Updated",
        "c_description": "Description",
    }

    assert exclude_primary_key_fields("c_id", payload) == {
        "c_name": "Updated",
        "c_description": "Description",
    }


def test_update_payload_excludes_all_composite_primary_key_fields():
    payload = {
        "c_parent_id": 7,
        "c_sequence": 3,
        "c_name": "Updated",
    }

    assert exclude_primary_key_fields(
        "c_parent_id,c_sequence",
        payload,
    ) == {
        "c_name": "Updated",
    }


def test_update_payload_preserves_non_key_fields_when_no_key_is_submitted():
    payload = {"c_name": "Updated"}

    assert exclude_primary_key_fields("c_id", payload) == payload


def test_update_payload_rejects_invalid_primary_key_metadata():
    with pytest.raises(HTTPException):
        exclude_primary_key_fields("", {"c_name": "Updated"})
