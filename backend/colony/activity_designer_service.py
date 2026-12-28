"""
File: backend/colony/activity_designer_service.py
Description: SB-backed Colony Activity Diagram read, save, and validation service.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
"""

from __future__ import annotations

from typing import Any
from uuid import UUID, uuid4
import json

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


ELEMENT_TYPES = {
    "INITIAL",
    "FINAL",
    "DATA_FLOW",
    "USECASE_REFERENCE",
    "DECISION_POINT",
    "JUMP_CODE",
}


class ColonyActivityDesignerError(Exception):
    def __init__(self, message: str, status_code: int = 400):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


class ColonyActivityDesignerService:
    """Persist diagram elements as ordinary Sprint Backlog records."""

    def __init__(self, session: AsyncSession):
        self.session = session

    async def _load_root(self, pb_id: int, diagram_sb_id: int) -> dict[str, Any]:
        result = await self.session.execute(
            text(
                """
                SELECT c_sb_id, c_pb_id, c_sb_code, c_sb_title, c_sb_description,
                       c_sb_ordering, c_sb_status, c_sb_is_active
                FROM pulsar.t_cln_sprint_backlog
                WHERE c_sb_id = :diagram_sb_id
                  AND c_pb_id = :pb_id
                  AND c_sb_element_type = 'DIAGRAM'
                  AND c_sb_is_active IS TRUE
                """
            ),
            {"pb_id": pb_id, "diagram_sb_id": diagram_sb_id},
        )
        root = result.mappings().first()
        if root is None:
            raise ColonyActivityDesignerError(
                "The Activity Diagram root was not found in this Product Backlog.",
                404,
            )
        return dict(root)

    async def lock_diagram(self, pb_id: int, diagram_sb_id: int) -> None:
        """Serialize reads used for save authorization and the following snapshot write."""
        await self._load_root(pb_id, diagram_sb_id)
        await self.session.execute(
            text(
                """
                SELECT c_sb_id
                FROM pulsar.t_cln_sprint_backlog
                WHERE c_sb_id = :diagram_sb_id
                  AND c_pb_id = :pb_id
                  AND c_sb_element_type = 'DIAGRAM'
                FOR UPDATE
                """
            ),
            {"pb_id": pb_id, "diagram_sb_id": diagram_sb_id},
        )

    async def create_temporary_inquiry(
        self,
        pb_id: int,
        diagram_sb_id: int,
        object_type: str,
        title: str,
        description: str,
        actor_user_id: str | None = None,
    ) -> dict[str, Any]:
        """Create/reuse a Table 1 Actor or Class PB inquiry for this diagram context."""
        await self._load_root(pb_id, diagram_sb_id)
        normalized_type = str(object_type or "").strip().upper()
        inquiry_rule = {
            "ACTOR": {
                "inquiry_pattern": "Actor%",
                "owner_event": "Required information",
                "owner_intermediate_inquiry": "Required information",
            },
            "CLASS": {
                "inquiry_pattern": "Class%",
                "owner_event": "Required object",
                "owner_intermediate_inquiry": "Required object",
            },
        }.get(normalized_type)
        if inquiry_rule is None:
            raise ColonyActivityDesignerError("Inquiry type must be ACTOR or CLASS.", 422)

        clean_title = str(title or "").strip()
        clean_description = str(description or "").strip()
        if not clean_title or len(clean_title) > 500:
            raise ColonyActivityDesignerError("Inquiry title is required and must not exceed 500 characters.", 422)
        if not clean_description or len(clean_description) > 10000:
            raise ColonyActivityDesignerError("Inquiry description is required and must not exceed 10000 characters.", 422)

        # Resolve all three Table 1 rules from metadata and activate the dependency
        # chain in order: Object Action -> Required information/object -> PB inquiry.
        # This prevents row 8/12 from being invoked before their row 7 owner exists.
        base_rule_result = await self.session.execute(
            text("""
                SELECT row_no
                FROM pulsar.table_1
                WHERE UPPER(BTRIM(backlog)) = 'SB'
                  AND LOWER(BTRIM(action)) = 'insert'
                  AND LOWER(BTRIM(reaction)) = 'create'
                  AND LOWER(BTRIM(inquiry)) = 'object action'
                  AND LOWER(BTRIM(event)) = 'activity diagram'
                ORDER BY row_no
            """)
        )
        base_rule_rows = base_rule_result.scalars().all()
        if len(base_rule_rows) != 1:
            raise ColonyActivityDesignerError(
                "Colony Table 1 must define exactly one Object Action prerequisite for Activity Diagram.",
                409,
            )

        intermediate_rule_result = await self.session.execute(
            text("""
                SELECT row_no
                FROM pulsar.table_1
                WHERE UPPER(BTRIM(backlog)) = 'SB'
                  AND LOWER(BTRIM(action)) = 'insert'
                  AND LOWER(BTRIM(reaction)) = 'create'
                  AND LOWER(BTRIM(inquiry)) = LOWER(:inquiry)
                  AND LOWER(BTRIM(event)) = 'object action (requirements)'
                ORDER BY row_no
            """),
            {"inquiry": inquiry_rule["owner_intermediate_inquiry"]},
        )
        intermediate_rule_rows = intermediate_rule_result.scalars().all()
        if len(intermediate_rule_rows) != 1:
            raise ColonyActivityDesignerError(
                "Colony Table 1 must define exactly one Required information/object prerequisite.",
                409,
            )

        rule_result = await self.session.execute(
            text("""
                SELECT row_no
                FROM pulsar.table_1
                WHERE UPPER(BTRIM(backlog)) = 'PB'
                  AND LOWER(BTRIM(action)) = 'insert'
                  AND LOWER(BTRIM(reaction)) = 'create'
                  AND inquiry ILIKE :inquiry_pattern
                  AND LOWER(BTRIM(event)) = LOWER(:owner_event)
                ORDER BY row_no
            """),
            inquiry_rule,
        )
        rule_rows = rule_result.scalars().all()
        if len(rule_rows) != 1:
            raise ColonyActivityDesignerError(
                "Colony Table 1 must define exactly one PB Create rule for this Actor/Class inquiry context.",
                409,
            )

        row_no = int(rule_rows[0])

        project_result = await self.session.execute(
            text("""
                SELECT c_project_id
                FROM pulsar.t_cln_product_backlog
                WHERE c_pb_id = :pb_id AND c_pb_is_active IS TRUE
            """),
            {"pb_id": pb_id},
        )
        project_id = project_result.scalar_one_or_none()
        if project_id is None:
            raise ColonyActivityDesignerError("The owning Product Backlog item is unavailable.", 404)

        async def create_table1_item(table1_row_no: int) -> dict[str, Any]:
            result = await self.session.execute(
                text("""
                    SELECT pulsar.fn_colony_create_table1_backlog_item(
                        CAST(:project_id AS bigint),
                        CAST(:row_no AS integer),
                        CAST(:pb_id AS bigint)
                    ) AS result
                """),
                {"project_id": int(project_id), "row_no": table1_row_no, "pb_id": pb_id},
            )
            payload = result.scalar_one_or_none()
            if isinstance(payload, str):
                try:
                    payload = json.loads(payload)
                except json.JSONDecodeError as exc:
                    raise ColonyActivityDesignerError(
                        "Colony returned an invalid prerequisite result.", 502
                    ) from exc
            if not isinstance(payload, dict):
                raise ColonyActivityDesignerError(
                    "Colony returned an invalid prerequisite result.", 502
                )
            if str(payload.get("status") or "").upper() not in {"CREATED", "ALREADY_EXISTS"}:
                raise ColonyActivityDesignerError(
                    str(payload.get("message") or "A required Colony prerequisite could not be created."),
                    409,
                )
            return payload

        # The Activity Diagram root already exists. Materialize its missing
        # descendants in dependency order, preserving Table 1 as the authority.
        await create_table1_item(int(base_rule_rows[0]))
        await create_table1_item(int(intermediate_rule_rows[0]))

        result = await self.session.execute(
            text("""
                SELECT pulsar.fn_colony_create_table1_backlog_item(
                    CAST(:project_id AS bigint),
                    CAST(:row_no AS integer),
                    CAST(:pb_id AS bigint)
                ) AS result
            """),
            {"project_id": int(project_id), "row_no": row_no, "pb_id": pb_id},
        )
        payload = result.scalar_one_or_none()
        if isinstance(payload, str):
            try:
                payload = json.loads(payload)
            except json.JSONDecodeError as exc:
                raise ColonyActivityDesignerError("Colony returned an invalid inquiry result.", 502) from exc
        if not isinstance(payload, dict):
            raise ColonyActivityDesignerError("Colony did not return an inquiry record.", 502)

        status = str(payload.get("status") or "").upper()
        record_id = payload.get("record_id")
        if status not in {"CREATED", "ALREADY_EXISTS"} or type(record_id) is not int:
            raise ColonyActivityDesignerError(
                str(payload.get("message") or "The Table 1 inquiry could not be created in this context."),
                409,
            )

        inquiry_result = await self.session.execute(
            text("""
                SELECT c_pb_id, c_pb_code, c_pb_title, c_pb_description,
                       c_pb_colony_inquiry, c_pb_colony_reaction
                FROM pulsar.t_cln_product_backlog
                WHERE c_pb_id = :record_id
                  AND c_project_id = :project_id
                  AND c_pb_is_active IS TRUE
                FOR UPDATE
            """),
            {"record_id": record_id, "project_id": int(project_id)},
        )
        inquiry = inquiry_result.mappings().first()
        if inquiry is None:
            raise ColonyActivityDesignerError("The created PB inquiry could not be reloaded.", 409)

        if status == "CREATED":
            await self.session.execute(
                text("""
                    UPDATE pulsar.t_cln_product_backlog
                    SET c_pb_title = :title,
                        c_pb_description = :description,
                        c_pb_updated_at = CURRENT_TIMESTAMP,
                        log_user = CAST(:actor_user_id AS uuid),
                        log_time = CURRENT_TIMESTAMP
                    WHERE c_pb_id = :record_id
                      AND c_project_id = :project_id
                """),
                {
                    "title": clean_title,
                    "description": clean_description,
                    "record_id": record_id,
                    "project_id": int(project_id),
                    "actor_user_id": actor_user_id,
                },
            )


        final_result = await self.session.execute(
            text("""
                SELECT c_pb_id, c_pb_code, c_pb_title, c_pb_description,
                       c_pb_colony_inquiry, c_pb_colony_reaction
                FROM pulsar.t_cln_product_backlog
                WHERE c_pb_id = :record_id
            """),
            {"record_id": record_id},
        )
        row = dict(final_result.mappings().one())
        return {
            "status": status,
            "object_type": normalized_type,
            "pb_id": row["c_pb_id"],
            "code": row["c_pb_code"],
            "title": row["c_pb_title"],
            "description": row["c_pb_description"],
            "is_temporary": str(row["c_pb_colony_reaction"] or "").strip().lower() != "design",
            "message": payload.get("message"),
        }

    async def create_object_action(
        self,
        pb_id: int,
        diagram_sb_id: int,
        title: str,
        description: str,
        actor_user_id: str | None = None,
    ) -> dict[str, Any]:
        """Create or reuse an Object Action through its authoritative Table 1 rule."""
        await self._load_root(pb_id, diagram_sb_id)
        clean_title = str(title or "").strip()
        clean_description = str(description or "").strip()
        if not clean_title or len(clean_title) > 500:
            raise ColonyActivityDesignerError(
                "Object Action title is required and must not exceed 500 characters.", 422
            )
        if not clean_description or len(clean_description) > 10000:
            raise ColonyActivityDesignerError(
                "Object Action description is required and must not exceed 10000 characters.", 422
            )

        project_result = await self.session.execute(
            text("""
                SELECT c_project_id
                FROM pulsar.t_cln_product_backlog
                WHERE c_pb_id = :pb_id AND c_pb_is_active IS TRUE
            """),
            {"pb_id": pb_id},
        )
        project_id = project_result.scalar_one_or_none()
        if project_id is None:
            raise ColonyActivityDesignerError("The owning Product Backlog item is unavailable.", 404)

        rule_result = await self.session.execute(
            text("""
                SELECT row_no
                FROM pulsar.table_1
                WHERE UPPER(BTRIM(backlog)) = 'SB'
                  AND LOWER(BTRIM(action)) = 'insert'
                  AND LOWER(BTRIM(reaction)) = 'create'
                  AND LOWER(BTRIM(inquiry)) = 'object action'
                  AND LOWER(BTRIM(event)) = 'activity diagram'
                ORDER BY row_no
            """)
        )
        rule_rows = rule_result.scalars().all()
        if len(rule_rows) != 1:
            raise ColonyActivityDesignerError(
                "Colony Table 1 must define exactly one Object Action Create rule for Activity Diagram.",
                409,
            )

        result = await self.session.execute(
            text("""
                SELECT pulsar.fn_colony_create_table1_backlog_item(
                    CAST(:project_id AS bigint),
                    CAST(:row_no AS integer),
                    CAST(:pb_id AS bigint)
                ) AS result
            """),
            {"project_id": int(project_id), "row_no": int(rule_rows[0]), "pb_id": pb_id},
        )
        payload = result.scalar_one_or_none()
        if isinstance(payload, str):
            try:
                payload = json.loads(payload)
            except json.JSONDecodeError as exc:
                raise ColonyActivityDesignerError(
                    "Colony returned an invalid Object Action result.", 502
                ) from exc
        if not isinstance(payload, dict):
            raise ColonyActivityDesignerError("Colony did not return an Object Action record.", 502)

        status = str(payload.get("status") or "").upper()
        record_id = payload.get("record_id")
        if status not in {"CREATED", "ALREADY_EXISTS"} or type(record_id) is not int:
            raise ColonyActivityDesignerError(
                str(payload.get("message") or "The Object Action could not be created by Table 1."),
                409,
            )

        row_result = await self.session.execute(
            text("""
                SELECT c_sb_id, c_sb_code, c_sb_title, c_sb_description
                FROM pulsar.t_cln_sprint_backlog
                WHERE c_sb_id = :record_id
                  AND c_pb_id = :pb_id
                  AND c_sb_is_active IS TRUE
                  AND c_sb_colony_inquiry = 'Object Action'
                FOR UPDATE
            """),
            {"record_id": record_id, "pb_id": pb_id},
        )
        row = row_result.mappings().first()
        if row is None:
            raise ColonyActivityDesignerError(
                "The Table 1 Object Action record could not be reloaded in this PB.",
                409,
            )

        await self.session.execute(
            text("""
                UPDATE pulsar.t_cln_sprint_backlog
                SET c_sb_title = :title,
                    c_sb_description = :description,
                    c_sb_updated_at = CURRENT_TIMESTAMP,
                    log_user = CAST(:actor_user_id AS uuid),
                    log_time = CURRENT_TIMESTAMP
                WHERE c_sb_id = :record_id AND c_pb_id = :pb_id
            """),
            {
                "title": clean_title,
                "description": clean_description,
                "actor_user_id": actor_user_id,
                "record_id": record_id,
                "pb_id": pb_id,
            },
        )
        return {
            "status": status,
            "sb_id": record_id,
            "code": row["c_sb_code"],
            "title": clean_title,
            "description": clean_description,
            "message": payload.get("message"),
        }

    async def load_diagram(self, pb_id: int, diagram_sb_id: int) -> dict[str, Any]:
        root = await self._load_root(pb_id, diagram_sb_id)
        result = await self.session.execute(
            text(
                """
                SELECT
                    c_sb_id, c_sb_code, c_sb_title, c_sb_description,
                    c_sb_type, c_sb_ordering, c_sb_status,
                    c_sb_element_type, c_sb_data_direction,
                    c_sb_object_action_code, c_sb_source_destination_type,
                    c_sb_actor_code, c_sb_class_code, c_sb_inc_ext,
                    c_sb_inc_ext_usecase_id, c_sb_condition_type,
                    c_sb_condition, c_sb_true_jump_code, c_sb_jump_code,
                    c_sb_jump_target_id, c_sb_layout_x, c_sb_layout_y,
                    c_sb_flow_edges
                FROM pulsar.t_cln_sprint_backlog
                WHERE c_pb_id = :pb_id
                  AND c_sb_is_active IS TRUE
                  AND c_sb_element_type IN (
                      'INITIAL', 'FINAL', 'DATA_FLOW',
                      'USECASE_REFERENCE', 'DECISION_POINT', 'JUMP_CODE'
                  )
                ORDER BY c_sb_ordering, c_sb_id
                """
            ),
            {"pb_id": pb_id},
        )
        elements = [dict(row) for row in result.mappings().all()]

        project_result = await self.session.execute(
            text(
                """
                SELECT c_project_id
                FROM pulsar.t_cln_product_backlog
                WHERE c_pb_id = :pb_id AND c_pb_is_active IS TRUE
                """
            ),
            {"pb_id": pb_id},
        )
        project_id = project_result.scalar_one_or_none()
        reference_options = {"actors": [], "classes": [], "object_actions": [], "usecases": []}
        if project_id is not None:
            pb_options = await self.session.execute(
                text(
                    """
                    SELECT
                        pb.c_pb_id,
                        pb.c_pb_code,
                        pb.c_pb_title,
                        pb.c_pb_description,
                        pb.c_pb_colony_inquiry,
                        pb.c_pb_colony_reaction,
                        pb.c_pb_status,
                        COALESCE(
                            (
                                SELECT jsonb_agg(
                                    jsonb_build_object(
                                        'id', dm.c_data_model_id,
                                        'model_name', dm.c_model_name,
                                        'schema_name', dm.c_schema_name,
                                        'object_name', dm.c_object_name,
                                        'title', dm.c_title
                                    )
                                    ORDER BY dm.c_model_name
                                )
                                FROM pulsar.t_data_model AS dm
                                WHERE dm.c_pb_id = pb.c_pb_id
                                  AND dm.c_state = 'ACTIVE'
                            ),
                            '[]'::jsonb
                        ) AS data_models
                    FROM pulsar.t_cln_product_backlog AS pb
                    WHERE pb.c_project_id = :project_id
                      AND pb.c_pb_is_active IS TRUE
                      AND (
                          pb.c_pb_colony_inquiry ILIKE 'Actor%'
                          OR pb.c_pb_colony_inquiry ILIKE 'Class%'
                      )
                    ORDER BY pb.c_pb_ordering NULLS LAST, pb.c_pb_id
                    """
                ),
                {"project_id": project_id},
            )
            for option in pb_options.mappings().all():
                inquiry = str(option["c_pb_colony_inquiry"] or "").strip().lower()
                target = "actors" if inquiry.startswith("actor") else "classes"
                data_models = option["data_models"] or []
                if isinstance(data_models, str):
                    data_models = json.loads(data_models)
                reference_options[target].append({
                    "pb_id": option["c_pb_id"],
                    "code": option["c_pb_code"],
                    "title": option["c_pb_title"],
                    "description": option["c_pb_description"],
                    "inquiry": option["c_pb_colony_inquiry"],
                    "status": option["c_pb_status"],
                    "is_temporary": str(option["c_pb_colony_reaction"] or "").strip().lower() != "design",
                    "data_model_id": data_models[0]["id"] if len(data_models) == 1 else None,
                    "data_models": data_models,
                    "is_data_model_resolved": len(data_models) == 1,
                })

            object_options = await self.session.execute(
                text(
                    """
                    SELECT c_sb_code, c_sb_title
                    FROM pulsar.t_cln_sprint_backlog
                    WHERE c_pb_id = :pb_id
                      AND c_sb_is_active IS TRUE
                      AND c_sb_colony_inquiry = 'Object Action'
                    ORDER BY c_sb_ordering NULLS LAST, c_sb_id
                    """
                ),
                {"pb_id": pb_id},
            )
            reference_options["object_actions"] = [
                {"code": row["c_sb_code"], "title": row["c_sb_title"]}
                for row in object_options.mappings().all()
            ]

            usecase_options = await self.session.execute(
                text(
                    """
                    SELECT usecase_row.c_usecase_id, usecase_row.c_title,
                           backlog_row.c_sb_code
                    FROM pulsar.t_cln_usecase AS usecase_row
                    INNER JOIN pulsar.t_cln_sprint_backlog AS backlog_row
                        ON backlog_row.c_sb_id = usecase_row.c_sb_id
                    INNER JOIN pulsar.t_cln_product_backlog AS product_row
                        ON product_row.c_pb_id = backlog_row.c_pb_id
                    WHERE product_row.c_project_id = :project_id
                      AND backlog_row.c_sb_is_active IS TRUE
                      AND usecase_row.c_status <> 'CANCELLED'
                    ORDER BY usecase_row.c_title, usecase_row.c_usecase_id
                    """
                ),
                {"project_id": project_id},
            )
            reference_options["usecases"] = [
                {
                    "id": str(row["c_usecase_id"]),
                    "title": row["c_title"],
                    "code": row["c_sb_code"],
                }
                for row in usecase_options.mappings().all()
            ]

        return {
            "diagram": root,
            "elements": elements,
            "reference_options": reference_options,
            "validation": self._validate_elements(elements),
        }

    @staticmethod
    def _validate_elements(elements: list[dict[str, Any]]) -> dict[str, Any]:
        errors: list[str] = []
        initials = sum(item.get("c_sb_element_type") == "INITIAL" for item in elements)
        finals = sum(item.get("c_sb_element_type") == "FINAL" for item in elements)
        if initials != 1:
            errors.append("The diagram must contain exactly one INITIAL element.")
        if finals != 1:
            errors.append("The diagram must contain exactly one FINAL element.")

        element_ids = {item.get("c_sb_id") for item in elements if item.get("c_sb_id") is not None}
        jump_codes = {
            str(item.get("c_sb_jump_code")).strip()
            for item in elements
            if item.get("c_sb_element_type") == "JUMP_CODE"
            and item.get("c_sb_jump_code")
        }
        for item in elements:
            if item.get("c_sb_element_type") == "DECISION_POINT":
                code = str(item.get("c_sb_true_jump_code") or "").strip()
                if not code or code not in jump_codes:
                    errors.append(
                        f"Decision point {item.get('c_sb_code')} must reference an existing true-branch JUMP_CODE."
                    )
            if item.get("c_sb_element_type") == "JUMP_CODE":
                target_id = item.get("c_sb_jump_target_id")
                if target_id not in element_ids:
                    errors.append(
                        f"Jump {item.get('c_sb_jump_code')} must target an element in this diagram."
                    )
        return {
            "is_valid": not errors,
            "errors": errors,
            "initial_count": initials,
            "final_count": finals,
            "element_count": len(elements),
        }

    @staticmethod
    def _normalize_element(raw: dict[str, Any], index: int) -> dict[str, Any]:
        if not isinstance(raw, dict):
            raise ColonyActivityDesignerError("Every diagram element must be an object.", 422)

        element_type = str(raw.get("c_sb_element_type") or "").strip().upper()
        if element_type not in ELEMENT_TYPES:
            raise ColonyActivityDesignerError(
                f"Unsupported Activity Diagram element type: {element_type or '(empty)'}.",
                422,
            )

        title = str(raw.get("c_sb_title") or element_type.replace("_", " ").title()).strip()
        if not title or len(title) > 500:
            raise ColonyActivityDesignerError("Element title is required and must not exceed 500 characters.", 422)

        ordering = raw.get("c_sb_ordering", index + 1)
        if type(ordering) is not int or ordering < 1:
            raise ColonyActivityDesignerError("Element ordering must be a positive integer.", 422)

        item = {
            "id": raw.get("c_sb_id"),
            "client_id": str(raw.get("client_id") or f"element-{index + 1}"),
            "title": title,
            "description": raw.get("c_sb_description"),
            "element_type": element_type,
            "ordering": ordering,
            "data_direction": raw.get("c_sb_data_direction"),
            "object_action_code": raw.get("c_sb_object_action_code"),
            "source_destination_type": raw.get("c_sb_source_destination_type"),
            "actor_code": raw.get("c_sb_actor_code"),
            "class_code": raw.get("c_sb_class_code"),
            "inc_ext": raw.get("c_sb_inc_ext"),
            "inc_ext_usecase_id": raw.get("c_sb_inc_ext_usecase_id"),
            "condition_type": raw.get("c_sb_condition_type"),
            "condition": raw.get("c_sb_condition"),
            "true_jump_code": raw.get("c_sb_true_jump_code"),
            "jump_code": raw.get("c_sb_jump_code"),
            "jump_target_id": raw.get("c_sb_jump_target_id"),
            "jump_target_client_id": raw.get("jump_target_client_id"),
            "layout_x": raw.get("c_sb_layout_x"),
            "layout_y": raw.get("c_sb_layout_y"),
            "flow_edges": raw.get("c_sb_flow_edges") or [],
        }

        if item["layout_x"] is not None and (type(item["layout_x"]) is not int or not 0 <= item["layout_x"] <= 10000):
            raise ColonyActivityDesignerError("Node X position must be between 0 and 10000.", 422)
        if item["layout_y"] is not None and (type(item["layout_y"]) is not int or not 0 <= item["layout_y"] <= 10000):
            raise ColonyActivityDesignerError("Node Y position must be between 0 and 10000.", 422)
        if not isinstance(item["flow_edges"], list) or len(item["flow_edges"]) > 20:
            raise ColonyActivityDesignerError("Each node may have at most 20 flow connections.", 422)
        if item["id"] is not None and (type(item["id"]) is not int or item["id"] < 1):
            raise ColonyActivityDesignerError("Invalid Sprint Backlog element identifier.", 422)

        if element_type == "DATA_FLOW":
            item["data_direction"] = str(item["data_direction"] or "").strip().upper()
            item["source_destination_type"] = str(item["source_destination_type"] or "").strip().upper()
            item["object_action_code"] = str(item["object_action_code"] or "").strip()
            if item["data_direction"] not in {"INBOUND", "OUTBOUND"}:
                raise ColonyActivityDesignerError("Data Flow direction must be INBOUND or OUTBOUND.", 422)
            if not str(item["object_action_code"] or "").strip():
                raise ColonyActivityDesignerError("Data Flow requires an Object Action code.", 422)
            if item["source_destination_type"] == "ACTOR":
                if not str(item["actor_code"] or "").strip():
                    raise ColonyActivityDesignerError("Actor code is required for an ACTOR data endpoint.", 422)
                item["actor_code"] = str(item["actor_code"]).strip()
                item["class_code"] = None
            elif item["source_destination_type"] == "CLASS":
                if not str(item["class_code"] or "").strip():
                    raise ColonyActivityDesignerError("Class code is required for a CLASS data endpoint.", 422)
                item["class_code"] = str(item["class_code"]).strip()
                item["actor_code"] = None
            else:
                raise ColonyActivityDesignerError("Data endpoint type must be ACTOR or CLASS.", 422)

        elif element_type == "USECASE_REFERENCE":
            item["inc_ext"] = str(item["inc_ext"] or "").strip().upper()
            if item["inc_ext"] not in {"INCLUDE", "EXTEND"} or not item["inc_ext_usecase_id"]:
                raise ColonyActivityDesignerError("Use Case Reference requires INCLUDE/EXTEND and an existing Use Case ID.", 422)
            try:
                item["inc_ext_usecase_id"] = str(UUID(str(item["inc_ext_usecase_id"])))
            except (ValueError, TypeError):
                raise ColonyActivityDesignerError("The referenced Use Case ID must be a valid UUID.", 422)

        elif element_type == "DECISION_POINT":
            item["condition_type"] = str(item["condition_type"] or "").strip().upper()
            item["true_jump_code"] = str(item["true_jump_code"] or "").strip()
            if item["condition_type"] not in {"SQL", "EXPRESSION"} or not str(item["condition"] or "").strip():
                raise ColonyActivityDesignerError("Decision Point requires SQL/EXPRESSION and a condition.", 422)
            if not str(item["true_jump_code"] or "").strip():
                raise ColonyActivityDesignerError("Decision Point requires a true-branch jump code.", 422)

        elif element_type == "JUMP_CODE":
            item["jump_code"] = str(item["jump_code"] or "").strip()
            if not item["jump_code"] or len(item["jump_code"]) > 100:
                raise ColonyActivityDesignerError("Jump Code is required and must not exceed 100 characters.", 422)

        return item

    async def save_diagram(
        self,
        pb_id: int,
        diagram_sb_id: int,
        raw_elements: list[dict[str, Any]],
        actor_user_id: str | None = None,
    ) -> dict[str, Any]:
        await self.lock_diagram(pb_id, diagram_sb_id)
        if len(raw_elements) > 250:
            raise ColonyActivityDesignerError("A diagram cannot contain more than 250 elements.", 422)

        elements = [
            self._normalize_element(item, index)
            for index, item in enumerate(raw_elements)
        ]
        client_ids = [item["client_id"] for item in elements]
        if len(client_ids) != len(set(client_ids)):
            raise ColonyActivityDesignerError("Diagram element client identifiers must be unique.", 422)
        orderings = [item["ordering"] for item in elements]
        if len(orderings) != len(set(orderings)):
            raise ColonyActivityDesignerError("Diagram execution ordering values must be unique.", 422)
        root_result = await self.session.execute(
            text("SELECT c_sb_ordering FROM pulsar.t_cln_sprint_backlog WHERE c_sb_id=:diagram_sb_id AND c_pb_id=:pb_id AND c_sb_element_type='DIAGRAM'"),
            {"pb_id": pb_id, "diagram_sb_id": diagram_sb_id},
        )
        root_ordering = int(root_result.scalar_one())
        first_element_ordering = root_ordering + 1
        if sorted(orderings) != list(range(first_element_ordering, first_element_ordering + len(elements))):
            raise ColonyActivityDesignerError(
                f"Element ordering must start at DIAGRAM ordering + 1 ({first_element_ordering}) and remain continuous.",
                422,
            )
        if sum(item["element_type"] == "INITIAL" for item in elements) > 1:
            raise ColonyActivityDesignerError("An Activity Diagram can contain only one INITIAL element.", 422)
        if sum(item["element_type"] == "FINAL" for item in elements) > 1:
            raise ColonyActivityDesignerError("An Activity Diagram can contain only one FINAL element.", 422)

        existing_result = await self.session.execute(
            text(
                """
                SELECT c_sb_id, c_sb_code
                FROM pulsar.t_cln_sprint_backlog
                WHERE c_pb_id = :pb_id
                  AND c_sb_is_active IS TRUE
                  AND c_sb_element_type IN (
                      'INITIAL', 'FINAL', 'DATA_FLOW',
                      'USECASE_REFERENCE', 'DECISION_POINT', 'JUMP_CODE'
                  )
                FOR UPDATE
                """
            ),
            {"pb_id": pb_id},
        )
        existing = {int(row["c_sb_id"]): dict(row) for row in existing_result.mappings().all()}
        submitted_id_list = [item["id"] for item in elements if item["id"] is not None]
        submitted_ids = set(submitted_id_list)
        if len(submitted_id_list) != len(submitted_ids):
            raise ColonyActivityDesignerError("A Sprint Backlog element cannot appear more than once in a diagram snapshot.", 422)
        unknown_ids = submitted_ids - set(existing)
        if unknown_ids:
            raise ColonyActivityDesignerError(
                "One or more submitted elements do not belong to this Activity Diagram.",
                409,
            )

        jump_codes = [
            item["jump_code"] for item in elements
            if item["element_type"] == "JUMP_CODE"
        ]
        if len(jump_codes) != len(set(jump_codes)):
            raise ColonyActivityDesignerError("Jump Codes must be unique within the Product Backlog.", 422)

        by_client = {item["client_id"]: item for item in elements}
        for item in elements:
            for edge in item["flow_edges"]:
                if not isinstance(edge, dict):
                    raise ColonyActivityDesignerError("Flow connections must be objects.", 422)
                edge_kind = str(edge.get("kind") or "").strip().upper()
                target_client = str(edge.get("target_client_id") or "")
                if edge_kind not in {"CONTROL_FLOW", "OBJECT_FLOW"} or target_client not in by_client:
                    raise ColonyActivityDesignerError("Every Flow connection must have a valid type and target node.", 422)
                edge["kind"] = edge_kind
                edge["target_client_id"] = target_client
                edge["guard"] = str(edge.get("guard") or "").strip()[:250]
            if item["element_type"] == "DECISION_POINT" and item["true_jump_code"] not in jump_codes:
                raise ColonyActivityDesignerError(
                    "Every Decision Point true branch must reference a JUMP_CODE in this diagram.",
                    422,
                )
            if item["element_type"] == "JUMP_CODE":
                target_client = item["jump_target_client_id"]
                target_id = item["jump_target_id"]
                if target_client:
                    target = by_client.get(str(target_client))
                    if target is None:
                        raise ColonyActivityDesignerError("A Jump target does not exist in this diagram.", 422)
                elif target_id is None or target_id not in submitted_ids:
                    raise ColonyActivityDesignerError("Every Jump Code must target an element in this diagram.", 422)

        # Temporarily move existing execution positions to avoid unique-index collisions during reordering.
        if existing:
            offset = max(len(existing), len(elements), 1) + 100000
            for index, record_id in enumerate(existing):
                await self.session.execute(
                    text(
                        """
                        UPDATE pulsar.t_cln_sprint_backlog
                        SET c_sb_ordering = :ordering,
                            c_sb_element_type = NULL,
                            c_sb_true_jump_code = NULL,
                            c_sb_jump_code = NULL,
                            c_sb_jump_target_id = NULL
                        WHERE c_sb_id = :record_id AND c_pb_id = :pb_id
                        """
                    ),
                    {"ordering": offset + index, "record_id": record_id, "pb_id": pb_id},
                )

        id_by_client: dict[str, int] = {}
        code_by_client: dict[str, str] = {}

        for item in elements:
            record_id = item["id"]
            if record_id is None:
                record_code = f"AD-{pb_id}-{uuid4().hex[:12].upper()}"
                result = await self.session.execute(
                    text(
                        """
                        INSERT INTO pulsar.t_cln_sprint_backlog (
                            c_sb_code, c_sb_title, c_sb_description, c_pb_id,
                            c_sb_type, c_sb_source, c_sb_ordering,
                            c_sb_is_active, c_sb_element_type,
                            c_sb_data_direction, c_sb_object_action_code,
                            c_sb_source_destination_type, c_sb_actor_code,
                            c_sb_class_code, c_sb_inc_ext, c_sb_inc_ext_usecase_id,
                            c_sb_condition_type, c_sb_condition, c_sb_jump_code,
                            c_sb_layout_x, c_sb_layout_y, c_sb_flow_edges,
                            log_user, log_time
                        )
                        VALUES (
                            :code, :title, :description, :pb_id,
                            'ACTIVITY_DIAGRAM_ELEMENT', 'COLONY_ACTIVITY_DESIGNER', :ordering,
                            TRUE, NULL,
                            :data_direction, :object_action_code,
                            :source_destination_type, :actor_code,
                            :class_code, :inc_ext, CAST(:inc_ext_usecase_id AS uuid),
                            :condition_type, :condition, :jump_code,
                            :layout_x, :layout_y, '[]'::jsonb,
                            CAST(:actor_user_id AS uuid), CURRENT_TIMESTAMP
                        )
                        RETURNING c_sb_id
                        """
                    ),
                    {
                        "code": record_code,
                        "title": item["title"],
                        "description": item["description"],
                        "pb_id": pb_id,
                        "ordering": item["ordering"],
                        "data_direction": item["data_direction"],
                        "object_action_code": item["object_action_code"],
                        "source_destination_type": item["source_destination_type"],
                        "actor_code": item["actor_code"],
                        "class_code": item["class_code"],
                        "inc_ext": item["inc_ext"],
                        "inc_ext_usecase_id": item["inc_ext_usecase_id"],
                        "condition_type": item["condition_type"],
                        "condition": item["condition"],
                        "jump_code": item["jump_code"],
                        "layout_x": item["layout_x"],
                        "layout_y": item["layout_y"],
                        "actor_user_id": actor_user_id,
                    },
                )
                record_id = int(result.scalar_one())
            else:
                record_code = existing[record_id]["c_sb_code"]
                await self.session.execute(
                    text(
                        """
                        UPDATE pulsar.t_cln_sprint_backlog
                        SET c_sb_title = :title,
                            c_sb_description = :description,
                            c_sb_type = 'ACTIVITY_DIAGRAM_ELEMENT',
                            c_sb_ordering = :ordering,
                            c_sb_is_active = TRUE,
                            c_sb_element_type = NULL,
                            c_sb_data_direction = :data_direction,
                            c_sb_object_action_code = :object_action_code,
                            c_sb_source_destination_type = :source_destination_type,
                            c_sb_actor_code = :actor_code,
                            c_sb_class_code = :class_code,
                            c_sb_inc_ext = :inc_ext,
                            c_sb_inc_ext_usecase_id = CAST(:inc_ext_usecase_id AS uuid),
                            c_sb_condition_type = :condition_type,
                            c_sb_condition = :condition,
                            c_sb_true_jump_code = NULL,
                            c_sb_jump_code = :jump_code,
                            c_sb_jump_target_id = NULL,
                            c_sb_layout_x = :layout_x,
                            c_sb_layout_y = :layout_y,
                            c_sb_flow_edges = '[]'::jsonb,
                            c_sb_updated_at = CURRENT_TIMESTAMP,
                            log_user = CAST(:actor_user_id AS uuid),
                            log_time = CURRENT_TIMESTAMP
                        WHERE c_sb_id = :record_id AND c_pb_id = :pb_id
                        """
                    ),
                    {
                        "title": item["title"],
                        "description": item["description"],
                        "ordering": item["ordering"],
                        "data_direction": item["data_direction"],
                        "object_action_code": item["object_action_code"],
                        "source_destination_type": item["source_destination_type"],
                        "actor_code": item["actor_code"],
                        "class_code": item["class_code"],
                        "inc_ext": item["inc_ext"],
                        "inc_ext_usecase_id": item["inc_ext_usecase_id"],
                        "condition_type": item["condition_type"],
                        "condition": item["condition"],
                        "jump_code": item["jump_code"],
                        "layout_x": item["layout_x"],
                        "layout_y": item["layout_y"],
                        "actor_user_id": actor_user_id,
                        "record_id": record_id,
                        "pb_id": pb_id,
                    },
                )

            id_by_client[item["client_id"]] = record_id
            code_by_client[item["client_id"]] = record_code

        # Activate element types only after all SB identities and payloads exist.
        # This keeps immediate CHECK constraints valid while resolving self-references.
        for item in elements:
            target_id = item["jump_target_id"]
            true_jump_code = None
            if item["element_type"] == "DECISION_POINT":
                true_jump_code = item["true_jump_code"]
            elif item["element_type"] == "JUMP_CODE" and item["jump_target_client_id"]:
                target_id = id_by_client[str(item["jump_target_client_id"])]

            await self.session.execute(
                text(
                    """
                    UPDATE pulsar.t_cln_sprint_backlog
                    SET c_sb_element_type = :element_type,
                        c_sb_true_jump_code = :true_jump_code,
                        c_sb_jump_target_id = :jump_target_id,
                        c_sb_flow_edges = CAST(:flow_edges AS jsonb)
                    WHERE c_sb_id = :record_id AND c_pb_id = :pb_id
                    """
                ),
                {
                    "element_type": item["element_type"],
                    "true_jump_code": true_jump_code,
                    "jump_target_id": target_id,
                    "flow_edges": json.dumps([
                        {
                            "kind": edge["kind"],
                            "target_sb_id": id_by_client[edge["target_client_id"]],
                            "guard": edge["guard"],
                        }
                        for edge in item["flow_edges"]
                    ]),
                    "record_id": id_by_client[item["client_id"]],
                    "pb_id": pb_id,
                },
            )

        # Soft-remove elements omitted from the submitted diagram snapshot.
        removed_ids = set(existing) - submitted_ids
        for record_id in removed_ids:
            await self.session.execute(
                text(
                    """
                    UPDATE pulsar.t_cln_sprint_backlog
                    SET c_sb_element_type = NULL,
                        c_sb_data_direction = NULL,
                        c_sb_object_action_code = NULL,
                        c_sb_source_destination_type = NULL,
                        c_sb_actor_code = NULL,
                        c_sb_class_code = NULL,
                        c_sb_inc_ext = NULL,
                        c_sb_inc_ext_usecase_id = NULL,
                        c_sb_condition_type = NULL,
                        c_sb_condition = NULL,
                        c_sb_true_jump_code = NULL,
                        c_sb_jump_code = NULL,
                        c_sb_jump_target_id = NULL,
                        c_sb_flow_edges = '[]'::jsonb,
                        c_sb_is_active = FALSE,
                        c_sb_updated_at = CURRENT_TIMESTAMP,
                        log_user = CAST(:actor_user_id AS uuid),
                        log_time = CURRENT_TIMESTAMP
                    WHERE c_sb_id = :record_id AND c_pb_id = :pb_id
                    """
                ),
                {"record_id": record_id, "pb_id": pb_id, "actor_user_id": actor_user_id},
            )

        await self.session.flush()
        saved = await self.load_diagram(pb_id, diagram_sb_id)
        return saved
