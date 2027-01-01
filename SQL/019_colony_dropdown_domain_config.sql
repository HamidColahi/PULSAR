-- ============================================================
-- File: SQL/019_colony_dropdown_domain_config.sql
--
-- Description:
-- Register the approved DDLB Domains for Colony Product Backlog
-- and Sprint Backlog fields.
--
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 1. Register the six Colony Domain Configurations.
-- ------------------------------------------------------------
INSERT INTO pulsar.field_domain_config (
    schema_name,
    table_name,
    field_name,
    control_type,
    dddw_select_sql
)
VALUES
    ('pulsar', 't_cln_product_backlog', 'c_pb_type',     'DDLB', NULL),
    ('pulsar', 't_cln_product_backlog', 'c_pb_priority', 'DDLB', NULL),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status',   'DDLB', NULL),
    ('pulsar', 't_cln_sprint_backlog',  'c_sb_type',     'DDLB', NULL),
    ('pulsar', 't_cln_sprint_backlog',  'c_sb_priority', 'DDLB', NULL),
    ('pulsar', 't_cln_sprint_backlog',  'c_sb_status',   'DDLB', NULL)
ON CONFLICT (schema_name, table_name, field_name)
DO UPDATE
SET control_type = EXCLUDED.control_type,
    dddw_select_sql = EXCLUDED.dddw_select_sql;

-- ------------------------------------------------------------
-- 2. Register the approved Domain values.
--    The values are based on the confirmed Colony data model
--    and the user's approval.
-- ------------------------------------------------------------
INSERT INTO pulsar.field_domain_values (
    schema_name,
    table_name,
    field_name,
    domain_value,
    sort_order,
    requires_translation
)
VALUES
    -- Product Backlog Type
    ('pulsar', 't_cln_product_backlog', 'c_pb_type', 'ACTOR',          1, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_type', 'CLASS',          2, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_type', 'PRIMARY_USECASE',3, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_type', 'PRODUCT_BACKLOG',4, FALSE),

    -- Product Backlog Priority
    ('pulsar', 't_cln_product_backlog', 'c_pb_priority', 'LOW',      1, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_priority', 'MEDIUM',   2, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_priority', 'HIGH',     3, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_priority', 'CRITICAL', 4, FALSE),

    -- Product Backlog Status
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'BACKLOG',     1, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'READY',       2, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'IN_PROGRESS', 3, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'BLOCKED',     4, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'TESTING',     5, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'DONE',        6, FALSE),
    ('pulsar', 't_cln_product_backlog', 'c_pb_status', 'CANCELLED',   7, FALSE),

    -- Sprint Backlog Type
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_type', 'ACTIVITY_DIAGRAM',         1, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_type', 'ACTIVITY_DIAGRAM_ELEMENT', 2, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_type', 'SPRINT_BACKLOG',           3, FALSE),

    -- Sprint Backlog Priority
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_priority', 'LOW',    1, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_priority', 'MEDIUM', 2, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_priority', 'HIGH',   3, FALSE),

    -- Sprint Backlog Status
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_status', 'BACKLOG',    1, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_status', 'READY',      2, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_status', 'IN_PROGRESS',3, FALSE),
    ('pulsar', 't_cln_sprint_backlog', 'c_sb_status', 'COMPLETED',  4, FALSE)
ON CONFLICT (schema_name, table_name, field_name, domain_value)
DO UPDATE
SET sort_order = EXCLUDED.sort_order,
    requires_translation = EXCLUDED.requires_translation;

-- ------------------------------------------------------------
-- 3. Validate all six configurations and all 25 approved values.
-- ------------------------------------------------------------
DO $$
DECLARE
    v_config_count integer;
    v_value_count integer;
    v_missing_value_count integer;
BEGIN
    SELECT COUNT(*)
    INTO v_config_count
    FROM pulsar.field_domain_config
    WHERE schema_name = 'pulsar'
      AND (
            (table_name = 't_cln_product_backlog'
             AND field_name IN ('c_pb_type', 'c_pb_priority', 'c_pb_status'))
         OR (table_name = 't_cln_sprint_backlog'
             AND field_name IN ('c_sb_type', 'c_sb_priority', 'c_sb_status'))
      )
      AND control_type = 'DDLB';

    IF v_config_count <> 6 THEN
        RAISE EXCEPTION
            'Expected 6 Colony DDLB Domain Configurations; found %',
            v_config_count;
    END IF;

    SELECT COUNT(*)
    INTO v_value_count
    FROM pulsar.field_domain_values
    WHERE schema_name = 'pulsar'
      AND (
            (table_name = 't_cln_product_backlog'
             AND field_name IN ('c_pb_type', 'c_pb_priority', 'c_pb_status'))
         OR (table_name = 't_cln_sprint_backlog'
             AND field_name IN ('c_sb_type', 'c_sb_priority', 'c_sb_status'))
      );

    IF v_value_count <> 25 THEN
        RAISE EXCEPTION
            'Expected 25 Colony Domain values; found %',
            v_value_count;
    END IF;

    WITH expected(table_name, field_name, domain_value) AS (
        VALUES
            ('t_cln_product_backlog', 'c_pb_type', 'ACTOR'),
            ('t_cln_product_backlog', 'c_pb_type', 'CLASS'),
            ('t_cln_product_backlog', 'c_pb_type', 'PRIMARY_USECASE'),
            ('t_cln_product_backlog', 'c_pb_type', 'PRODUCT_BACKLOG'),
            ('t_cln_product_backlog', 'c_pb_priority', 'LOW'),
            ('t_cln_product_backlog', 'c_pb_priority', 'MEDIUM'),
            ('t_cln_product_backlog', 'c_pb_priority', 'HIGH'),
            ('t_cln_product_backlog', 'c_pb_priority', 'CRITICAL'),
            ('t_cln_product_backlog', 'c_pb_status', 'BACKLOG'),
            ('t_cln_product_backlog', 'c_pb_status', 'READY'),
            ('t_cln_product_backlog', 'c_pb_status', 'IN_PROGRESS'),
            ('t_cln_product_backlog', 'c_pb_status', 'BLOCKED'),
            ('t_cln_product_backlog', 'c_pb_status', 'TESTING'),
            ('t_cln_product_backlog', 'c_pb_status', 'DONE'),
            ('t_cln_product_backlog', 'c_pb_status', 'CANCELLED'),
            ('t_cln_sprint_backlog', 'c_sb_type', 'ACTIVITY_DIAGRAM'),
            ('t_cln_sprint_backlog', 'c_sb_type', 'ACTIVITY_DIAGRAM_ELEMENT'),
            ('t_cln_sprint_backlog', 'c_sb_type', 'SPRINT_BACKLOG'),
            ('t_cln_sprint_backlog', 'c_sb_priority', 'LOW'),
            ('t_cln_sprint_backlog', 'c_sb_priority', 'MEDIUM'),
            ('t_cln_sprint_backlog', 'c_sb_priority', 'HIGH'),
            ('t_cln_sprint_backlog', 'c_sb_status', 'BACKLOG'),
            ('t_cln_sprint_backlog', 'c_sb_status', 'READY'),
            ('t_cln_sprint_backlog', 'c_sb_status', 'IN_PROGRESS'),
            ('t_cln_sprint_backlog', 'c_sb_status', 'COMPLETED')
    )
    SELECT COUNT(*)
    INTO v_missing_value_count
    FROM expected e
    WHERE NOT EXISTS (
        SELECT 1
        FROM pulsar.field_domain_values fdv
        WHERE fdv.schema_name = 'pulsar'
          AND fdv.table_name = e.table_name
          AND fdv.field_name = e.field_name
          AND fdv.domain_value = e.domain_value
    );

    IF v_missing_value_count <> 0 THEN
        RAISE EXCEPTION
            'Colony Domain validation failed: % expected values are missing',
            v_missing_value_count;
    END IF;
END;
$$;

COMMIT;
