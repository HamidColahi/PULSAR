# ============================================================
# File: backend/template_component_demo/service.py
# Description: Application service for the Template Component Developer Example
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ============================================================
from typing import Any


def inspect_runtime_payload(
    *,
    user_id: Any,
    parameters: dict,
    selected_record: dict | None,
    context: dict,
) -> dict:
    """Return a safe diagnostic summary without trusting launch metadata."""
    record = selected_record if isinstance(selected_record, dict) else {}
    runtime_context = context if isinstance(context, dict) else {}
    launch_parameters = parameters if isinstance(parameters, dict) else {}

    return {
        "authenticated": True,
        "runtime_user_id": str(user_id),
        "received": {
            "parameters": launch_parameters,
            "selected_record": record,
            "context": runtime_context,
        },
        "diagnostics": {
            "parameter_count": len(launch_parameters),
            "selected_record_received": bool(record),
            "selected_record_field_count": len(record),
            "selected_record_fields": sorted(str(key) for key in record.keys()),
            "context_received": bool(runtime_context),
            "context_field_count": len(runtime_context),
        },
    }
