-- ============================================================
-- PULSAR Permission Icon Metadata
-- Purpose: Store a unique Lucide icon identifier per permission.
-- Modified: 2026-12-30
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

ALTER TABLE pulsar.t_permission
    ADD COLUMN IF NOT EXISTS permission_icon TEXT NULL;

DO $permission_icon_constraint$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permission'::regclass
          AND conname = 't_permission_permission_icon_format_ck'
    ) THEN
        ALTER TABLE pulsar.t_permission
            ADD CONSTRAINT t_permission_permission_icon_format_ck
            CHECK (
                permission_icon IS NULL
                OR permission_icon ~ '^[a-z0-9]+(-[a-z0-9]+)*$'
            );
    END IF;
END;
$permission_icon_constraint$;

CREATE UNIQUE INDEX IF NOT EXISTS t_permission_permission_icon_uq
    ON pulsar.t_permission (LOWER(permission_icon))
    WHERE permission_icon IS NOT NULL;

COMMENT ON COLUMN pulsar.t_permission.permission_icon IS
    'Unique Lucide icon name in kebab-case, used to visually identify this permission in the interface.';

COMMIT;
