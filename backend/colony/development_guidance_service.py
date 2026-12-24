# ===============================================
# File: Pulsar/backend/colony/development_guidance_service.py
#
# Description:
# Adapter for the authoritative Colony guidance function
#
# Change Date: 2026-12-11 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from __future__ import annotations

import logging
from typing import Any

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


logger = logging.getLogger(__name__)


class ColonyDevelopmentGuidanceError(Exception):
    """Represent a controlled Colony development-guidance failure."""

    def __init__(self, message: str, status_code: int = 400):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


class ColonyDevelopmentGuidanceService:
    """Call Colony's authoritative, read-only PostgreSQL guidance function."""

    ENGINE_VERSION = "DATABASE_FUNCTION"
    GUIDANCE_QUERY = """
        SELECT pulsar.fn_colony_guidance(
            CAST(:project_id AS bigint),
            CAST(:pb_id AS bigint)
        ) AS guidance
    """

    def __init__(self, session: AsyncSession):
        self.session = session

    @staticmethod
    def _normalize_result(value: Any) -> dict[str, Any]:
        if isinstance(value, dict):
            return value
        if isinstance(value, str):
            import json
            try:
                parsed = json.loads(value)
            except json.JSONDecodeError as exc:
                raise ColonyDevelopmentGuidanceError(
                    "Colony guidance returned invalid JSON.",
                    502,
                ) from exc
            if isinstance(parsed, dict):
                return parsed
        raise ColonyDevelopmentGuidanceError(
            "Colony guidance returned an unsupported result.",
            502,
        )

    async def evaluate_context(
        self,
        project_id: int,
        context_type: str = "PROJECT",
        pb_id: int | None = None,
        sb_id: int | None = None,
    ) -> dict[str, Any]:
        """Evaluate the supported Colony rule at the requested record context."""
        normalized_type = (context_type or "PROJECT").strip().upper()
        if normalized_type not in {"PROJECT", "PB", "SB"}:
            raise ColonyDevelopmentGuidanceError(
                "Unsupported Colony guidance context type.",
                422,
            )
        if normalized_type == "PROJECT":
            if pb_id is not None or sb_id is not None:
                raise ColonyDevelopmentGuidanceError(
                    "Project guidance cannot include PB or SB identifiers.",
                    422,
                )
            return await self.evaluate_project(project_id)

        if pb_id is None:
            raise ColonyDevelopmentGuidanceError(
                "A parent Product Backlog identifier is required.",
                422,
            )

        if normalized_type == "PB":
            if sb_id is not None:
                raise ColonyDevelopmentGuidanceError(
                    "PB guidance cannot include an SB identifier.",
                    422,
                )
            payload = await self.evaluate_project(project_id, pb_id)
            payload["context"] = {"context_type": "PB", "pb_id": pb_id}
            return payload

        if type(sb_id) is not int or sb_id < 1:
            raise ColonyDevelopmentGuidanceError(
                "A valid Sprint Backlog identifier is required.",
                422,
            )

        try:
            result = await self.session.execute(
                text(
                    """
                    SELECT EXISTS (
                        SELECT 1
                        FROM pulsar.t_cln_sprint_backlog AS sb
                        INNER JOIN pulsar.t_cln_product_backlog AS pb
                            ON pb.c_pb_id = sb.c_pb_id
                        WHERE sb.c_sb_id = :sb_id
                          AND sb.c_pb_id = :pb_id
                          AND pb.c_project_id = :project_id
                    )
                    """
                ),
                {
                    "sb_id": sb_id,
                    "pb_id": pb_id,
                    "project_id": project_id,
                },
            )
            belongs_to_context = bool(result.scalar())
        except Exception as exc:
            raise ColonyDevelopmentGuidanceError(
                "Sprint Backlog context could not be validated.",
                503,
            ) from exc

        if not belongs_to_context:
            raise ColonyDevelopmentGuidanceError(
                "The selected Sprint Backlog item does not belong to the supplied project and PB context.",
                404,
            )

        payload = await self.evaluate_project(project_id, pb_id)
        payload["context"] = {
            "context_type": "SB",
            "pb_id": pb_id,
            "sb_id": sb_id,
        }
        payload["parent_pb_recommendations"] = payload.get("recommended_actions") or []
        payload["recommended_actions"] = []
        payload["scope_note"] = (
            "The current deterministic Colony rule evaluator supports Project and PB rule mapping. "
            "For this SB selection, the displayed rule assessment is inherited from its verified parent PB; "
            "no SB-specific lifecycle transition or recommendation is inferred."
        )
        return payload

    async def select_option(
        self,
        project_id: int,
        action_code: str,
        pb_id: int | None = None,
    ) -> dict[str, Any]:
        """Backward-compatible single-option selection."""
        payload = await self.select_options(project_id, [action_code], pb_id)
        item = payload["results"][0]
        return {
            "status": item["status"],
            "action_code": action_code,
            "result": item["result"],
            "mutation_performed": item["mutation_performed"],
        }

    async def select_options(
        self,
        project_id: int,
        action_codes: list[str],
        pb_id: int | None = None,
    ) -> dict[str, Any]:
        """Revalidate and execute an explicitly selected compatible option set atomically."""
        if not isinstance(action_codes, list) or not action_codes:
            raise ColonyDevelopmentGuidanceError(
                "At least one development option must be selected.",
                422,
            )

        normalized_codes = [
            code.strip() if isinstance(code, str) else ""
            for code in action_codes
        ]
        if any(not code for code in normalized_codes):
            raise ColonyDevelopmentGuidanceError(
                "Every selected development option requires a valid action code.",
                422,
            )
        if len(set(normalized_codes)) != len(normalized_codes):
            raise ColonyDevelopmentGuidanceError(
                "Duplicate development options cannot be selected.",
                422,
            )

        guidance = await self.evaluate_project(project_id, pb_id)
        decision_engine = guidance.get("decision_engine") or {}
        decision = decision_engine.get("development_decision") or {}
        decision_options = decision.get("options") or []
        legacy_executable_codes = {
            "RUN_COLONY_INCEPTION",
            "CREATE_PRIMARY_USECASE",
        }
        available_actions = [
            *(
                item for item in (guidance.get("recommended_actions") or [])
                if isinstance(item, dict) and item.get("action_code") in legacy_executable_codes
            ),
            *(item for item in decision_options if isinstance(item, dict) and item.get("selectable") is True),
        ]
        action_by_code = {
            action.get("action_code"): action
            for action in available_actions
            if isinstance(action, dict) and action.get("action_code")
        }
        selected_actions = []
        for code in normalized_codes:
            action = action_by_code.get(code)
            if action is None:
                raise ColonyDevelopmentGuidanceError(
                    "A selected option is no longer available. Refresh Colony guidance.",
                    409,
                )
            selected_actions.append(action)

        if len(selected_actions) > 1:
            decision_engine = guidance.get("decision_engine") or {}
            decision = decision_engine.get("development_decision") or {}
            options = decision.get("options") or []
            option_by_code = {
                item.get("action_code"): item
                for item in options
                if isinstance(item, dict) and item.get("action_code")
            }
            if not all(
                option_by_code.get(code, {}).get("selection_compatible") is True
                for code in normalized_codes
            ):
                raise ColonyDevelopmentGuidanceError(
                    "The selected options have no proven Colony compatibility contract and cannot be executed together.",
                    409,
                )

            compatibility = decision.get("compatibility_matrix") or []
            compatible_pairs = {
                frozenset((item.get("left_option_id"), item.get("right_option_id")))
                for item in compatibility
                if isinstance(item, dict) and item.get("compatible") is True
            }
            selected_ids = [
                option_by_code[code].get("option_id")
                for code in normalized_codes
            ]
            for index, left_id in enumerate(selected_ids):
                for right_id in selected_ids[index + 1:]:
                    if frozenset((left_id, right_id)) not in compatible_pairs:
                        raise ColonyDevelopmentGuidanceError(
                            "The selected option set is not fully validated as compatible.",
                            409,
                        )

        action_functions = {
            "RUN_COLONY_INCEPTION": "pulsar.fn_colony_inception",
            "CREATE_PRIMARY_USECASE": "pulsar.fn_colony_create_primary_usecase",
        }
        generic_row_numbers: dict[str, int] = {}
        for code in normalized_codes:
            if code in action_functions:
                continue
            if code.startswith("CREATE_TABLE1_ROW_"):
                suffix = code.removeprefix("CREATE_TABLE1_ROW_")
                if suffix.isdigit() and int(suffix) > 0:
                    generic_row_numbers[code] = int(suffix)
                    continue
            raise ColonyDevelopmentGuidanceError(
                "One or more selected development options have no approved PB/SB creation handler.",
                409,
            )

        results: list[dict[str, Any]] = []

        try:
            for code in normalized_codes:
                if code in action_functions:
                    function_name = action_functions[code]
                    statement = text(
                        f"""
                        SELECT {function_name}(
                            CAST(:project_id AS bigint)
                        ) AS result
                        """
                    )
                    parameters = {"project_id": project_id}
                else:
                    statement = text(
                        """
                        SELECT pulsar.fn_colony_create_table1_backlog_item(
                            CAST(:project_id AS bigint),
                            CAST(:row_no AS integer),
                            CAST(:pb_id AS bigint)
                        ) AS result
                        """
                    )
                    parameters = {
                        "project_id": project_id,
                        "row_no": generic_row_numbers[code],
                        "pb_id": pb_id,
                    }

                result = await self.session.execute(statement, parameters)
                payload = self._normalize_result(result.scalar_one_or_none())
                status = str(payload.get("status") or "UNKNOWN").upper()
                if status not in {"CREATED", "ALREADY_EXISTS", "ALREADY_INITIALIZED"}:
                    raise ColonyDevelopmentGuidanceError(
                        "A selected Colony operation did not return a recognized successful result.",
                        409,
                    )
                backlog_type = str(payload.get("backlog") or "").strip().upper()
                refresh_target = None
                if backlog_type in {"PB", "SB"}:
                    refresh_target = {
                        "backlog_type": backlog_type,
                        "record_id": payload.get("record_id"),
                        "record_code": payload.get("record_code"),
                        "parent_pb_id": payload.get("parent_pb_id"),
                    }

                results.append({
                    "action_code": code,
                    "status": status,
                    "result": payload,
                    "refresh_target": refresh_target,
                    "mutation_performed": status == "CREATED",
                })

            await self.session.commit()
            return {
                "status": "SUCCESS",
                "selected_action_codes": normalized_codes,
                "results": results,
                "mutation_performed": any(
                    item["mutation_performed"] for item in results
                ),
            }
        except ColonyDevelopmentGuidanceError:
            await self.session.rollback()
            raise
        except Exception as exc:
            await self.session.rollback()
            logger.exception(
                "Colony option-set execution failed; transaction rolled back. "
                "project_id=%s pb_id=%s action_codes=%s",
                project_id,
                pb_id,
                normalized_codes,
            )
            raise ColonyDevelopmentGuidanceError(
                "The selected Colony option set failed. All selected operations were rolled back. "
                "The server log contains the underlying database error.",
                409,
            ) from exc

    async def evaluate_project(
        self,
        project_id: int,
        pb_id: int | None = None,
    ) -> dict[str, Any]:
        """Return the exact JSON contract produced by fn_colony_guidance."""

        if type(project_id) is not int or project_id < 1:
            raise ColonyDevelopmentGuidanceError(
                "A valid project ID is required.",
                422,
            )
        if pb_id is not None and (type(pb_id) is not int or pb_id < 1):
            raise ColonyDevelopmentGuidanceError(
                "A valid Product Backlog item ID is required.",
                422,
            )

        try:
            result = await self.session.execute(
                text(self.GUIDANCE_QUERY),
                {"project_id": project_id, "pb_id": pb_id},
            )
            payload = self._normalize_result(result.scalar_one_or_none())
        except ColonyDevelopmentGuidanceError:
            raise
        except Exception as exc:
            raise ColonyDevelopmentGuidanceError(
                "The authoritative Colony guidance function could not be executed. "
                "Verify that pulsar.fn_colony_guidance(bigint, bigint) is installed.",
                503,
            ) from exc

        payload.setdefault("project", {})
        payload["project"].setdefault("c_project_id", project_id)
        payload["guidance_source"] = "pulsar.fn_colony_guidance(bigint, bigint)"
        payload["evaluation_mode"] = "READ_ONLY"
        payload["mutation_performed"] = payload.get("mutation_performed") is True
        decision_engine = payload.get("decision_engine") or {}
        decision = decision_engine.get("development_decision") or {}
        decision_options = decision.get("options") or []
        executable_action_codes = {
            "RUN_COLONY_INCEPTION",
            "CREATE_PRIMARY_USECASE",
        }
        payload["selection_supported"] = any(
            action.get("action_code") in executable_action_codes
            for action in (payload.get("recommended_actions") or [])
        ) or any(
            isinstance(option, dict) and option.get("selectable") is True
            for option in decision_options
        )
        return payload
