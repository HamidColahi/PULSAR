-- ============================================================
-- File: SQL/018_domain_control_type_standardization.sql
--
-- Description:
-- Standardize dropdown control identifiers and bootstrap the
-- self-managed Domain for pulsar.field_domain_config.control_type.
--
-- Canonical identifiers:
--   DDLB - DropDown ListBox
--   DDDW - DropDown DataWindow
--
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 1. Normalize existing DDLB UI control identifiers.
--    All other control types remain unchanged.
-- ------------------------------------------------------------
UPDATE pulsar.components_config
SET control_type = 'DDLB'
WHERE UPPER(BTRIM(control_type)) IN ('DDLB', 'DDLISTBOX')
  AND control_type IS DISTINCT FROM 'DDLB';

-- ------------------------------------------------------------
-- 2. Ensure the control_type field of field_domain_config is
--    itself configured as a DDLB field in component metadata.
-- ------------------------------------------------------------
UPDATE pulsar.components_config cc
SET control_type = 'DDLB'
FROM pulsar.components_base cb
WHERE cb.component_name = cc.component_name
  AND cb.schm_name = 'pulsar'
  AND cb.tbl_name = 'field_domain_config'
  AND cc.field_name = 'control_type'
  AND cc.control_type IS DISTINCT FROM 'DDLB';

-- ------------------------------------------------------------
-- 3. Register the self-domain for field_domain_config.control_type.
-- ------------------------------------------------------------
INSERT INTO pulsar.field_domain_config (
    schema_name,
    table_name,
    field_name,
    control_type,
    dddw_select_sql
)
VALUES (
    'pulsar',
    'field_domain_config',
    'control_type',
    'DDLB',
    NULL
)
ON CONFLICT (schema_name, table_name, field_name)
DO UPDATE
SET control_type = 'DDLB',
    dddw_select_sql = NULL;

-- ------------------------------------------------------------
-- 4. Seed canonical Domain values. Values are intentionally
--    stored as data, not hard-coded in frontend components.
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
    ('pulsar', 'field_domain_config', 'control_type', 'DDLB', 1, FALSE),
    ('pulsar', 'field_domain_config', 'control_type', 'DDDW', 2, FALSE)
ON CONFLICT (schema_name, table_name, field_name, domain_value)
DO UPDATE
SET sort_order = EXCLUDED.sort_order,
    requires_translation = EXCLUDED.requires_translation;

-- ------------------------------------------------------------
-- 5. Validate the resulting configuration.
-- ------------------------------------------------------------
DO $$
DECLARE
    v_config_count integer;
    v_value_count integer;
    v_noncanonical_count integer;
BEGIN
    SELECT COUNT(*)
    INTO v_config_count
    FROM pulsar.field_domain_config
    WHERE schema_name = 'pulsar'
      AND table_name = 'field_domain_config'
      AND field_name = 'control_type'
      AND control_type = 'DDLB';

    SELECT COUNT(*)
    INTO v_value_count
    FROM pulsar.field_domain_values
    WHERE schema_name = 'pulsar'
      AND table_name = 'field_domain_config'
      AND field_name = 'control_type'
      AND domain_value IN ('DDLB', 'DDDW');

    SELECT COUNT(*)
    INTO v_noncanonical_count
    FROM pulsar.components_config
    WHERE UPPER(BTRIM(control_type)) = 'DDLISTBOX'
       OR (UPPER(BTRIM(control_type)) = 'DDLB' AND control_type IS DISTINCT FROM 'DDLB');

    IF v_config_count <> 1 THEN
        RAISE EXCEPTION
            'Expected exactly one DDLB self-domain configuration; found %',
            v_config_count;
    END IF;

    IF v_value_count <> 2 THEN
        RAISE EXCEPTION
            'Expected exactly two canonical self-domain values; found %',
            v_value_count;
    END IF;

    IF v_noncanonical_count <> 0 THEN
        RAISE EXCEPTION
            'Found % non-canonical dropdown UI control identifiers',
            v_noncanonical_count;
    END IF;
END;
$$;

COMMIT;
