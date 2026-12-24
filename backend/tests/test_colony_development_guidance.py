from unittest.mock import AsyncMock, MagicMock

import pytest

from colony.development_guidance_service import (
    ColonyDevelopmentGuidanceError,
    ColonyDevelopmentGuidanceService,
)


@pytest.mark.asyncio
async def test_guidance_calls_authoritative_database_function():
    session = MagicMock()
    result = MagicMock()
    result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "PROJECT_BACKLOG_EMPTY",
        "recommended_actions": [
            {
                "action_code": "RUN_COLONY_INCEPTION",
                "rule_row_no": 1,
                "function_name": "fn_colony_inception",
            }
        ],
        "mutation_performed": False,
    }
    session.execute = AsyncMock(return_value=result)

    payload = await ColonyDevelopmentGuidanceService(session).evaluate_project(12)

    session.execute.assert_awaited_once()
    statement = str(session.execute.await_args.args[0])
    assert "pulsar.fn_colony_guidance" in statement
    assert session.execute.await_args.args[1] == {
        "project_id": 12,
        "pb_id": None,
    }
    assert payload["guidance_source"] == "pulsar.fn_colony_guidance(bigint, bigint)"
    assert payload["recommended_actions"][0]["action_code"] == "RUN_COLONY_INCEPTION"
    assert payload["mutation_performed"] is False
    assert payload["selection_supported"] is True


@pytest.mark.asyncio
async def test_guidance_passes_selected_pb_id():
    session = MagicMock()
    result = MagicMock()
    result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "SELECTED_BACKLOG_ITEM",
        "recommended_actions": [],
    }
    session.execute = AsyncMock(return_value=result)

    await ColonyDevelopmentGuidanceService(session).evaluate_project(12, 45)

    assert session.execute.await_args.args[1] == {
        "project_id": 12,
        "pb_id": 45,
    }


@pytest.mark.asyncio
@pytest.mark.parametrize("project_id,pb_id", [(0, None), (1, 0), (True, None)])
async def test_invalid_identifiers_are_rejected(project_id, pb_id):
    service = ColonyDevelopmentGuidanceService(MagicMock())

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await service.evaluate_project(project_id, pb_id)

    assert error.value.status_code == 422


@pytest.mark.asyncio
async def test_database_function_failure_is_reported_as_unavailable():
    session = MagicMock()
    session.execute = AsyncMock(side_effect=RuntimeError("function missing"))

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).evaluate_project(12)

    assert error.value.status_code == 503
    assert "fn_colony_guidance" in error.value.message


def test_invalid_json_result_is_rejected():
    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        ColonyDevelopmentGuidanceService._normalize_result("{broken")

    assert error.value.status_code == 502


@pytest.mark.asyncio
async def test_selected_primary_usecase_action_is_revalidated_and_executed():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "SELECTED_BACKLOG_ITEM",
        "recommended_actions": [
            {"action_code": "CREATE_PRIMARY_USECASE", "rule_row_no": 2}
        ],
    }
    creation_result = MagicMock()
    creation_result.scalar_one_or_none.return_value = {
        "status": "CREATED",
        "c_pb_id": 91,
        "c_pb_code": "PB-12-PUC",
    }
    session.execute = AsyncMock(side_effect=[guidance_result, creation_result])
    session.commit = AsyncMock()

    payload = await ColonyDevelopmentGuidanceService(session).select_option(
        12, "CREATE_PRIMARY_USECASE", 45
    )

    assert session.execute.await_count == 2
    assert session.execute.await_args_list[0].args[1] == {
        "project_id": 12,
        "pb_id": 45,
    }
    assert "fn_colony_create_primary_usecase" in str(
        session.execute.await_args_list[1].args[0]
    )
    session.commit.assert_awaited_once()
    assert payload["mutation_performed"] is True
    assert payload["result"]["c_pb_id"] == 91


@pytest.mark.asyncio
async def test_stale_selected_action_is_rejected_without_mutation():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "SELECTED_BACKLOG_ITEM",
        "recommended_actions": [],
    }
    session.execute = AsyncMock(return_value=guidance_result)
    session.commit = AsyncMock()

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).select_option(
            12, "CREATE_PRIMARY_USECASE", 45
        )

    assert error.value.status_code == 409
    session.execute.assert_awaited_once()
    session.commit.assert_not_awaited()


@pytest.mark.asyncio
async def test_selected_inception_action_executes_and_commits():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "PROJECT_BACKLOG_EMPTY",
        "recommended_actions": [{"action_code": "RUN_COLONY_INCEPTION"}],
    }
    creation_result = MagicMock()
    creation_result.scalar_one_or_none.return_value = {
        "status": "CREATED",
        "c_pb_id": 88,
        "c_pb_code": "PB-12-INIT",
    }
    session.execute = AsyncMock(side_effect=[guidance_result, creation_result])
    session.commit = AsyncMock()

    payload = await ColonyDevelopmentGuidanceService(session).select_option(
        12, "RUN_COLONY_INCEPTION"
    )

    assert "fn_colony_inception" in str(session.execute.await_args_list[1].args[0])
    session.commit.assert_awaited_once()
    assert payload["mutation_performed"] is True


@pytest.mark.asyncio
async def test_selected_action_failure_rolls_back():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [{"action_code": "RUN_COLONY_INCEPTION"}],
    }
    session.execute = AsyncMock(
        side_effect=[guidance_result, RuntimeError("database failure")]
    )
    session.rollback = AsyncMock()

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).select_option(
            12, "RUN_COLONY_INCEPTION"
        )

    assert error.value.status_code == 409
    session.rollback.assert_awaited_once()


@pytest.mark.asyncio
async def test_review_only_action_cannot_be_executed():
    session = MagicMock()
    result = MagicMock()
    result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [
            {"action_code": "REVIEW_EXISTING_PRIMARY_USECASE"}
        ],
    }
    session.execute = AsyncMock(return_value=result)
    session.commit = AsyncMock()
    session.rollback = AsyncMock()

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).select_option(
            12, "REVIEW_EXISTING_PRIMARY_USECASE", 45
        )

    assert error.value.status_code == 409
    session.execute.assert_awaited_once()
    session.commit.assert_not_awaited()
    session.rollback.assert_not_awaited()


@pytest.mark.asyncio
async def test_pb_context_uses_exact_parent_project_and_pb():
    session = MagicMock()
    result = MagicMock()
    result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "SELECTED_BACKLOG_ITEM",
        "recommended_actions": [],
    }
    session.execute = AsyncMock(return_value=result)

    payload = await ColonyDevelopmentGuidanceService(session).evaluate_context(
        project_id=12,
        context_type="PB",
        pb_id=45,
    )

    assert session.execute.await_args.args[1] == {
        "project_id": 12,
        "pb_id": 45,
    }
    assert payload["context"] == {"context_type": "PB", "pb_id": 45}


@pytest.mark.asyncio
async def test_sb_context_validates_parent_relationship_and_discloses_scope():
    session = MagicMock()
    validation = MagicMock()
    validation.scalar.return_value = True
    guidance = MagicMock()
    guidance.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "mode": "SELECTED_BACKLOG_ITEM",
        "recommended_actions": [],
    }
    session.execute = AsyncMock(side_effect=[validation, guidance])

    payload = await ColonyDevelopmentGuidanceService(session).evaluate_context(
        project_id=12,
        context_type="SB",
        pb_id=45,
        sb_id=78,
    )

    assert session.execute.await_count == 2
    assert session.execute.await_args_list[0].args[1] == {
        "sb_id": 78,
        "pb_id": 45,
        "project_id": 12,
    }
    assert payload["context"] == {
        "context_type": "SB",
        "pb_id": 45,
        "sb_id": 78,
    }
    assert "inherited from its verified parent PB" in payload["scope_note"]
    assert payload["parent_pb_recommendations"] == []
    assert payload["recommended_actions"] == []


@pytest.mark.asyncio
async def test_sb_context_rejects_unrelated_sprint_backlog_item():
    session = MagicMock()
    validation = MagicMock()
    validation.scalar.return_value = False
    session.execute = AsyncMock(return_value=validation)

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).evaluate_context(
            project_id=12,
            context_type="SB",
            pb_id=45,
            sb_id=78,
        )

    assert error.value.status_code == 404
    session.execute.assert_awaited_once()


@pytest.mark.asyncio
async def test_multi_selection_rejects_options_without_compatibility_evidence():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [
            {"action_code": "RUN_COLONY_INCEPTION", "rule_row_no": 1},
            {"action_code": "CREATE_PRIMARY_USECASE", "rule_row_no": 2},
        ],
        "decision_engine": {
            "development_decision": {
                "options": [
                    {
                        "action_code": "RUN_COLONY_INCEPTION",
                        "option_id": "TABLE1:1",
                        "selection_compatible": False,
                    },
                    {
                        "action_code": "CREATE_PRIMARY_USECASE",
                        "option_id": "TABLE1:2",
                        "selection_compatible": False,
                    },
                ],
                "compatibility_matrix": [],
            }
        },
    }
    session.execute = AsyncMock(return_value=guidance_result)
    session.commit = AsyncMock()

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).select_options(
            12,
            ["RUN_COLONY_INCEPTION", "CREATE_PRIMARY_USECASE"],
        )

    assert error.value.status_code == 409
    session.execute.assert_awaited_once()
    session.commit.assert_not_awaited()


@pytest.mark.asyncio
async def test_selected_table1_insert_option_creates_pb_or_sb_record():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [],
        "decision_engine": {
            "development_decision": {
                "options": [
                    {
                        "action_code": "CREATE_TABLE1_ROW_5",
                        "option_id": "TABLE1:5",
                        "rule_row_no": 5,
                        "selectable": True,
                        "selection_compatible": False,
                    }
                ],
                "compatibility_matrix": [],
            }
        },
    }
    creation_result = MagicMock()
    creation_result.scalar_one_or_none.return_value = {
        "status": "CREATED",
        "backlog": "SB",
        "record_id": 321,
        "record_code": "SB-12-T1-5",
    }
    session.execute = AsyncMock(side_effect=[guidance_result, creation_result])
    session.commit = AsyncMock()

    payload = await ColonyDevelopmentGuidanceService(session).select_options(
        12,
        ["CREATE_TABLE1_ROW_5"],
        pb_id=91,
    )

    assert session.execute.await_count == 2
    statement = str(session.execute.await_args_list[1].args[0])
    assert "fn_colony_create_table1_backlog_item" in statement
    assert session.execute.await_args_list[1].args[1] == {
        "project_id": 12,
        "row_no": 5,
        "pb_id": 91,
    }
    assert payload["results"][0]["status"] == "CREATED"
    assert payload["results"][0]["refresh_target"] == {
        "backlog_type": "SB",
        "record_id": 321,
        "record_code": "SB-12-T1-5",
        "parent_pb_id": None,
    }
    assert payload["mutation_performed"] is True
    session.commit.assert_awaited_once()


@pytest.mark.asyncio
async def test_compatible_table1_work_items_are_created_in_one_transaction():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [],
        "decision_engine": {
            "development_decision": {
                "options": [
                    {
                        "action_code": "CREATE_TABLE1_ROW_3",
                        "option_id": "TABLE1:3",
                        "rule_row_no": 3,
                        "owner_row_no": 2,
                        "selectable": True,
                        "selection_compatible": True,
                    },
                    {
                        "action_code": "CREATE_TABLE1_ROW_4",
                        "option_id": "TABLE1:4",
                        "rule_row_no": 4,
                        "owner_row_no": 2,
                        "selectable": True,
                        "selection_compatible": True,
                    },
                ],
                "compatibility_matrix": [
                    {
                        "left_option_id": "TABLE1:3",
                        "right_option_id": "TABLE1:4",
                        "compatible": True,
                    }
                ],
            }
        },
    }
    created_results = []
    for row_no in (3, 4):
        result = MagicMock()
        result.scalar_one_or_none.return_value = {
            "status": "CREATED",
            "backlog": "SB",
            "record_id": 300 + row_no,
            "record_code": f"SB-12-T1-{row_no}",
        }
        created_results.append(result)

    session.execute = AsyncMock(side_effect=[guidance_result, *created_results])
    session.commit = AsyncMock()

    payload = await ColonyDevelopmentGuidanceService(session).select_options(
        12,
        ["CREATE_TABLE1_ROW_3", "CREATE_TABLE1_ROW_4"],
        pb_id=91,
    )

    assert session.execute.await_count == 3
    assert "fn_colony_create_table1_backlog_item" in str(session.execute.await_args_list[1].args[0])
    assert session.execute.await_args_list[1].args[1]["row_no"] == 3
    assert session.execute.await_args_list[2].args[1]["row_no"] == 4
    assert all(item["status"] == "CREATED" for item in payload["results"])
    assert payload["mutation_performed"] is True
    session.commit.assert_awaited_once()


@pytest.mark.asyncio
async def test_multi_selection_executes_only_server_validated_compatible_options():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [
            {"action_code": "RUN_COLONY_INCEPTION", "rule_row_no": 1},
            {"action_code": "CREATE_PRIMARY_USECASE", "rule_row_no": 2},
        ],
        "decision_engine": {
            "development_decision": {
                "options": [
                    {
                        "action_code": "RUN_COLONY_INCEPTION",
                        "option_id": "TABLE1:1",
                        "selection_compatible": True,
                    },
                    {
                        "action_code": "CREATE_PRIMARY_USECASE",
                        "option_id": "TABLE1:2",
                        "selection_compatible": True,
                    },
                ],
                "compatibility_matrix": [
                    {
                        "left_option_id": "TABLE1:1",
                        "right_option_id": "TABLE1:2",
                        "compatible": True,
                    }
                ],
            }
        },
    }
    first_result = MagicMock()
    first_result.scalar_one_or_none.return_value = {
        "status": "CREATED",
        "c_pb_id": 88,
    }
    second_result = MagicMock()
    second_result.scalar_one_or_none.return_value = {
        "status": "CREATED",
        "c_pb_id": 89,
    }
    session.execute = AsyncMock(
        side_effect=[guidance_result, first_result, second_result]
    )
    session.commit = AsyncMock()

    payload = await ColonyDevelopmentGuidanceService(session).select_options(
        12,
        ["RUN_COLONY_INCEPTION", "CREATE_PRIMARY_USECASE"],
    )

    assert session.execute.await_count == 3
    assert "fn_colony_inception" in str(session.execute.await_args_list[1].args[0])
    assert "fn_colony_create_primary_usecase" in str(session.execute.await_args_list[2].args[0])
    session.commit.assert_awaited_once()
    assert payload["selected_action_codes"] == [
        "RUN_COLONY_INCEPTION",
        "CREATE_PRIMARY_USECASE",
    ]
    assert payload["mutation_performed"] is True


@pytest.mark.asyncio
async def test_multi_selection_rolls_back_all_operations_when_one_fails():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [
            {"action_code": "RUN_COLONY_INCEPTION"},
            {"action_code": "CREATE_PRIMARY_USECASE"},
        ],
        "decision_engine": {
            "development_decision": {
                "options": [
                    {"action_code": "RUN_COLONY_INCEPTION", "option_id": "A", "selection_compatible": True},
                    {"action_code": "CREATE_PRIMARY_USECASE", "option_id": "B", "selection_compatible": True},
                ],
                "compatibility_matrix": [
                    {"left_option_id": "A", "right_option_id": "B", "compatible": True}
                ],
            }
        },
    }
    first_result = MagicMock()
    first_result.scalar_one_or_none.return_value = {"status": "CREATED"}
    session.execute = AsyncMock(
        side_effect=[guidance_result, first_result, RuntimeError("second operation failed")]
    )
    session.rollback = AsyncMock()
    session.commit = AsyncMock()

    with pytest.raises(ColonyDevelopmentGuidanceError) as error:
        await ColonyDevelopmentGuidanceService(session).select_options(
            12,
            ["RUN_COLONY_INCEPTION", "CREATE_PRIMARY_USECASE"],
        )

    assert error.value.status_code == 409
    session.rollback.assert_awaited_once()
    session.commit.assert_not_awaited()


@pytest.mark.asyncio
async def test_selected_inception_action_accepts_concurrent_idempotent_result():
    session = MagicMock()
    guidance_result = MagicMock()
    guidance_result.scalar_one_or_none.return_value = {
        "status": "SUCCESS",
        "recommended_actions": [
            {"action_code": "RUN_COLONY_INCEPTION", "rule_row_no": 1}
        ],
    }
    existing_result = MagicMock()
    existing_result.scalar_one_or_none.return_value = {
        "status": "ALREADY_INITIALIZED",
        "c_pb_id": 88,
        "c_pb_code": "PB-12-INIT",
    }
    session.execute = AsyncMock(side_effect=[guidance_result, existing_result])
    session.commit = AsyncMock()

    payload = await ColonyDevelopmentGuidanceService(session).select_option(
        12, "RUN_COLONY_INCEPTION"
    )

    assert payload["status"] == "ALREADY_INITIALIZED"
    assert payload["mutation_performed"] is False
    session.commit.assert_awaited_once()
