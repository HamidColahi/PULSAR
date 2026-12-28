"""
File: backend/colony/condition_table_service.py
Description: Activity-Diagram-scoped Class eligibility and Condition Table management.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
"""

from __future__ import annotations

from typing import Any
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


class ColonyConditionTableError(Exception):
    def __init__(self, message: str, status_code: int = 400):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


class ColonyConditionTableService:
    """Manage state rules using Classes connected to Object Actions in one Use Case diagram."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def _project_id(self, pb_id: int) -> int:
        result = await self.session.execute(
            text("""
                SELECT c_project_id
                FROM pulsar.t_cln_product_backlog
                WHERE c_pb_id = :pb_id
                  AND c_pb_is_active IS TRUE
            """),
            {"pb_id": pb_id},
        )
        project_id = result.scalar_one_or_none()
        if project_id is None:
            raise ColonyConditionTableError("The owning Use Case was not found or is inactive.", 404)
        return int(project_id)

    async def eligible_classes(self, pb_id: int) -> list[dict[str, Any]]:
        """Return Data Models for Class inquiries connected to Object Actions in this Use Case."""
        await self._project_id(pb_id)
        result = await self.session.execute(
            text("""
                WITH diagram_class_codes AS (
                    SELECT DISTINCT BTRIM(sb.c_sb_class_code) AS class_code
                    FROM pulsar.t_cln_sprint_backlog AS sb
                    WHERE sb.c_pb_id = :pb_id
                      AND sb.c_sb_is_active IS TRUE
                      AND sb.c_sb_element_type = 'DATA_FLOW'
                      AND sb.c_sb_source_destination_type = 'CLASS'
                      AND NULLIF(BTRIM(sb.c_sb_object_action_code), '') IS NOT NULL
                      AND NULLIF(BTRIM(sb.c_sb_class_code), '') IS NOT NULL
                      AND EXISTS (
                          SELECT 1
                          FROM pulsar.t_cln_sprint_backlog AS oa
                          WHERE oa.c_pb_id = sb.c_pb_id
                            AND oa.c_sb_is_active IS TRUE
                            AND oa.c_sb_colony_inquiry = 'Object Action'
                            AND oa.c_sb_code = sb.c_sb_object_action_code
                      )
                )
                SELECT
                    dm.c_data_model_id,
                    dm.c_model_name,
                    dm.c_model_type,
                    dm.c_schema_name,
                    dm.c_object_name,
                    COALESCE(dm.c_title, pb.c_pb_title, dm.c_model_name) AS c_title,
                    pb.c_pb_id AS class_pb_id,
                    pb.c_pb_code AS class_code,
                    pb.c_pb_title AS class_title
                FROM diagram_class_codes AS dc
                JOIN pulsar.t_cln_product_backlog AS pb
                  ON pb.c_pb_code = dc.class_code
                 AND pb.c_project_id = :project_id
                 AND pb.c_pb_is_active IS TRUE
                 AND pb.c_pb_colony_inquiry ILIKE 'Class%'
                JOIN pulsar.t_data_model AS dm
                  ON dm.c_pb_id = pb.c_pb_id
                 AND dm.c_state = 'ACTIVE'
                ORDER BY pb.c_pb_ordering NULLS LAST, pb.c_pb_title, dm.c_model_name
            """),
            {"pb_id": pb_id, "project_id": await self._project_id(pb_id)},
        )
        return [dict(row) for row in result.mappings().all()]

    async def _require_eligible_class(self, pb_id: int, class_id: UUID) -> dict[str, Any]:
        result = await self.session.execute(
            text("""
                SELECT eligible.*
                FROM (
                    WITH diagram_class_codes AS (
                        SELECT DISTINCT BTRIM(sb.c_sb_class_code) AS class_code
                        FROM pulsar.t_cln_sprint_backlog AS sb
                        WHERE sb.c_pb_id = :pb_id
                          AND sb.c_sb_is_active IS TRUE
                          AND sb.c_sb_element_type = 'DATA_FLOW'
                          AND sb.c_sb_source_destination_type = 'CLASS'
                          AND NULLIF(BTRIM(sb.c_sb_object_action_code), '') IS NOT NULL
                          AND NULLIF(BTRIM(sb.c_sb_class_code), '') IS NOT NULL
                          AND EXISTS (
                              SELECT 1
                              FROM pulsar.t_cln_sprint_backlog AS oa
                              WHERE oa.c_pb_id = sb.c_pb_id
                                AND oa.c_sb_is_active IS TRUE
                                AND oa.c_sb_colony_inquiry = 'Object Action'
                                AND oa.c_sb_code = sb.c_sb_object_action_code
                          )
                    )
                    SELECT dm.c_data_model_id, dm.c_model_name, dm.c_schema_name,
                           dm.c_object_name, pb.c_pb_title AS class_title
                    FROM diagram_class_codes AS dc
                    JOIN pulsar.t_cln_product_backlog AS pb
                      ON pb.c_pb_code = dc.class_code
                     AND pb.c_project_id = :project_id
                     AND pb.c_pb_is_active IS TRUE
                     AND pb.c_pb_colony_inquiry ILIKE 'Class%'
                    JOIN pulsar.t_data_model AS dm
                      ON dm.c_pb_id = pb.c_pb_id
                     AND dm.c_state = 'ACTIVE'
                ) AS eligible
                WHERE eligible.c_data_model_id = :class_id
            """),
            {"pb_id": pb_id, "project_id": await self._project_id(pb_id), "class_id": str(class_id)},
        )
        row = result.mappings().first()
        if row is None:
            raise ColonyConditionTableError(
                "The selected Class is not connected to an Object Action in this Use Case Activity Diagram.",
                422,
            )
        return dict(row)

    async def states(self, pb_id: int) -> list[dict[str, Any]]:
        project_id = await self._project_id(pb_id)
        result = await self.session.execute(
            text("""
                SELECT c_state::text AS state_code, c_desc AS state_title
                FROM pulsar.t_state
                WHERE c_project_id = :project_id
                ORDER BY c_state
            """),
            {"project_id": project_id},
        )
        return [dict(row) for row in result.mappings().all()]

    async def list_rules(self, pb_id: int, class_id: UUID | None = None) -> list[dict[str, Any]]:
        await self._project_id(pb_id)
        params: dict[str, Any] = {"pb_id": pb_id}
        class_filter = ""
        if class_id is not None:
            await self._require_eligible_class(pb_id, class_id)
            class_filter = " AND ct.c_class_id = :class_id"
            params["class_id"] = str(class_id)
        result = await self.session.execute(
            text(f"""
                SELECT ct.c_condition_id, ct.c_sequence, ct.c_class_id,
                       dm.c_model_name, dm.c_title AS class_title,
                       ct.c_start_state, ct.c_final_state, ct.c_trigger,
                       ct.c_condition, ct.c_validation_contract,
                       ct.c_title, ct.c_description, ct.c_status
                FROM pulsar.t_cln_condition_table AS ct
                JOIN pulsar.t_data_model AS dm
                  ON dm.c_data_model_id = ct.c_class_id
                WHERE ct.c_pb_id = :pb_id
                {class_filter}
                ORDER BY ct.c_class_id, ct.c_sequence, ct.c_condition_id
            """),
            params,
        )
        return [dict(row) for row in result.mappings().all()]

    async def save_rule(
        self,
        pb_id: int,
        payload: dict[str, Any],
        condition_id: UUID | None = None,
        actor_user_id: str | None = None,
    ) -> dict[str, Any]:
        await self._project_id(pb_id)
        try:
            class_id = UUID(str(payload.get("c_class_id")))
        except (ValueError, TypeError, AttributeError) as exc:
            raise ColonyConditionTableError("A valid Class identifier is required.", 422) from exc
        await self._require_eligible_class(pb_id, class_id)

        start_state = str(payload.get("c_start_state") or "").strip()
        final_state = str(payload.get("c_final_state") or "").strip()
        if not start_state or not final_state or start_state == final_state:
            raise ColonyConditionTableError("Start State and Final State are required and must be different.", 422)

        project_id = await self._project_id(pb_id)
        state_result = await self.session.execute(
            text("""
                SELECT COUNT(*)
                FROM pulsar.t_state
                WHERE c_project_id = :project_id
                  AND c_state::text IN (:start_state, :final_state)
            """),
            {"project_id": project_id, "start_state": start_state, "final_state": final_state},
        )
        if int(state_result.scalar_one()) != 2:
            raise ColonyConditionTableError("Both states must exist in the owning project's State Dictionary.", 422)

        sequence = payload.get("c_sequence")
        if type(sequence) is not int or sequence < 1:
            raise ColonyConditionTableError("Sequence must be a positive integer.", 422)

        values = {
            "pb_id": pb_id,
            "sequence": sequence,
            "class_id": str(class_id),
            "start_state": start_state,
            "final_state": final_state,
            "trigger": payload.get("c_trigger"),
            "condition": payload.get("c_condition"),
            "validation_contract": payload.get("c_validation_contract"),
            "title": payload.get("c_title"),
            "description": payload.get("c_description"),
            "actor_user_id": actor_user_id,
        }
        if condition_id is None:
            result = await self.session.execute(
                text("""
                    INSERT INTO pulsar.t_cln_condition_table
                        (c_pb_id, c_sequence, c_class_id, c_start_state, c_final_state,
                         c_trigger, c_condition, c_validation_contract, c_title,
                         c_description, c_user_id, c_created_at, log_user, log_time, log_state)
                    VALUES
                        (:pb_id, :sequence, CAST(:class_id AS uuid), :start_state, :final_state,
                         :trigger, :condition, :validation_contract, :title,
                         :description, CAST(:actor_user_id AS uuid), CURRENT_TIMESTAMP,
                         CAST(:actor_user_id AS uuid), CURRENT_TIMESTAMP, 'inserted')
                    RETURNING c_condition_id
                """),
                values,
            )
            saved_id = result.scalar_one()
        else:
            result = await self.session.execute(
                text("""
                    UPDATE pulsar.t_cln_condition_table
                    SET c_sequence = :sequence,
                        c_class_id = CAST(:class_id AS uuid),
                        c_start_state = :start_state,
                        c_final_state = :final_state,
                        c_trigger = :trigger,
                        c_condition = :condition,
                        c_validation_contract = :validation_contract,
                        c_title = :title,
                        c_description = :description,
                        log_user = CAST(:actor_user_id AS uuid),
                        log_time = CURRENT_TIMESTAMP,
                        log_state = 'updated'
                    WHERE c_condition_id = CAST(:condition_id AS uuid)
                      AND c_pb_id = :pb_id
                    RETURNING c_condition_id
                """),
                {**values, "condition_id": str(condition_id)},
            )
            saved_id = result.scalar_one_or_none()
            if saved_id is None:
                raise ColonyConditionTableError("The Condition Table rule was not found in this Use Case.", 404)
        return {"condition_id": str(saved_id), "status": "saved"}

    async def delete_rule(self, pb_id: int, condition_id: UUID) -> None:
        await self._project_id(pb_id)
        result = await self.session.execute(
            text("""
                DELETE FROM pulsar.t_cln_condition_table
                WHERE c_condition_id = :condition_id
                  AND c_pb_id = :pb_id
            """),
            {"condition_id": condition_id, "pb_id": pb_id},
        )
        if result.rowcount != 1:
            raise ColonyConditionTableError("The Condition Table rule was not found in this Use Case.", 404)
