import inspect

import pytest
from fastapi import HTTPException

from navigation.routes import _ensure_page_access, _get_accessible_page_type, get_navigation


class FakeResult:
    def __init__(self, value):
        self.value = value

    def scalar(self):
        return self.value


class FakeSession:
    def __init__(self, has_access):
        self.has_access = has_access
        self.executed = False
        self.parameters = None
        self.statement = None

    async def execute(self, statement, parameters):
        self.executed = True
        self.parameters = parameters
        self.statement = str(statement)
        return FakeResult(self.has_access)


@pytest.mark.asyncio
async def test_dashboard_page_access_requires_view_and_allowed_page_type():
    session = FakeSession(True)

    await _ensure_page_access(
        session,
        "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
        "page_t_ai_definition_grid",
    )

    assert session.executed is True
    assert session.parameters["page_key"] == "page_t_ai_definition_grid"
    assert "pulsar.get_page_type(ua.page_key) IN ('O', 'RG')" in session.statement
    assert "allow_subpages" not in session.parameters


@pytest.mark.asyncio
async def test_dashboard_rejects_pages_outside_allowed_types():
    session = FakeSession(False)

    with pytest.raises(HTTPException) as exc_info:
        await _ensure_page_access(
            session,
            "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
            "page_t_cln_product_backlog_grid",
        )

    assert exc_info.value.status_code == 403
    assert "pulsar.get_page_type(ua.page_key) IN ('O', 'RG')" in session.statement


@pytest.mark.asyncio
async def test_recent_tracking_accepts_authorized_subpage_without_dashboard_filter():
    session = FakeSession("S")

    page_type = await _get_accessible_page_type(
        session,
        "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
        "page_t_cln_product_backlog_grid",
    )

    assert page_type == "S"
    assert "pulsar.get_page_type(ua.page_key)" in session.statement
    assert "pulsar.get_page_type(ua.page_key) IN ('O', 'RG')" not in session.statement
    assert session.parameters["page_key"] == "page_t_cln_product_backlog_grid"


@pytest.mark.asyncio
async def test_recent_tracking_still_rejects_pages_without_view_access():
    session = FakeSession(None)

    with pytest.raises(HTTPException) as exc_info:
        await _get_accessible_page_type(
            session,
            "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
            "page_t_cln_product_backlog_grid",
        )

    assert exc_info.value.status_code == 403



def test_dashboard_navigation_filters_all_page_link_sources_by_page_type():
    source = inspect.getsource(get_navigation)

    assert source.count("pulsar.get_page_type") >= 3
    assert "pulsar.get_page_type(ua.page_key) IN ('O', 'RG')" in source
    assert "pulsar.get_page_type(item.page_key) IN ('O', 'RG')" in source
    assert "recent.c_user_id" in source



def test_navigation_permission_action_uses_numeric_grant_foreign_key():
    source = inspect.getsource(get_navigation)

    assert "permission_row.permission_id = grant_row.permission_id" in source
    assert "grant_row.permission_code" not in source


def test_renderer_admin_page_query_uses_numeric_grant_foreign_key():
    from renderer.routes import list_renderer_admin_pages

    source = inspect.getsource(list_renderer_admin_pages)

    assert source.count("permission_id =") >= 2
    assert "grant_row.permission_code" not in source
    assert "capability_grant.permission_code" not in source
    assert "permission_row.permission_code = 'SECURITY.PERMISSION.GRANT'" in source
    assert "capability_permission.permission_code = 'RENDERER.ACCESS.MANAGE'" in source
