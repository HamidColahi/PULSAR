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



class _ScalarResult:
    def __init__(self, value):
        self.value = value

    def scalar(self):
        return self.value


class _CaptureSession:
    def __init__(self, value=True):
        self.value = value
        self.statement = None
        self.parameters = None

    async def execute(self, statement, parameters):
        self.statement = str(statement)
        self.parameters = parameters
        return _ScalarResult(self.value)


@pytest.mark.asyncio
async def test_permission_resolver_requires_explicit_global_confirmation():
    from general.permissions.service import has_permission

    session = _CaptureSession(True)
    result = await has_permission(
        session,
        str(uuid4()),
        "SECURITY.PERMISSION.GRANT",
        None,
    )

    assert result is True
    assert "grant_row.global_confirmed IS TRUE" in session.statement
    assert "grant_row.page_key IS NULL" in session.statement
    assert session.parameters["page_key"] is None


@pytest.mark.asyncio
async def test_permission_resolver_passes_exact_page_context():
    from general.permissions.service import has_permission

    session = _CaptureSession(True)
    await has_permission(
        session,
        str(uuid4()),
        "GRID.BULK_DELETE",
        "page_t_customer_grid",
    )

    assert "grant_row.page_key = CAST(:page_key AS TEXT)" in session.statement
    assert session.parameters["page_key"] == "page_t_customer_grid"


@pytest.mark.asyncio
async def test_page_administrator_cannot_manage_global_scope():
    from fastapi import HTTPException

    from general.permissions.service import require_grant_authority

    session = _CaptureSession(False)
    with pytest.raises(HTTPException) as error:
        await require_grant_authority(
            session,
            str(uuid4()),
            None,
            target_is_global=True,
        )

    assert error.value.status_code == 403
    assert session.parameters["target_page_key"] is None
    assert session.parameters["target_is_global"] is True


@pytest.mark.asyncio
async def test_page_administrator_can_manage_only_matching_page_scope():
    from general.permissions.service import require_grant_authority

    session = _CaptureSession(True)
    await require_grant_authority(
        session,
        str(uuid4()),
        "page_t_customer_grid",
        target_is_global=False,
    )

    assert session.parameters["target_page_key"] == "page_t_customer_grid"
    assert session.parameters["target_is_global"] is False
    assert "admin_grant.page_key = :target_page_key" in session.statement



@pytest.mark.asyncio
async def test_permission_resolver_joins_grants_by_numeric_permission_id():
    from general.permissions.service import has_permission

    session = _CaptureSession(True)
    await has_permission(
        session,
        str(uuid4()),
        "SECURITY.PERMISSION.GRANT",
        None,
    )

    assert "permission_row.permission_id = grant_row.permission_id" in session.statement
    assert "permission_row.permission_code = :permission_code" in session.statement
    assert "grant_row.permission_code" not in session.statement


@pytest.mark.asyncio
async def test_grant_authority_joins_catalog_by_numeric_permission_id():
    from general.permissions.service import require_grant_authority

    session = _CaptureSession(True)
    await require_grant_authority(
        session,
        str(uuid4()),
        "page_t_customer_grid",
        target_is_global=False,
    )

    assert "admin_permission.permission_id = admin_grant.permission_id" in session.statement
    assert "admin_permission.permission_code = 'SECURITY.PERMISSION.GRANT'" in session.statement
    assert "admin_grant.permission_code" not in session.statement
