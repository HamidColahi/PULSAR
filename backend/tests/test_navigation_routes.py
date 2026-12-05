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

    async def execute(self, statement, parameters):
        self.executed = True
        self.parameters = parameters
        return FakeResult(self.has_access)


@pytest.mark.asyncio
async def test_navigation_write_requires_current_page_view_access():
    session = FakeSession(True)

    await _ensure_page_access(
        session,
        "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
        "page_t_ai_definition_grid",
    )

    assert session.executed is True
    assert session.parameters["page_key"] == "page_t_ai_definition_grid"


@pytest.mark.asyncio
async def test_navigation_write_rejects_page_without_view_access():
    session = FakeSession(False)

    with pytest.raises(HTTPException) as exc_info:
        await _ensure_page_access(
            session,
            "4d10b6e0-0d8c-4a2d-b1ef-00d8f6df5c18",
            "page_t_ai_definition_grid",
        )

    assert exc_info.value.status_code == 403
