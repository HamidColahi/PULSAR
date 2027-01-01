# ===============================================
# File: backend/tests/test_field_guidance.py
# Description: Canonical field-guidance key contract tests
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import pytest
from fastapi import HTTPException

from core.field_guidance import (
    build_component_guidance_key,
    build_field_guidance_key,
)


def test_build_field_guidance_key_uses_canonical_identity():
    assert build_field_guidance_key(
        "cln_project",
        "c_project_description",
        "insert",
    ) == "cln_project.c_project_description.insert"


@pytest.mark.parametrize(
    "component_name,field_name,field_mode",
    [
        ("", "field_name", "insert"),
        ("component", "", "insert"),
        ("component", "field_name", ""),
        ("component.with.dot", "field_name", "insert"),
        ("component", "field.with.dot", "insert"),
        ("component", "field_name", "unknown"),
    ],
)
def test_build_field_guidance_key_rejects_ambiguous_or_invalid_identity(
    component_name,
    field_name,
    field_mode,
):
    with pytest.raises(HTTPException) as error:
        build_field_guidance_key(
            component_name,
            field_name,
            field_mode,
        )

    assert error.value.status_code == 400


from pydantic import ValidationError

from general.field_guidance.routes import (
    ComponentGuidanceSaveRequest,
    GuidanceSaveRequest,
)


def test_guidance_save_request_accepts_non_empty_markdown():
    request = GuidanceSaveRequest(
        component_name="cln_project",
        field_name="c_project_description",
        field_mode="insert",
        language_code="fa",
        markdown="# شرح پروژه",
    )
    assert request.markdown == "# شرح پروژه"


def test_guidance_save_request_rejects_empty_markdown():
    with pytest.raises(ValidationError):
        GuidanceSaveRequest(
            component_name="cln_project",
            field_name="c_project_description",
            field_mode="insert",
            language_code="fa",
            markdown="  \n ",
        )


def test_guidance_save_request_rejects_unexpected_fields():
    with pytest.raises(ValidationError):
        GuidanceSaveRequest(
            component_name="cln_project",
            field_name="c_project_description",
            field_mode="insert",
            language_code="fa",
            markdown="Guidance",
            arbitrary_item_code="unregistered.key",
        )


def test_guidance_catalog_supports_every_field_mode():
    from core.field_guidance import SUPPORTED_FIELD_MODES

    assert SUPPORTED_FIELD_MODES == {"list", "view", "insert", "update", "delete"}


def test_build_component_guidance_key_uses_page_scoped_identity():
    assert build_component_guidance_key(
        "dw_cln_project_form",
        "insert",
        "cln_project_definition",
    ) == "dw_cln_project_form.insert.cln_project_definition"


@pytest.mark.parametrize(
    "component_name,field_mode,page_key",
    [
        ("", "insert", "project_page"),
        ("component", "", "project_page"),
        ("component", "insert", ""),
        ("component.with.dot", "insert", "project_page"),
        ("component", "unknown", "project_page"),
    ],
)
def test_build_component_guidance_key_rejects_ambiguous_identity(
    component_name,
    field_mode,
    page_key,
):
    with pytest.raises(HTTPException) as error:
        build_component_guidance_key(component_name, field_mode, page_key)
    assert error.value.status_code == 400


def test_component_guidance_save_request_requires_page_scoped_identity():
    request = ComponentGuidanceSaveRequest(
        page_key="cln_project_definition",
        component_name="dw_cln_project_form",
        field_mode="insert",
        language_code="fa",
        markdown="# راهنمای فرم",
    )
    assert request.page_key == "cln_project_definition"


def test_component_guidance_save_request_rejects_empty_markdown():
    with pytest.raises(ValidationError):
        ComponentGuidanceSaveRequest(
            page_key="cln_project_definition",
            component_name="dw_cln_project_form",
            field_mode="insert",
            language_code="fa",
            markdown="  ",
        )
