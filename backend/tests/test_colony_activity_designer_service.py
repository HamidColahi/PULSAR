# ============================================================
# File: backend/tests/test_colony_activity_designer_service.py
# Description: Unit tests for Activity Designer element validation
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# ============================================================

import pytest

from colony.activity_designer_service import (
    ColonyActivityDesignerError,
    ColonyActivityDesignerService,
)


def test_activity_element_normalizes_type_and_order():
    element = ColonyActivityDesignerService._normalize_element(
        {
            "client_id": "node-1",
            "c_sb_element_type": "initial",
            "c_sb_ordering": 1,
            "c_sb_title": "Start",
        },
        0,
    )

    assert element["element_type"] == "INITIAL"
    assert element["ordering"] == 1
    assert element["title"] == "Start"


def test_activity_element_rejects_unknown_type():
    with pytest.raises(ColonyActivityDesignerError) as error:
        ColonyActivityDesignerService._normalize_element(
            {"c_sb_element_type": "UNKNOWN", "c_sb_ordering": 1},
            0,
        )

    assert error.value.status_code == 422


def test_data_flow_requires_existing_object_action_and_endpoint():
    with pytest.raises(ColonyActivityDesignerError, match="Object Action code"):
        ColonyActivityDesignerService._normalize_element(
            {
                "c_sb_element_type": "DATA_FLOW",
                "c_sb_ordering": 1,
                "c_sb_data_direction": "INBOUND",
                "c_sb_source_destination_type": "ACTOR",
                "c_sb_actor_code": "ACT-01",
            },
            0,
        )


def test_diagram_validation_requires_one_initial_and_one_final():
    validation = ColonyActivityDesignerService._validate_elements(
        [{"c_sb_element_type": "INITIAL"}]
    )

    assert validation["is_valid"] is False
    assert validation["initial_count"] == 1
    assert validation["final_count"] == 0
    assert any("FINAL" in message for message in validation["errors"])


def test_diagram_validation_checks_decision_jump_reference():
    validation = ColonyActivityDesignerService._validate_elements(
        [
            {
                "c_sb_id": 10,
                "c_sb_code": "SB-DECISION",
                "c_sb_element_type": "DECISION_POINT",
                "c_sb_true_jump_code": "JUMP-MISSING",
            }
        ]
    )

    assert validation["is_valid"] is False
    assert any("JUMP_CODE" in message for message in validation["errors"])



def test_data_flow_supports_multiple_endpoints_for_one_object_action():
    actor_flow = ColonyActivityDesignerService._normalize_element(
        {
            "client_id": "flow-actor",
            "c_sb_element_type": "DATA_FLOW",
            "c_sb_ordering": 1,
            "c_sb_data_direction": "INBOUND",
            "c_sb_object_action_code": "OA-01",
            "c_sb_source_destination_type": "ACTOR",
            "c_sb_actor_code": "ACT-01",
        },
        0,
    )
    class_flow = ColonyActivityDesignerService._normalize_element(
        {
            "client_id": "flow-class",
            "c_sb_element_type": "DATA_FLOW",
            "c_sb_ordering": 2,
            "c_sb_data_direction": "OUTBOUND",
            "c_sb_object_action_code": "OA-01",
            "c_sb_source_destination_type": "CLASS",
            "c_sb_class_code": "CLS-01",
        },
        1,
    )

    assert actor_flow["object_action_code"] == class_flow["object_action_code"] == "OA-01"
    assert actor_flow["actor_code"] == "ACT-01"
    assert class_flow["class_code"] == "CLS-01"
    assert actor_flow["data_direction"] == "INBOUND"
    assert class_flow["data_direction"] == "OUTBOUND"
