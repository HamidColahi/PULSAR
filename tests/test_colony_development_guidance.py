from backend.colony.development_guidance_service import (
    ColonyDevelopmentGuidanceError,
    ColonyDevelopmentGuidanceService,
)


def make_rules():
    return [
        {
            "row_no": 1,
            "pbi_sbi": "(Product Backlog)",
            "rp": None,
            "backlog": "PB",
            "final_state": "Ready",
            "start_state": "If it doesn't exist",
            "action": "(Create)",
            "inquiry": "Product Backlog",
            "reaction": "Start",
            "event": "Colony Inception",
        },
        {
            "row_no": 2,
            "pbi_sbi": "Primary Usecase",
            "rp": "X=owner +1",
            "backlog": "PB",
            "final_state": "Create",
            "start_state": "Null",
            "action": "Insert",
            "inquiry": "Usecase",
            "reaction": "Request",
            "event": "Deriving Usecase",
        },
        {
            "row_no": 3,
            "pbi_sbi": "Usecase Definition",
            "rp": "X",
            "backlog": "SB",
            "final_state": "Ready",
            "start_state": "Create",
            "action": "Update",
            "inquiry": "Usecase",
            "reaction": "Start",
            "event": "Usecase Definition",
        },
    ]


def inception_record():
    return {
        "c_pb_id": 10,
        "c_pb_code": "PB-10-INIT",
        "c_pb_title": "(Product Backlog)",
        "c_pb_type": "PRODUCT_BACKLOG",
        "c_pb_status": "READY",
        "c_pb_colony_backlog": "PB",
        "c_pb_colony_inquiry": "Product Backlog",
        "c_pb_colony_event": "Colony Inception",
        "c_pb_colony_reaction": "Start",
        "c_pb_is_active": True,
    }


def primary_usecase_record():
    return {
        "c_pb_id": 11,
        "c_pb_code": "PB-10-001",
        "c_pb_title": "Primary Usecase",
        "c_pb_type": "USECASE",
        "c_pb_status": "CREATE",
        "c_pb_colony_backlog": "PB",
        "c_pb_colony_inquiry": "Usecase",
        "c_pb_colony_event": "Deriving Usecase",
        "c_pb_colony_reaction": "Request",
        "c_pb_is_active": True,
    }


def test_empty_project_offers_only_colony_inception():
    result = ColonyDevelopmentGuidanceService.evaluate_snapshot(
        make_rules(), [], []
    )

    assert result["evaluation_status"] == "INCEPTION_REQUIRED"
    assert [item["option_code"] for item in result["options"]] == [
        "RUN_COLONY_INCEPTION"
    ]
    assert result["mutation_performed"] is False


def test_inception_without_primary_usecase_offers_row_two():
    result = ColonyDevelopmentGuidanceService.evaluate_snapshot(
        make_rules(), [inception_record()], []
    )

    assert result["evaluation_status"] == "DEVELOPMENT_OPTIONS_AVAILABLE"
    assert [item["option_code"] for item in result["options"]] == [
        "CREATE_PRIMARY_USECASE"
    ]
    assert result["options"][0]["table_1_row_no"] == 2


def test_existing_primary_usecase_does_not_infer_later_transition():
    result = ColonyDevelopmentGuidanceService.evaluate_snapshot(
        make_rules(),
        [inception_record(), primary_usecase_record()],
        [],
    )

    assert result["evaluation_status"] == "TRANSITION_RULE_SUPPORT_REQUIRED"
    assert result["options"] == []
    assert result["project_state"]["rule_state"][1]["evaluation"] == "MATCHED"


def test_project_backlog_without_inception_is_a_conflict():
    unrelated = dict(primary_usecase_record())
    unrelated["c_pb_colony_event"] = "Unmapped Event"

    result = ColonyDevelopmentGuidanceService.evaluate_snapshot(
        make_rules(), [unrelated], []
    )

    assert result["evaluation_status"] == "STATE_CONFLICT"
    assert result["options"] == []
    assert result["project_state"]["unmatched_record_count"] == 1


def test_duplicate_inception_is_reported_as_conflict():
    result = ColonyDevelopmentGuidanceService.evaluate_snapshot(
        make_rules(),
        [inception_record(), {**inception_record(), "c_pb_id": 12}],
        [],
    )

    assert result["evaluation_status"] == "DUPLICATE_INCEPTION"
    assert result["options"] == []


def test_missing_inception_rule_is_rejected():
    try:
        ColonyDevelopmentGuidanceService.evaluate_snapshot(
            make_rules()[1:], [], []
        )
    except ColonyDevelopmentGuidanceError as exc:
        assert exc.status_code == 409
    else:
        raise AssertionError("Missing Inception rule must be rejected.")
