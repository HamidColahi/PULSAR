# ===============================================
# File: Pulsar/backend/colony/development_guidance_service.py
#
# Description:
# Adapter for the authoritative Colony guidance function
#
# Change Date: 2026-12-02 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from __future__ import annotations

from typing import Any

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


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

    async def select_option(
        self,
        project_id: int,
        action_code: str,
        pb_id: int | None = None,
    ) -> dict[str, Any]:
        """Re-evaluate guidance and execute only a currently offered safe action."""

        if not isinstance(action_code, str) or not action_code.strip():
            raise ColonyDevelopmentGuidanceError(
                "A valid guidance action code is required.",
                422,
            )

        guidance = await self.evaluate_project(project_id, pb_id)
        actions = guidance.get("recommended_actions") or []
        selected = next(
            (
                action for action in actions
                if action.get("action_code") == action_code
            ),
            None,
        )
        if selected is None:
            raise ColonyDevelopmentGuidanceError(
                "The selected action is no longer available. Refresh Colony guidance.",
                409,
            )

        action_functions = {
            "RUN_COLONY_INCEPTION": "pulsar.fn_colony_inception",
            "CREATE_PRIMARY_USECASE": "pulsar.fn_colony_create_primary_usecase",
        }
        function_name = action_functions.get(action_code)
        if function_name is None:
            raise ColonyDevelopmentGuidanceError(
                "The selected guidance action is not executable.",
                409,
            )

        try:
            result = await self.session.execute(
                text(
                    f"""
                    SELECT {function_name}(
                        CAST(:project_id AS bigint)
                    ) AS result
                    """
                ),
                {"project_id": project_id},
            )
            payload = self._normalize_result(result.scalar_one_or_none())
            await self.session.commit()
            return {
                "status": payload.get("status", "UNKNOWN"),
                "action_code": action_code,
                "result": payload,
                "mutation_performed": payload.get("status") == "CREATED",
            }
        except Exception as exc:
            await self.session.rollback()
            raise ColonyDevelopmentGuidanceError(
                "The selected Colony action failed. No creation was confirmed.",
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
        executable_action_codes = {
            "RUN_COLONY_INCEPTION",
            "CREATE_PRIMARY_USECASE",
        }
        payload["selection_supported"] = any(
            action.get("action_code") in executable_action_codes
            for action in (payload.get("recommended_actions") or [])
        )
        return payload
