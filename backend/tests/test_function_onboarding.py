from inspect import getsource

from fastapi import HTTPException

from general.functions.function_onboarding import (
    FunctionOnboardingBinding,
    compare_function_contract,
    normalize_postgres_type,
    resolve_output_profile,
    resolve_parameter_panel_binding,
    validate_binding_source,
    provision_function_onboarding,
)


def test_normalize_postgres_type_handles_aliases_and_typmods():
    assert normalize_postgres_type("int8") == "bigint"
    assert normalize_postgres_type("character varying(255)") == "character varying"
    assert normalize_postgres_type("numeric(12, 2)") == "numeric"


def test_function_contract_matches_catalog_signature_and_defaults():
    definition = {
        "parameter_definition": [
            {"name": "p_c_project_id", "type": "bigint", "mode": "IN", "required": True},
            {"name": "p_c_pb_id", "type": "bigint", "mode": "IN", "required": False},
        ],
        "return_type": "jsonb",
    }
    catalog = {
        "parameter_names": ["p_c_project_id", "p_c_pb_id"],
        "parameter_types": ["bigint", "bigint"],
        "default_count": 1,
        "return_type": "jsonb",
    }

    checks = compare_function_contract(definition, catalog)

    assert all(item["status"] == "PASS" for item in checks)


def test_function_contract_rejects_parameter_name_mismatch():
    definition = {
        "parameter_definition": [
            {"name": "p_project_id", "type": "bigint", "mode": "IN", "required": True},
        ],
        "return_type": "jsonb",
    }
    catalog = {
        "parameter_names": ["p_c_project_id"],
        "parameter_types": ["bigint"],
        "default_count": 0,
        "return_type": "jsonb",
    }

    checks = compare_function_contract(definition, catalog)

    assert next(item for item in checks if item["code"] == "PARAMETER_CONTRACT")["status"] == "BLOCKED"


def test_function_contract_rejects_missing_database_default():
    definition = {
        "parameter_definition": [
            {"name": "p_required", "type": "bigint", "mode": "IN", "required": True},
            {"name": "p_optional", "type": "bigint", "mode": "IN", "required": False},
        ],
        "return_type": "jsonb",
    }
    catalog = {
        "parameter_names": ["p_required", "p_optional"],
        "parameter_types": ["bigint", "bigint"],
        "default_count": 0,
        "return_type": "jsonb",
    }

    checks = compare_function_contract(definition, catalog)

    assert next(item for item in checks if item["code"] == "PARAMETER_DEFAULTS")["status"] == "BLOCKED"



def test_function_contract_rejects_unsupported_inout_mode():
    definition = {
        "parameter_definition": [
            {"name": "p_value", "type": "bigint", "mode": "INOUT", "required": True},
        ],
        "return_type": "bigint",
    }
    catalog = {
        "parameter_names": ["p_value"],
        "parameter_types": ["bigint"],
        "default_count": 0,
        "return_type": "bigint",
    }

    checks = compare_function_contract(definition, catalog)

    assert next(item for item in checks if item["code"] == "PARAMETER_MODE_SUPPORT")["status"] == "BLOCKED"



def test_binding_source_accepts_explicit_selected_record_path():
    binding = FunctionOnboardingBinding(
        parameter_name="p_c_project_id",
        source_type="SELECTED_RECORD",
        source_path="c_project_id",
    )

    assert validate_binding_source(binding) == "c_project_id"


def test_binding_source_accepts_only_supported_profile_fields():
    binding = FunctionOnboardingBinding(
        parameter_name="p_user_id",
        source_type="PROFILE",
        source_path="user_id",
    )

    assert validate_binding_source(binding) == "user_id"


def test_binding_source_rejects_unknown_profile_field():
    binding = FunctionOnboardingBinding(
        parameter_name="p_user_id",
        source_type="PROFILE",
        source_path="password",
    )

    try:
        validate_binding_source(binding)
        assert False, "Expected HTTPException"
    except HTTPException as exc:
        assert exc.status_code == 422


def test_binding_source_requires_static_json_value():
    binding = FunctionOnboardingBinding(
        parameter_name="p_value",
        source_type="STATIC",
    )

    try:
        validate_binding_source(binding)
        assert False, "Expected HTTPException"
    except HTTPException as exc:
        assert exc.status_code == 422



def test_output_profile_resolves_json_document():
    profile = resolve_output_profile({
        "kind": "document",
        "data_type": "jsonb",
        "nullable": True,
    })

    assert profile is not None
    assert profile["output_type_code"] == "json"
    assert profile["renderer_key"] == "json-view"


def test_output_profile_resolves_collection_as_table():
    profile = resolve_output_profile({
        "kind": "collection",
        "data_type": "record",
        "nullable": True,
    })

    assert profile is not None
    assert profile["output_type_code"] == "table"
    assert profile["renderer_key"] == "data-grid"


def test_output_profile_uses_json_for_scalar_set_returning_functions():
    profile = resolve_output_profile({
        "kind": "collection",
        "data_type": "bigint",
        "nullable": True,
    })

    assert profile is not None
    assert profile["output_type_code"] == "json"
    assert profile["renderer_key"] == "json-view"


def test_output_profile_does_not_guess_unknown_or_void_outputs():
    assert resolve_output_profile({"kind": "none", "data_type": "void"}) is None
    assert resolve_output_profile({"kind": "unknown", "data_type": "custom_type"}) is None
    assert resolve_output_profile(None) is None


def test_panel_binding_requires_explicit_metadata():
    assert resolve_parameter_panel_binding({
        "name": "p_project_id",
        "type": "bigint",
        "mode": "IN",
        "required": True,
    }) is None


def test_panel_binding_uses_explicit_metadata_without_name_inference():
    binding = resolve_parameter_panel_binding({
        "name": "p_project_id",
        "type": "bigint",
        "mode": "IN",
        "required": True,
        "panel_binding": {
            "source_type": "SELECTED_RECORD",
            "source_path": "c_project_id",
        },
    })

    assert binding == {
        "parameter_name": "p_project_id",
        "source_type": "SELECTED_RECORD",
        "source_path": "c_project_id",
        "static_value": None,
        "binding_options": {},
    }



def test_onboarding_output_provisioning_delegates_to_sql_synchronizer():
    source = getsource(provision_function_onboarding)

    assert "pulsar.fn_sync_function_output_config" in source
    assert "INSERT INTO pulsar.t_function_output_config" not in source
