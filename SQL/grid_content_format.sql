-- =============================================
-- File: SQL/grid_content_format.sql
-- Description: Add per-component-field content format metadata.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- =============================================

BEGIN;

ALTER TABLE pulsar.components_config
    ADD COLUMN IF NOT EXISTS content_format TEXT
    NOT NULL DEFAULT 'TEXT';

UPDATE pulsar.components_config
SET content_format = UPPER(COALESCE(NULLIF(BTRIM(content_format), ''), 'TEXT'))
WHERE content_format IS DISTINCT FROM
      UPPER(COALESCE(NULLIF(BTRIM(content_format), ''), 'TEXT'));

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'components_config_content_format_check'
          AND conrelid = 'pulsar.components_config'::regclass
    ) THEN
        ALTER TABLE pulsar.components_config
            ADD CONSTRAINT components_config_content_format_check
            CHECK (content_format IN ('TEXT', 'MARKDOWN'));
    END IF;
END;
$$;

COMMENT ON COLUMN pulsar.components_config.content_format IS
    'Presentation format for the component field value; supported values are TEXT and MARKDOWN.';

COMMIT;
