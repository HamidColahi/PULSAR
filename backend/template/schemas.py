# ============================================================
# File: backend/template/schemas.py
# Description: Request contracts for the coded Template Workbench page
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# Last Modified: 2026-12-12 (Asia/Baku)
# ============================================================
from pydantic import BaseModel, Field


class TemplateCreate(BaseModel):
    template_code: str = Field(min_length=2, max_length=80)
    template_name: str = Field(min_length=1, max_length=200)
    template_type: str = Field(min_length=1, max_length=80)
    description: str | None = Field(default=None, max_length=2000)
    template_body: str | None = None
    parameters: dict = Field(default_factory=dict)
    is_active: bool = True


class TemplateUpdate(BaseModel):
    template_name: str | None = Field(default=None, min_length=1, max_length=200)
    template_type: str | None = Field(default=None, min_length=1, max_length=80)
    description: str | None = Field(default=None, max_length=2000)
    template_body: str | None = None
    parameters: dict | None = None
    is_active: bool | None = None
