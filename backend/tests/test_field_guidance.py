from core.field_guidance import build_field_guidance_key
from fastapi import HTTPException
import pytest


def test_builds_deterministic_field_guidance_key():
    assert build_field_guidance_key(
        "cln_project",
        "c_project_description",
        "insert",
    ) == "cln_project.c_project_description.insert"


@pytest.mark.parametrize(
    "component_name,field_name,field_mode",
    [
        ("", "c_name", "insert"),
        ("cln_project", "", "insert"),
        ("cln_project", "c_name", ""),
        ("cln.project", "c_name", "insert"),
        ("cln_project", "c.name", "insert"),
        ("cln_project", "c_name", "unknown"),
    ],
)
def test_rejects_invalid_guidance_key_segments(
    component_name,
    field_name,
    field_mode,
):
    with pytest.raises(HTTPException):
        build_field_guidance_key(
            component_name,
            field_name,
            field_mode,
        )
