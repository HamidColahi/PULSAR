# ============================================================
# File: backend/template/service.py
# Description: Data access for the coded Template Workbench page
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# Last Modified: 2026-12-12 (Asia/Baku)
# ============================================================
import json
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


async def list_templates(session: AsyncSession, *, search: str = "", template_type: str | None = None, template_id: int | None = None):
    result = await session.execute(text("""
        SELECT c_template_id AS template_id, c_template_code AS template_code,
               c_template_name AS template_name, c_template_type AS template_type,
               c_description AS description, c_template_body AS template_body,
               c_parameters AS parameters, c_is_active AS is_active,
               c_created_at AS created_at, c_updated_at AS updated_at
        FROM pulsar.t_template
        WHERE c_state = 'active'
          AND (CAST(:template_id AS bigint) IS NULL
               OR c_template_id = CAST(:template_id AS bigint))
          AND (CAST(:template_type AS varchar(80)) IS NULL
               OR c_template_type = CAST(:template_type AS varchar(80)))
          AND (CAST(:search AS text) = ''
               OR c_template_code ILIKE CAST(:pattern AS text)
               OR c_template_name ILIKE CAST(:pattern AS text)
               OR COALESCE(c_description, '') ILIKE CAST(:pattern AS text))
        ORDER BY c_template_name, c_template_id
        LIMIT 250
    """), {"template_id": template_id, "template_type": template_type,
            "search": search, "pattern": f"%{search}%"})
    return [dict(row) for row in result.mappings().all()]


async def create_template(session: AsyncSession, values: dict, user_id):
    result = await session.execute(text("""
        INSERT INTO pulsar.t_template
            (c_template_code, c_template_name, c_template_type, c_description,
             c_template_body, c_parameters, c_is_active, c_created_by, c_updated_by)
        VALUES (:template_code, :template_name, :template_type, :description,
                :template_body, CAST(:parameters AS jsonb), :is_active, :user_id, :user_id)
        RETURNING c_template_id
    """), {**values, "user_id": user_id})
    await session.commit()
    return result.scalar_one()


async def update_template(session: AsyncSession, template_id: int, values: dict, user_id):
    columns = {"template_name": "c_template_name", "template_type": "c_template_type",
               "description": "c_description", "template_body": "c_template_body",
               "parameters": "c_parameters", "is_active": "c_is_active"}
    assignments, params = [], {"template_id": template_id, "user_id": user_id}
    for key, value in values.items():
        column = columns.get(key)
        if column is None:
            continue
        if key == "parameters":
            assignments.append(f"{column} = CAST(:{key} AS jsonb)")
            params[key] = json.dumps(value)
        else:
            assignments.append(f"{column} = :{key}")
            params[key] = value
    if not assignments:
        return False
    assignments.extend(["c_updated_at = CURRENT_TIMESTAMP", "c_updated_by = :user_id"])
    result = await session.execute(text(f"""
        UPDATE pulsar.t_template SET {', '.join(assignments)}
        WHERE c_template_id = :template_id AND c_state = 'active'
        RETURNING c_template_id
    """), params)
    await session.commit()
    return result.scalar_one_or_none() is not None


async def deactivate_template(session: AsyncSession, template_id: int, user_id):
    result = await session.execute(text("""
        UPDATE pulsar.t_template
        SET c_state = 'inactive', c_updated_at = CURRENT_TIMESTAMP, c_updated_by = :user_id
        WHERE c_template_id = :template_id AND c_state = 'active'
        RETURNING c_template_id
    """), {"template_id": template_id, "user_id": user_id})
    await session.commit()
    return result.scalar_one_or_none() is not None
