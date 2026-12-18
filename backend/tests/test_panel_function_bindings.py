from types import SimpleNamespace

import pytest
from fastapi import HTTPException

from general.functions.function_executor import (
    TYPE_PATTERN,
    PanelFunctionRequest,
    _read_binding_path,
    _resolve_panel_binding,
    _declared_panel_binding,
    _inject_component_runtime_context,
    _validate_panel_binding_contract,
)


def test_selected_record_binding_uses_exact_path():
    request = PanelFunctionRequest(
        function_name="fn_example",
        cartable_key="page_example",
        selected_record={"c_project_id": 42},
    )
    found, value = _resolve_panel_binding(
        {
            "source_type": "SELECTED_RECORD",
            "source_path": "c_project_id",
        },
        "p_project_id",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )
    assert found is True
    assert value == 42


def test_binding_does_not_fall_back_to_parameter_name():
    request = PanelFunctionRequest(
        function_name="fn_example",
        cartable_key="page_example",
        selected_record={"p_project_id": 42},
    )
    found, value = _resolve_panel_binding(
        {
            "source_type": "SELECTED_RECORD",
            "source_path": "c_missing_project_id",
        },
        "p_project_id",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )
    assert found is False
    assert value is None


def test_parent_record_binding_supports_component_and_field_path():
    request = PanelFunctionRequest(
        function_name="fn_example",
        cartable_key="page_example",
        context={
            "parent_record_context": [
                {
                    "component_name": "dw_project_form",
                    "values": {"c_project_id": 91},
                }
            ]
        },
    )
    found, value = _resolve_panel_binding(
        {
            "source_type": "PARENT_RECORD",
            "source_path": "dw_project_form.c_project_id",
        },
        "p_project_id",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )
    assert found is True
    assert value == 91


class _FakeMappings:
    def first(self):
        return {"schm_name": "pulsar"}


class _FakeResult:
    def mappings(self):
        return _FakeMappings()


class _FakeSession:
    async def execute(self, statement, params):
        assert "pulsar.components_base" in str(statement)
        assert params == {"component_name": "dw_data_model_grid"}
        return _FakeResult()


@pytest.mark.asyncio
async def test_component_schema_is_injected_from_server_metadata():
    request = PanelFunctionRequest(
        function_name="sync_column_comments_to_dictionary",
        cartable_key="page_t_data_model_grid",
        context={
            "source_component": "dw_data_model_grid",
            "schema_name": "client_supplied_schema",
            "context_id": "context-1",
        },
    )

    await _inject_component_runtime_context(_FakeSession(), request)

    assert request.context["schema_name"] == "pulsar"
    assert request.context["context_id"] == "context-1"
    assert request.context["source_component"] == "dw_data_model_grid"


def test_runtime_context_binding_reads_schema_name():
    request = PanelFunctionRequest(
        function_name="sync_column_comments_to_dictionary",
        cartable_key="page_t_data_model_grid",
        context={"schema_name": "pulsar"},
    )
    found, value = _resolve_panel_binding(
        {
            "source_type": "RUNTIME_CONTEXT",
            "source_path": "schema_name",
        },
        "p_schema_name",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )
    assert found is True
    assert value == "pulsar"


def test_binding_contract_rejects_comma_separated_parameter_names():
    with pytest.raises(HTTPException) as exc:
        _validate_panel_binding_contract(
            {"p_schema_name, c_model_name": {
                "source_type": "SELECTED_RECORD",
                "source_path": "c_model_name",
            }},
            {"p_schema_name", "c_model_name"},
        )
    assert exc.value.status_code == 409
    assert "one Function parameter" in exc.value.detail
    assert "one binding row per parameter" in exc.value.detail


def test_binding_contract_accepts_multiple_independent_parameters():
    _validate_panel_binding_contract(
        {
            "p_schema_name": {"source_type": "RUNTIME_CONTEXT", "source_path": "schema_name"},
            "c_model_name": {"source_type": "SELECTED_RECORD", "source_path": "c_model_name"},
        },
        {"p_schema_name", "c_model_name"},
    )


def test_profile_binding_reads_only_declared_profile_fields():
    user = SimpleNamespace(id="user-1", email="user@example.com", profile_id=7)
    request = PanelFunctionRequest(
        function_name="fn_example",
        cartable_key="page_example",
    )
    found, value = _resolve_panel_binding(
        {"source_type": "PROFILE", "source_path": "profile_id"},
        "p_profile_id",
        request,
        user,
    )
    assert found is True
    assert value == 7


def test_static_binding_preserves_json_value():
    request = PanelFunctionRequest(
        function_name="fn_example",
        cartable_key="page_example",
    )
    found, value = _resolve_panel_binding(
        {"source_type": "STATIC", "static_value": {"mode": "safe"}},
        "p_options",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )
    assert found is True
    assert value == {"mode": "safe"}


def test_user_input_binding_uses_exact_parameter_name():
    request = PanelFunctionRequest(
        function_name="fn_example",
        cartable_key="page_example",
        parameters={"p_reason": "approved"},
    )
    found, value = _resolve_panel_binding(
        {"source_type": "USER_INPUT"},
        "p_reason",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )
    assert found is True
    assert value == "approved"


def test_binding_path_supports_nested_objects_and_lists():
    found, value = _read_binding_path(
        {"items": [{"value": "ok"}]},
        "items.0.value",
    )
    assert found is True
    assert value == "ok"


@pytest.mark.parametrize(
    "value",
    [
        "integer",
        "bigint",
        "numeric(12, 2)",
        "character varying(255)",
        "timestamp without time zone",
        "double precision",
        "uuid",
        "jsonb",
        "integer[]",
    ],
)
def test_postgresql_parameter_type_metadata_is_accepted(value):
    assert TYPE_PATTERN.fullmatch(value)


@pytest.mark.parametrize(
    "value",
    [
        "integer); DROP TABLE pulsar.t_user; --",
        "text, integer",
        "integer /* comment */",
        "text; SELECT 1",
    ],
)
def test_unsafe_parameter_type_metadata_is_rejected(value):
    assert TYPE_PATTERN.fullmatch(value) is None


def test_unknown_binding_source_is_rejected():
    with pytest.raises(HTTPException) as exc:
        _resolve_panel_binding(
            {"source_type": "PYTHON_EXPRESSION", "source_path": "anything"},
            "p_value",
            PanelFunctionRequest(
                function_name="fn_example",
                cartable_key="page_example",
            ),
            SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
        )
    assert exc.value.status_code == 500



def test_explicit_panel_binding_metadata_is_normalized():
    declaration = _declared_panel_binding({
        "name": "p_function_name",
        "panel_binding": {
            "source_type": "SELECTED_RECORD",
            "source_path": "function_name",
            "binding_options": {"trim": True},
        },
    })

    assert declaration == {
        "source_type": "SELECTED_RECORD",
        "source_path": "function_name",
        "static_value": None,
        "binding_options": {"trim": True},
    }


def test_missing_panel_binding_metadata_is_not_inferred():
    assert _declared_panel_binding({
        "name": "p_function_name",
        "type": "text",
        "required": True,
    }) is None


def test_invalid_panel_binding_metadata_is_rejected():
    with pytest.raises(HTTPException) as exc:
        _declared_panel_binding({
            "name": "p_function_name",
            "panel_binding": {
                "source_type": "SELECTED_RECORD",
                "source_path": "",
            },
        })
    assert exc.value.status_code == 409


def test_profile_panel_binding_rejects_unapproved_fields():
    with pytest.raises(HTTPException) as exc:
        _declared_panel_binding({
            "name": "p_secret",
            "panel_binding": {
                "source_type": "PROFILE",
                "source_path": "password",
            },
        })
    assert exc.value.status_code == 409


def test_static_panel_binding_requires_explicit_value():
    with pytest.raises(HTTPException) as exc:
        _declared_panel_binding({
            "name": "p_options",
            "panel_binding": {
                "source_type": "STATIC",
            },
        })
    assert exc.value.status_code == 409


def test_parent_record_binding_resolves_project_id_when_selected_sb_record_lacks_it():
    request = PanelFunctionRequest(
        function_name="fn_colony_guidance",
        cartable_key="page_sprint_backlog",
        selected_record={"c_pb_id": 26},
        context={
            "parent_record_context": [
                {
                    "component_name": "page_product_backlog",
                    "values": {
                        "c_project_id": 3,
                        "c_pb_id": 26,
                    },
                }
            ]
        },
    )

    found, value = _resolve_panel_binding(
        {
            "source_type": "PARENT_RECORD",
            "source_path": "c_project_id",
        },
        "p_c_project_id",
        request,
        SimpleNamespace(id="user-1", email="user@example.com", profile_id=7),
    )

    assert found is True
    assert value == 3
