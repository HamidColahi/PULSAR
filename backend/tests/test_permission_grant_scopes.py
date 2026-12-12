# ============================================================
# File: backend/tests/test_permission_grant_scopes.py
# Description: Permission grant scope and explicit global confirmation tests
# In collaboration with GPT4 Chat Assistant: Bahram
# Last Modified: 2026-12-12 (Asia/Baku)
# ============================================================

from uuid import uuid4

import pytest
from pydantic import ValidationError

from general.permissions.routes import PermissionGrantCreate


def test_global_grant_requires_explicit_confirmation():
    with pytest.raises(ValidationError):
        PermissionGrantCreate(
            c_user_id=uuid4(),
            permission_code="GRID.BULK_DELETE",
            page_key=None,
            global_confirmed=False,
        )


def test_confirmed_global_grant_is_accepted():
    payload = PermissionGrantCreate(
        c_user_id=uuid4(),
        permission_code="SECURITY.PERMISSION.GRANT",
        page_key=None,
        global_confirmed=True,
    )

    assert payload.page_key is None
    assert payload.global_confirmed is True


def test_page_grant_does_not_require_global_confirmation():
    payload = PermissionGrantCreate(
        c_user_id=uuid4(),
        permission_code="GRID.BULK_DELETE",
        page_key="page_t_customer_grid",
    )

    assert payload.page_key == "page_t_customer_grid"
    assert payload.global_confirmed is False


def test_page_grant_rejects_global_confirmation_flag():
    with pytest.raises(ValidationError):
        PermissionGrantCreate(
            c_user_id=uuid4(),
            permission_code="GRID.BULK_DELETE",
            page_key="page_t_customer_grid",
            global_confirmed=True,
        )


def test_global_grant_rejects_false_confirmation_even_with_valid_period():
    with pytest.raises(ValidationError):
        PermissionGrantCreate(
            c_user_id=uuid4(),
            permission_code="SECURITY.PERMISSION.GRANT",
            page_key=None,
            global_confirmed=False,
        )
