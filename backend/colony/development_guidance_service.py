# ===============================================
# File: Pulsar/backend/colony/development_guidance_service.py
#
# Description:
# Deterministic Colony rule and project-state evaluation
#
# Change Date: 2026-12-01 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from __future__ import annotations

from collections import defaultdict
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
    """Evaluate Colony Table 1 against persisted PB/SB state without AI inference."""

    ENGINE_VERSION = "1.0"
    SUPPORTED_RULE_ROWS = {1, 2}

    RULE_QUERY = """
        SELECT
            row_no,
            pbi_sbi,
            rp,
            backlog,
            final_state,
            start_state,
            action,
            inquiry,
            reaction,
            event
        FROM pulsar.table_1
        ORDER BY row_no
    """

    PB_QUERY = """
        SELECT
            c_pb_id,
            c_pb_code,
            c_pb_title,
            c_pb_type,
            c_pb_status,
            c_pb_owner_id,
            c_pb_assignee_id,
            c_pb_colony_backlog,
            c_pb_colony_inquiry,
            c_pb_colony_event,
            c_pb_colony_reaction,
            c_pb_is_active
        FROM pulsar.t_cln_product_backlog
        WHERE c_project_id = :project_id
        ORDER BY c_pb_id
    """

    SB_QUERY = """
        SELECT
            sb.c_sb_id,
            sb.c_sb_code,
            sb.c_sb_title,
            sb.c_sb_type,
            sb.c_sb_status,
            sb.c_pb_id,
            sb.c_sb_colony_backlog,
            sb.c_sb_colony_inquiry,
            sb.c_sb_colony_event,
            sb.c_sb_colony_reaction,
            sb.c_sb_is_active
        FROM pulsar.t_cln_sprint_backlog AS sb
        JOIN pulsar.t_cln_product_backlog AS pb
          ON pb.c_pb_id = sb.c_pb_id
        WHERE pb.c_project_id = :project_id
        ORDER BY sb.c_sb_id
    """

    def __init__(self, session: AsyncSession):
        self.session = session

    @staticmethod
    def _normalize(value: Any) -> str:
        return str(value or "").strip().casefold()

    @classmethod
    def _rule_key(cls, item: dict[str, Any], prefix: str = "") -> tuple[str, ...]:
        return tuple(
            cls._normalize(item.get(f"{prefix}{field}"))
            for field in ("backlog", "inquiry", "event", "reaction")
        )

    @classmethod
    def evaluate_snapshot(
        cls,
        rules: list[dict[str, Any]],
        product_backlog: list[dict[str, Any]],
        sprint_backlog: list[dict[str, Any]],
    ) -> dict[str, Any]:
        """Evaluate a supplied snapshot; kept pure for deterministic testing."""

        rules_by_key: dict[tuple[str, ...], dict[str, Any]] = {}
        rules_by_number: dict[int, dict[str, Any]] = {}

        for rule in rules:
            row_no = int(rule["row_no"])
            key = cls._rule_key(rule)
            if key in rules_by_key:
                raise ColonyDevelopmentGuidanceError(
                    f"Table 1 contains duplicate Colony mappings at row {row_no}.",
                    409,
                )
            rules_by_key[key] = rule
            rules_by_number[row_no] = rule

        matched: dict[int, list[dict[str, Any]]] = defaultdict(list)
        unmatched: list[dict[str, Any]] = []

        for backlog_code, records, prefix, id_field in (
            ("PB", product_backlog, "c_pb_colony_", "c_pb_id"),
            ("SB", sprint_backlog, "c_sb_colony_", "c_sb_id"),
        ):
            for record in records:
                key = cls._rule_key(record, prefix)
                rule = rules_by_key.get(key)
                if not rule or cls._normalize(rule.get("backlog")) != backlog_code.casefold():
                    unmatched.append({
                        "backlog": backlog_code,
                        "record_id": record.get(id_field),
                        "record_code": record.get("c_pb_code") or record.get("c_sb_code"),
                        "reason": "NO_EXACT_TABLE_1_MAPPING",
                    })
                    continue

                matched[int(rule["row_no"])].append({
                    "backlog": backlog_code,
                    "record_id": record.get(id_field),
                    "record_code": record.get("c_pb_code") or record.get("c_sb_code"),
                    "title": record.get("c_pb_title") or record.get("c_sb_title"),
                    "type": record.get("c_pb_type") or record.get("c_sb_type"),
                    "status": record.get("c_pb_status") or record.get("c_sb_status"),
                    "parent_pb_id": record.get("c_pb_id") if backlog_code == "SB" else None,
                    "is_active": record.get("c_pb_is_active") if backlog_code == "PB" else record.get("c_sb_is_active"),
                })

        row_one = rules_by_number.get(1)
        row_two = rules_by_number.get(2)

        if not row_one:
            raise ColonyDevelopmentGuidanceError(
                "Colony Table 1 row 1 (Inception) is missing.",
                409,
            )

        row_one_is_supported = (
            cls._normalize(row_one.get("backlog")) == "pb"
            and cls._normalize(row_one.get("event")) == "colony inception"
            and cls._normalize(row_one.get("reaction")) == "start"
        )
        if not row_one_is_supported:
            raise ColonyDevelopmentGuidanceError(
                "Colony Table 1 row 1 does not match the supported Inception rule.",
                409,
            )

        if not product_backlog and not sprint_backlog:
            options = [{
                "option_code": "RUN_COLONY_INCEPTION",
                "option_order": 1,
                "action_type": "DATABASE_FUNCTION",
                "function_name": "pulsar.fn_colony_inception",
                "project_id_required": True,
                "table_1_row_no": 1,
                "rule": row_one,
                "reason": "The project has no PB/SB records; Table 1 row 1 defines Inception.",
            }]
            evaluation_status = "INCEPTION_REQUIRED"
        elif len(matched.get(1, [])) == 0:
            options = []
            evaluation_status = "STATE_CONFLICT"
        elif len(matched.get(1, [])) > 1:
            options = []
            evaluation_status = "DUPLICATE_INCEPTION"
        elif row_two is None:
            options = []
            evaluation_status = "TABLE_1_INCOMPLETE"
        elif len(matched.get(2, [])) > 1:
            options = []
            evaluation_status = "DUPLICATE_PRIMARY_USECASE"
        elif len(matched.get(2, [])) == 1:
            options = []
            evaluation_status = "TRANSITION_RULE_SUPPORT_REQUIRED"
        else:
            row_two_is_supported = (
                cls._normalize(row_two.get("backlog")) == "pb"
                and cls._normalize(row_two.get("action")) == "insert"
                and cls._normalize(row_two.get("start_state")) == "null"
                and cls._normalize(row_two.get("reaction")) == "request"
                and cls._normalize(row_two.get("inquiry")) == "usecase"
                and cls._normalize(row_two.get("event")) == "deriving usecase"
                and cls._normalize(row_two.get("pbi_sbi")) == "primary usecase"
            )
            if not row_two_is_supported:
                options = []
                evaluation_status = "UNSUPPORTED_RULE_SEMANTICS"
            else:
                options = [{
                    "option_code": "CREATE_PRIMARY_USECASE",
                    "option_order": 1,
                    "action_type": "CREATE_BACKLOG_ITEM",
                    "target_backlog": "PB",
                    "target_type": row_two.get("pbi_sbi"),
                    "table_1_row_no": 2,
                    "rule": row_two,
                    "reason": "Inception exists and no PB record matches the exact Table 1 row 2 mapping.",
                    "requires_developer_selection": True,
                    "mutation_performed": False,
                }]
                evaluation_status = "DEVELOPMENT_OPTIONS_AVAILABLE"

        rule_state = []
        for row_no in sorted(rules_by_number):
            rule = rules_by_number[row_no]
            records = matched.get(row_no, [])
            rule_state.append({
                "row_no": row_no,
                "backlog": rule.get("backlog"),
                "work_product": rule.get("pbi_sbi"),
                "event": rule.get("event"),
                "reaction": rule.get("reaction"),
                "inquiry": rule.get("inquiry"),
                "matched_record_count": len(records),
                "matched_records": records,
                "evaluation": (
                    "MATCHED" if records
                    else "NOT_PRESENT"
                ),
                "transition_evaluated": row_no in cls.SUPPORTED_RULE_ROWS,
            })

        return {
            "engine": "COLONY_DETERMINISTIC_DEVELOPMENT_GUIDANCE",
            "engine_version": cls.ENGINE_VERSION,
            "evaluation_mode": "READ_ONLY",
            "evaluation_status": evaluation_status,
            "mutation_performed": False,
            "project_state": {
                "product_backlog_count": len(product_backlog),
                "sprint_backlog_count": len(sprint_backlog),
                "matched_rule_count": sum(bool(items) for items in matched.values()),
                "unmatched_record_count": len(unmatched),
                "rule_state": rule_state,
                "unmatched_records": unmatched,
            },
            "options": options,
            "limitations": [
                "Deterministic transition evaluation is currently implemented for Table 1 rows 1 and 2 only.",
                "Rows beyond the supported range are reported as observed state and are not promoted to development options.",
                "RP semantics and state transitions for later rows require explicit rule evaluators before they can become actionable.",
            ],
        }

    async def evaluate_project(self, project_id: int) -> dict[str, Any]:
        """Load authoritative project state and evaluate it against Table 1."""

        if type(project_id) is not int or project_id < 1:
            raise ColonyDevelopmentGuidanceError(
                "A valid project ID is required.",
                422,
            )

        project_result = await self.session.execute(
            text(
                """
                SELECT c_project_id
                FROM pulsar.t_cln_project
                WHERE c_project_id = :project_id
                LIMIT 1
                """
            ),
            {"project_id": project_id},
        )
        if project_result.scalar_one_or_none() is None:
            raise ColonyDevelopmentGuidanceError(
                f"Project {project_id} does not exist.",
                404,
            )

        rules_result = await self.session.execute(text(self.RULE_QUERY))
        pb_result = await self.session.execute(
            text(self.PB_QUERY),
            {"project_id": project_id},
        )
        sb_result = await self.session.execute(
            text(self.SB_QUERY),
            {"project_id": project_id},
        )

        result = self.evaluate_snapshot(
            rules=[dict(row) for row in rules_result.mappings().all()],
            product_backlog=[dict(row) for row in pb_result.mappings().all()],
            sprint_backlog=[dict(row) for row in sb_result.mappings().all()],
        )
        result["project_state"]["project_id"] = project_id
        result["evidence_sources"] = [
            "pulsar.table_1",
            "pulsar.t_cln_project",
            "pulsar.t_cln_product_backlog",
            "pulsar.t_cln_sprint_backlog",
        ]
        return result
