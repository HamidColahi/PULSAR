import inspect

import pytest
from fastapi import HTTPException

from navigation.routes import (
    NavigationGroupPayload,
    NavigationItemPayload,
    _ensure_navigation_manager,
    _validate_navigation_state,
    create_navigation_group,
    update_navigation_group,
    create_navigation_item,
    update_navigation_item_group,
)


class ScalarResult:
    def __init__(self, value):
        self.value = value

    def scalar(self):
        return self.value

    def scalar_one(self):
        return self.value


class MappingResult:
    def __init__(self, rows=None, scalar=None, rowcount=0):
        self.rows = rows or []
        self.value = scalar
        self.rowcount = rowcount

    def scalar(self):
        return self.value

    def scalar_one(self):
        return self.value

    def mappings(self):
        return self

    def all(self):
        return self.rows


class NavigationSession:
    def __init__(self, results):
        self.results = list(results)
        self.statements = []
        self.parameters = []
        self.committed = False

    async def execute(self, statement, parameters=None):
        self.statements.append(str(statement))
        self.parameters.append(parameters or {})
        return self.results.pop(0)

    async def commit(self):
        self.committed = True


@pytest.mark.asyncio
async def test_navigation_manager_requires_confirmed_global_capability_and_numeric_fk():
    session = NavigationSession([ScalarResult(True)])
    await _ensure_navigation_manager(session, "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18")

    sql = session.statements[0]
    assert "permission_row.permission_id = grant_row.permission_id" in sql
    assert "NAVIGATION.MANAGE" in sql
    assert "grant_row.page_key IS NULL" in sql
    assert "grant_row.global_confirmed IS TRUE" in sql
    assert "grant_row.permission_code" not in sql


@pytest.mark.asyncio
async def test_navigation_manager_rejects_missing_capability():
    session = NavigationSession([ScalarResult(False)])
    with pytest.raises(HTTPException) as exc_info:
        await _ensure_navigation_manager(session, "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18")
    assert exc_info.value.status_code == 403


def test_navigation_state_is_limited_to_active_and_inactive():
    assert _validate_navigation_state("active") == "active"
    assert _validate_navigation_state("INACTIVE") == "inactive"
    with pytest.raises(HTTPException) as exc_info:
        _validate_navigation_state("deleted")
    assert exc_info.value.status_code == 422


@pytest.mark.asyncio
async def test_group_creation_requires_existing_parent_and_persists_metadata():
    session = NavigationSession([ScalarResult(True), ScalarResult(1), ScalarResult(42)])
    payload = NavigationGroupPayload(
        group_code="BUSINESS",
        title="Business",
        icon="briefcase",
        parent_group_id=1,
        ordering=20,
        state="active",
    )
    result = await create_navigation_group(
        payload,
        current_user=type("User", (), {"id": "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18"})(),
        session=session,
    )
    assert result == {"group_id": 42}
    assert session.committed is True
    assert "INSERT INTO pulsar.t_navigation_group" in session.statements[2]
    assert session.parameters[2]["group_code"] == "BUSINESS"


@pytest.mark.asyncio
async def test_group_update_prevents_parent_cycles():
    session = NavigationSession([ScalarResult(True), ScalarResult('BUSINESS'), ScalarResult(1), ScalarResult(True)])
    payload = NavigationGroupPayload(
        group_code="BUSINESS",
        title="Business",
        parent_group_id=7,
    )
    with pytest.raises(HTTPException) as exc_info:
        await update_navigation_group(
            7,
            payload,
            current_user=type("User", (), {"id": "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18"})(),
            session=session,
        )
    assert exc_info.value.status_code == 422
    assert session.committed is False


@pytest.mark.asyncio
async def test_page_assignment_rejects_unknown_page():
    session = NavigationSession([ScalarResult(True), ScalarResult(None)])
    payload = NavigationItemPayload(page_key="missing_page", group_id=3)
    with pytest.raises(HTTPException) as exc_info:
        await create_navigation_item(
            payload,
            current_user=type("User", (), {"id": "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18"})(),
            session=session,
        )
    assert exc_info.value.status_code == 404
    assert session.committed is False


def test_navigation_admin_endpoints_use_global_capability_guard():
    from navigation import routes

    for endpoint in (
        routes.get_navigation_admin_catalog,
        routes.create_navigation_group,
        routes.update_navigation_group,
        routes.deactivate_navigation_group,
        routes.create_navigation_item,
        routes.update_navigation_item_group,
        routes.update_navigation_item,
        routes.deactivate_navigation_item,
    ):
        assert "_ensure_navigation_manager" in inspect.getsource(endpoint)



@pytest.mark.asyncio
async def test_inline_group_change_requires_active_group_and_updates_root_page_item():
    session = NavigationSession([ScalarResult(True), ScalarResult(True), MappingResult(rowcount=1)])
    result = await update_navigation_item_group(
        15,
        type("Payload", (), {"group_id": 3})(),
        current_user=type("User", (), {"id": "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18"})(),
        session=session,
    )
    assert result == {"navigation_item_id": 15, "group_id": 3, "updated": True}
    assert "page.page_type = 'O'" in session.statements[2]
    assert session.committed is True


@pytest.mark.asyncio
async def test_inline_group_change_rejects_inactive_group():
    session = NavigationSession([ScalarResult(True), ScalarResult(None)])
    with pytest.raises(HTTPException) as exc_info:
        await update_navigation_item_group(
            15,
            type("Payload", (), {"group_id": 3})(),
            current_user=type("User", (), {"id": "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18"})(),
            session=session,
        )
    assert exc_info.value.status_code == 404
    assert session.committed is False


def test_navigation_catalog_limits_page_assignments_to_root_pages():
    from navigation import routes

    source = inspect.getsource(routes.get_navigation_admin_catalog)
    assert "dp.page_type = 'O'" in source
    assert "WHERE page_type = 'O'" in source
