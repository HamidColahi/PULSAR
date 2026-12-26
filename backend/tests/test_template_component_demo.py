from template_component_demo.service import inspect_runtime_payload


def test_runtime_inspection_uses_authenticated_user_and_reports_panel_payload():
    result = inspect_runtime_payload(
        user_id="authenticated-user-42",
        parameters={"demo_name": "Developer Example"},
        selected_record={"c_project_id": 17, "c_project_name": "Colony"},
        context={"context_id": "project-grid", "source_component": "project-grid"},
    )

    assert result["authenticated"] is True
    assert result["runtime_user_id"] == "authenticated-user-42"
    assert result["received"]["parameters"]["demo_name"] == "Developer Example"
    assert result["received"]["selected_record"]["c_project_id"] == 17
    assert result["received"]["context"]["context_id"] == "project-grid"
    assert result["diagnostics"]["selected_record_field_count"] == 2


def test_runtime_inspection_handles_missing_optional_panel_inputs():
    result = inspect_runtime_payload(
        user_id=42,
        parameters={},
        selected_record=None,
        context={},
    )

    assert result["authenticated"] is True
    assert result["runtime_user_id"] == "42"
    assert result["diagnostics"]["selected_record_received"] is False
    assert result["diagnostics"]["selected_record_field_count"] == 0
