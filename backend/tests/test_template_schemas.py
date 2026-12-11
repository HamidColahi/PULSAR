# ============================================================
# File: backend/tests/test_template_schemas.py
# Description: Request schema tests for the coded Template Workbench page
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# Last Modified: 2026-12-12 (Asia/Baku)
# ============================================================

from pydantic import ValidationError
import pytest

from template.schemas import TemplateCreate, TemplateUpdate


def test_template_create_accepts_structured_parameters():
    payload = TemplateCreate(
        template_code="WELCOME_NOTE",
        template_name="Welcome Note",
        template_type="DOCUMENT",
        parameters={"user_name": {"type": "string", "required": False}},
    )
    assert payload.parameters["user_name"]["type"] == "string"


def test_template_create_rejects_empty_code():
    with pytest.raises(ValidationError):
        TemplateCreate(
            template_code="",
            template_name="Welcome Note",
            template_type="DOCUMENT",
        )


def test_template_update_allows_partial_changes():
    payload = TemplateUpdate(template_name="Updated name")
    assert payload.model_dump(exclude_unset=True) == {"template_name": "Updated name"}
