import pytest
from fastapi import HTTPException

from navigation.routes import _ensure_page_access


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
async def test_recent_tracking_uses_same_dashboard_page_type_guard():
    session = FakeSession(True)

    await _ensure_page_access(
        session,
        "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
        "page_t_cln_product_backlog_grid",
    )

    assert "pulsar.get_page_type(ua.page_key) IN ('O', 'RG')" in session.statement
    assert "allow_subpages" not in session.parameters
