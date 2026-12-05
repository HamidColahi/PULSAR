# ===============================================
# File: backend/tests/test_translation_missing.py
# Description: Missing translation warning behavior
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from unittest.mock import AsyncMock

import pytest

from general.translation import routes


class FakeResult:
    def __init__(self, value):
        self.value = value

    def scalar_one_or_none(self):
        return self.value


class FakeSession:
    def __init__(self, value):
        self.value = value

    async def execute(self, statement):
        return FakeResult(self.value)


@pytest.mark.asyncio
async def test_missing_translation_logs_warning_and_returns_item_code(monkeypatch):
    logger = AsyncMock(return_value=101)
    monkeypatch.setattr(routes, "log_runtime_error", logger)

    result = await routes.get_translation(
        item_code="page_example.title",
        language_code="fa",
        db=FakeSession(None),
    )

    assert result == {"translated_text": "page_example.title"}
    logger.assert_awaited_once()
    arguments = logger.await_args.kwargs
    assert arguments["error_code"] == "TRANSLATION_NOT_FOUND"
    assert arguments["severity"] == "WARNING"
    assert arguments["error_type"] == "MISSING_TRANSLATION"
    assert arguments["parameters"] == {
        "item_code": "page_example.title",
        "language_code": "fa",
    }


@pytest.mark.asyncio
async def test_existing_translation_does_not_log_warning(monkeypatch):
    logger = AsyncMock(return_value=None)
    monkeypatch.setattr(routes, "log_runtime_error", logger)

    result = await routes.get_translation(
        item_code="page_example.title",
        language_code="en",
        db=FakeSession("Example page"),
    )

    assert result == {"translated_text": "Example page"}
    logger.assert_not_awaited()
