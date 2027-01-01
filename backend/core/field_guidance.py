# ===============================================
# File: backend/core/field_guidance.py
# Description: Canonical field-guidance dictionary key contract.
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from fastapi import HTTPException

SUPPORTED_FIELD_MODES = {
    "list",
    "view",
    "insert",
    "update",
    "delete",
}


def build_field_guidance_key(
    component_name: str,
    field_name: str,
    field_mode: str,
) -> str:
    """Build the deterministic translation key for field guidance."""
    parts = (
        str(component_name or "").strip(),
        str(field_name or "").strip(),
        str(field_mode or "").strip().lower(),
    )

    if any(not part for part in parts):
        raise HTTPException(
            status_code=400,
            detail="Field guidance key segments must not be empty.",
        )

    if any("." in part for part in parts):
        raise HTTPException(
            status_code=400,
            detail="Field guidance key segments must not contain periods.",
        )

    if parts[2] not in SUPPORTED_FIELD_MODES:
        raise HTTPException(
            status_code=400,
            detail="Unsupported field guidance mode.",
        )

    return ".".join(parts)


def build_component_guidance_key(
    component_name: str,
    field_mode: str,
    page_key: str,
) -> str:
    """Build the deterministic translation key for page-scoped component guidance."""
    parts = (
        str(component_name or "").strip(),
        str(field_mode or "").strip().lower(),
        str(page_key or "").strip(),
    )

    if any(not part for part in parts):
        raise HTTPException(
            status_code=400,
            detail="Component guidance key segments must not be empty.",
        )

    if any("." in part for part in parts):
        raise HTTPException(
            status_code=400,
            detail="Component guidance key segments must not contain periods.",
        )

    if parts[1] not in SUPPORTED_FIELD_MODES:
        raise HTTPException(
            status_code=400,
            detail="Unsupported component guidance mode.",
        )

    return ".".join(parts)
