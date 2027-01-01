-- =============================================
-- Migration: Dynamic Component Field Configuration
-- Purpose:
--   Add explicit edit policy and default value source
--   to pulsar.components_config.
--
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- =============================================

BEGIN;

ALTER TABLE pulsar.components_config
    ADD COLUMN IF NOT EXISTS field_edit_policy text
        NOT NULL DEFAULT 'DEFAULT',
    ADD COLUMN IF NOT EXISTS default_value_source text
        NOT NULL DEFAULT 'NONE';

-- Preserve existing literal defaults.
UPDATE pulsar.components_config
SET default_value_source = CASE
    WHEN default_value IS NOT NULL THEN 'CONSTANT'
    ELSE 'NONE'
END
WHERE default_value_source = 'NONE';

ALTER TABLE pulsar.components_config
    DROP CONSTRAINT IF EXISTS ck_components_config_field_edit_policy,
    ADD CONSTRAINT ck_components_config_field_edit_policy
        CHECK (field_edit_policy IN (
            'DEFAULT',
            'FORCE_READONLY',
            'FORCE_EDITABLE'
        ));

ALTER TABLE pulsar.components_config
    DROP CONSTRAINT IF EXISTS ck_components_config_default_value_source,
    ADD CONSTRAINT ck_components_config_default_value_source
        CHECK (default_value_source IN (
            'NONE',
            'GRID',
            'SYSTEM',
            'CONSTANT'
        ));

ALTER TABLE pulsar.components_config
    DROP CONSTRAINT IF EXISTS ck_components_config_constant_default_required,
    ADD CONSTRAINT ck_components_config_constant_default_required
        CHECK (
            default_value_source <> 'CONSTANT'
            OR default_value IS NOT NULL
        );

COMMENT ON COLUMN pulsar.components_config.field_edit_policy IS
    'Field edit policy: DEFAULT, FORCE_READONLY, or FORCE_EDITABLE. Grid-scope protection has higher precedence.';

COMMENT ON COLUMN pulsar.components_config.default_value_source IS
    'Field initialization source: NONE, GRID, SYSTEM, or CONSTANT.';

COMMIT;
