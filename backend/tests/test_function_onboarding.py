from general.functions.function_onboarding import (
    compare_function_contract,
    normalize_postgres_type,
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
