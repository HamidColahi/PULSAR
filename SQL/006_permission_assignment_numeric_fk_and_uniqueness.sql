-- ============================================================
-- PULSAR Permission Assignment Relational-Key and Uniqueness Migration
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply after SQL/005_administration_workspace_permissions.sql.
-- Converts user grants to the catalog's numeric primary key and prevents
-- duplicate active assignments within the same GLOBAL or PAGE scope.
-- Existing grant history is retained; duplicate active rows are revoked
-- with the deployment actor recorded in the audit columns.
-- ============================================================

BEGIN;

DO $audit_context$
DECLARE
    v_actor_text TEXT;
    v_actor UUID;
    v_ip_text TEXT;
BEGIN
    v_actor_text := NULLIF(current_setting('pulsar.log_user', TRUE), '');
    IF v_actor_text IS NULL THEN
        RAISE EXCEPTION 'Set pulsar.log_user to an active PULSAR user UUID before applying this migration.';
    END IF;

    v_actor := v_actor_text::UUID;
    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.t_user
        WHERE c_user_id = v_actor
          AND c_user_active IS TRUE
    ) THEN
        RAISE EXCEPTION 'The migration audit actor does not exist or is inactive.';
    END IF;

    v_ip_text := NULLIF(current_setting('pulsar.log_ip', TRUE), '');
    IF v_ip_text IS NULL THEN
        RAISE EXCEPTION 'Set pulsar.log_ip to the deployment client IP before applying this migration.';
    END IF;

    PERFORM v_ip_text::INET;
    PERFORM set_config('pulsar.log_user', v_actor::TEXT, TRUE);
    PERFORM set_config('pulsar.log_ip', v_ip_text, TRUE);
END;
$audit_context$;

LOCK TABLE pulsar.t_permission IN ACCESS EXCLUSIVE MODE;
LOCK TABLE pulsar.t_permit_usracc IN ACCESS EXCLUSIVE MODE;

-- Add the numeric catalog key and backfill it without changing grant history.
ALTER TABLE pulsar.t_permit_usracc
    ADD COLUMN IF NOT EXISTS permission_id BIGINT;

UPDATE pulsar.t_permit_usracc grant_row
SET permission_id = permission_row.permission_id
FROM pulsar.t_permission permission_row
WHERE permission_row.permission_code = grant_row.permission_code
  AND grant_row.permission_id IS NULL;

DO $permission_reference_validation$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pulsar.t_permit_usracc
        WHERE permission_id IS NULL
    ) OR EXISTS (
        SELECT 1
        FROM pulsar.t_permit_usracc grant_row
        INNER JOIN pulsar.t_permission permission_row
            ON permission_row.permission_code = grant_row.permission_code
        WHERE grant_row.permission_id <> permission_row.permission_id
    ) THEN
        RAISE EXCEPTION 'At least one permission grant cannot be mapped consistently to pulsar.t_permission.permission_id.';
    END IF;
END;
$permission_reference_validation$;

-- Resolve existing duplicate active assignments deterministically while
-- preserving every row as auditable history.
WITH ranked_active_grants AS (
    SELECT
        permit_id,
        ROW_NUMBER() OVER (
            PARTITION BY c_user_id, permission_id, page_key
            ORDER BY
                (
                    valid_from <= CURRENT_TIMESTAMP
                    AND (valid_until IS NULL OR CURRENT_TIMESTAMP < valid_until)
                ) DESC,
                granted_at DESC,
                permit_id DESC
        ) AS duplicate_rank
    FROM pulsar.t_permit_usracc
    WHERE is_active IS TRUE
)
UPDATE pulsar.t_permit_usracc grant_row
SET
    is_active = FALSE,
    revoked_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    revoked_at = CURRENT_TIMESTAMP,
    grant_reason = CONCAT_WS(
        E'\n',
        NULLIF(grant_row.grant_reason, ''),
        'Migration 006: duplicate active assignment superseded; original record retained for audit history.'
    )
FROM ranked_active_grants ranked
WHERE ranked.permit_id = grant_row.permit_id
  AND ranked.duplicate_rank > 1;

-- Remove all catalog foreign keys and indexes that depend on permission_code.
DO $drop_permission_code_fk$
DECLARE
    constraint_row RECORD;
BEGIN
    FOR constraint_row IN
        SELECT conname
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permit_usracc'::regclass
          AND contype = 'f'
          AND confrelid = 'pulsar.t_permission'::regclass
    LOOP
        EXECUTE FORMAT(
            'ALTER TABLE pulsar.t_permit_usracc DROP CONSTRAINT %I',
            constraint_row.conname
        );
    END LOOP;
END;
$drop_permission_code_fk$;

DROP INDEX IF EXISTS pulsar.t_permit_usracc_effective_idx;
DROP INDEX IF EXISTS pulsar.t_permit_usracc_page_scope_idx;

ALTER TABLE pulsar.t_permit_usracc
    ALTER COLUMN permission_id SET NOT NULL,
    ADD CONSTRAINT t_permit_usracc_permission_id_fk
        FOREIGN KEY (permission_id)
        REFERENCES pulsar.t_permission(permission_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT;

ALTER TABLE pulsar.t_permit_usracc
    DROP COLUMN permission_code;

-- A user may hold the same permission on different pages. GLOBAL and each
-- PAGE scope are independently unique among active assignment records.
CREATE UNIQUE INDEX uq_permit_usracc_global
    ON pulsar.t_permit_usracc (c_user_id, permission_id)
    WHERE is_active IS TRUE
      AND page_key IS NULL;

CREATE UNIQUE INDEX uq_permit_usracc_page
    ON pulsar.t_permit_usracc (c_user_id, permission_id, page_key)
    WHERE is_active IS TRUE
      AND page_key IS NOT NULL;

CREATE INDEX t_permit_usracc_effective_idx
    ON pulsar.t_permit_usracc
       (c_user_id, permission_id, page_key, valid_from, valid_until)
    WHERE is_active IS TRUE;

CREATE INDEX t_permit_usracc_page_scope_idx
    ON pulsar.t_permit_usracc
       (c_user_id, page_key, permission_id)
    WHERE is_active IS TRUE;

COMMENT ON COLUMN pulsar.t_permission.permission_code IS
    'Unique stable business identifier for API, metadata, and integration use. User grants reference permission_id.';

COMMENT ON COLUMN pulsar.t_permit_usracc.permission_id IS
    'Foreign key to the numeric primary key of pulsar.t_permission.';

COMMENT ON INDEX pulsar.uq_permit_usracc_global IS
    'Prevents duplicate active GLOBAL grants for the same user and permission.';

COMMENT ON INDEX pulsar.uq_permit_usracc_page IS
    'Prevents duplicate active PAGE grants for the same user, permission, and page while allowing the same permission on different pages.';

DO $permission_model_verification$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'pulsar'
          AND table_name = 't_permit_usracc'
          AND column_name = 'permission_code'
    ) THEN
        RAISE EXCEPTION 'permission_code must not remain in t_permit_usracc.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permit_usracc'::regclass
          AND conname = 't_permit_usracc_permission_id_fk'
          AND contype = 'f'
          AND confrelid = 'pulsar.t_permission'::regclass
    ) THEN
        RAISE EXCEPTION 'The permission_id foreign key is missing.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_indexes
        WHERE schemaname = 'pulsar'
          AND indexname = 'uq_permit_usracc_global'
    ) OR NOT EXISTS (
        SELECT 1
        FROM pg_indexes
        WHERE schemaname = 'pulsar'
          AND indexname = 'uq_permit_usracc_page'
    ) THEN
        RAISE EXCEPTION 'The scoped unique assignment indexes are missing.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pulsar.t_permit_usracc
        WHERE is_active IS TRUE
        GROUP BY c_user_id, permission_id, page_key
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Duplicate active permission assignments remain after migration.';
    END IF;
END;
$permission_model_verification$;

COMMIT;
