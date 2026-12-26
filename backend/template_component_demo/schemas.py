# ============================================================
# File: backend/template_component_demo/schemas.py
# Description: Runtime inspection contract for the Template Component Developer Example
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ============================================================
from typing import Any

from pydantic import BaseModel, Field


class ComponentDemoInspectRequest(BaseModel):
    """Untrusted launch data forwarded by the Context Panel."""

    parameters: dict[str, Any] = Field(default_factory=dict)
    selected_record: dict[str, Any] | None = None
    context: dict[str, Any] = Field(default_factory=dict)
