-- ============================================================
-- PULSAR Permission Catalog and Grant Scope Redesign
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply once after SQL/001_report_generator_security.sql. On a fresh install,
-- run the updated Grid, Function Onboarding, and Colony permission seed scripts after this migration.
-- On an existing installation, seed rows already present are migrated too.
-- Existing global grants are migrated as explicitly confirmed because
-- their former SYSTEM scope was an explicit administrative decision.
-- Existing subsystem grants are expanded to their matching page grants.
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
        RAISE EXCEPTION
            'Set pulsar.log_user to an active PULSAR user UUID before applying this migration.';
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
        RAISE EXCEPTION
            'Set pulsar.log_ip to the deployment client IP before applying this migration.';
    END IF;

    PERFORM v_ip_text::INET;
    PERFORM set_config('pulsar.log_user', v_actor::TEXT, TRUE);
    PERFORM set_config('pulsar.log_ip', v_ip_text, TRUE);
END;
$audit_context$;

LOCK TABLE pulsar.t_permission IN ACCESS EXCLUSIVE MODE;
LOCK TABLE pulsar.t_permit_usracc IN ACCESS EXCLUSIVE MODE;

CREATE TEMP TABLE _pulsar_permission_legacy_scope ON COMMIT DROP AS
SELECT
    permission_id,
    permission_code,
    scope_type,
    scope_key,
    page_key,
    subsystem_key,
    is_active
FROM pulsar.t_permission;

CREATE TEMP TABLE _pulsar_grant_legacy_snapshot ON COMMIT DROP AS
SELECT *
FROM pulsar.t_permit_usracc;

ALTER TABLE pulsar.t_permit_usracc
    ADD COLUMN IF NOT EXISTS page_key TEXT NULL,
    ADD COLUMN IF NOT EXISTS global_confirmed BOOLEAN NOT NULL DEFAULT FALSE;

-- Preserve the exact page scope of legacy PAGE grants.
UPDATE pulsar.t_permit_usracc grant_row
SET
    page_key = permission_scope.page_key,
    global_confirmed = FALSE
FROM _pulsar_permission_legacy_scope permission_scope
WHERE grant_row.permission_id = permission_scope.permission_id
  AND permission_scope.scope_type = 'PAGE';

-- Legacy SYSTEM grants explicitly represented global authority.
UPDATE pulsar.t_permit_usracc grant_row
SET
    page_key = NULL,
    global_confirmed = TRUE
FROM _pulsar_permission_legacy_scope permission_scope
WHERE grant_row.permission_id = permission_scope.permission_id
  AND permission_scope.scope_type = 'SYSTEM';

-- Expand each legacy SUBSYSTEM grant into one grant per matching page.
CREATE TEMP TABLE _pulsar_subsystem_grant_pages ON COMMIT DROP AS
SELECT
    grant_row.permit_id,
    page_definition.page_key,
    ROW_NUMBER() OVER (
        PARTITION BY grant_row.permit_id
        ORDER BY page_definition.page_key
    ) AS page_number
FROM _pulsar_grant_legacy_snapshot grant_row
INNER JOIN _pulsar_permission_legacy_scope subsystem_definition
    ON subsystem_definition.permission_id = grant_row.permission_id
   AND subsystem_definition.scope_type = 'SUBSYSTEM'
INNER JOIN _pulsar_permission_legacy_scope page_definition
    ON page_definition.permission_code = subsystem_definition.permission_code
   AND page_definition.scope_type = 'PAGE'
   AND page_definition.page_key IS NOT NULL
   AND page_definition.subsystem_key = COALESCE(
       subsystem_definition.subsystem_key,
       subsystem_definition.scope_key
   );

DO $subsystem_validation$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM _pulsar_grant_legacy_snapshot grant_row
        INNER JOIN _pulsar_permission_legacy_scope permission_scope
            ON permission_scope.permission_id = grant_row.permission_id
        WHERE permission_scope.scope_type = 'SUBSYSTEM'
          AND NOT EXISTS (
              SELECT 1
              FROM _pulsar_subsystem_grant_pages expanded
              WHERE expanded.permit_id = grant_row.permit_id
          )
    ) THEN
        RAISE EXCEPTION
            'A legacy SUBSYSTEM permission grant has no matching PAGE definitions. Resolve the subsystem mapping before applying this migration.';
    END IF;
END;
$subsystem_validation$;

UPDATE pulsar.t_permit_usracc grant_row
SET
    page_key = expanded.page_key,
    global_confirmed = FALSE
FROM _pulsar_subsystem_grant_pages expanded
WHERE expanded.permit_id = grant_row.permit_id
  AND expanded.page_number = 1;

INSERT INTO pulsar.t_permit_usracc
(
    c_user_id,
    permission_id,
    permission_code,
    valid_from,
    valid_until,
    is_active,
    granted_by,
    granted_at,
    revoked_by,
    revoked_at,
    grant_reason,
    page_key,
    global_confirmed
)
SELECT
    snapshot.c_user_id,
    snapshot.permission_id,
    snapshot.permission_code,
    snapshot.valid_from,
    snapshot.valid_until,
    snapshot.is_active,
    snapshot.granted_by,
    snapshot.granted_at,
    snapshot.revoked_by,
    snapshot.revoked_at,
    snapshot.grant_reason,
    expanded.page_key,
    FALSE
FROM _pulsar_grant_legacy_snapshot snapshot
INNER JOIN _pulsar_subsystem_grant_pages expanded
    ON expanded.permit_id = snapshot.permit_id
WHERE expanded.page_number > 1;

-- Every grant must reference a known dynamic page unless it is explicitly global.
ALTER TABLE pulsar.t_permit_usracc
    ADD CONSTRAINT t_permit_usracc_page_fk
    FOREIGN KEY (page_key)
    REFERENCES pulsar.dynamic_page(page_key)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

ALTER TABLE pulsar.t_permit_usracc
    ADD CONSTRAINT t_permit_usracc_global_confirmation_ck
    CHECK (
        (page_key IS NULL AND global_confirmed IS TRUE)
        OR
        (page_key IS NOT NULL AND global_confirmed IS FALSE)
    );

-- Remove the old composite catalog foreign key before consolidating definitions.
DO $drop_legacy_permission_fk$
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
$drop_legacy_permission_fk$;

-- Consolidate duplicate definitions by permission_code.
WITH ranked AS (
    SELECT
        permission_id,
        permission_code,
        ROW_NUMBER() OVER (
            PARTITION BY permission_code
            ORDER BY permission_id
        ) AS row_number,
        BOOL_OR(is_active) OVER (PARTITION BY permission_code) AS any_active
    FROM pulsar.t_permission
)
UPDATE pulsar.t_permission permission_row
SET
    is_active = ranked.any_active,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP
FROM ranked
WHERE ranked.permission_id = permission_row.permission_id
  AND ranked.row_number = 1;

WITH ranked AS (
    SELECT
        permission_id,
        ROW_NUMBER() OVER (
            PARTITION BY permission_code
            ORDER BY permission_id
        ) AS row_number
    FROM pulsar.t_permission
)
DELETE FROM pulsar.t_permission permission_row
USING ranked
WHERE ranked.permission_id = permission_row.permission_id
  AND ranked.row_number > 1;

-- Report page enablement is governed by t_report_page_config, not catalog activation.
UPDATE pulsar.t_permission
SET
    is_active = TRUE,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP
WHERE permission_code IN (
    'REPORT.PUBLIC.PUBLISH',
    'REPORT.DESIGN.DELETE',
    'REPORT.FILTER.ADVANCED',
    'REPORT.FILTER.SQL'
);

DROP INDEX IF EXISTS pulsar.t_permission_code_scope_uq;
DROP INDEX IF EXISTS pulsar.t_permission_page_idx;

ALTER TABLE pulsar.t_permission
    DROP CONSTRAINT IF EXISTS t_permission_scope_type_ck,
    DROP CONSTRAINT IF EXISTS t_permission_scope_ck,
    DROP CONSTRAINT IF EXISTS t_permission_page_fk,
    DROP CONSTRAINT IF EXISTS t_permission_id_code_uq;

ALTER TABLE pulsar.t_permission
    DROP COLUMN IF EXISTS page_key,
    DROP COLUMN IF EXISTS scope_type,
    DROP COLUMN IF EXISTS scope_key,
    DROP COLUMN IF EXISTS subsystem_key;

ALTER TABLE pulsar.t_permission
    ADD CONSTRAINT t_permission_permission_code_uq UNIQUE (permission_code);

ALTER TABLE pulsar.t_permit_usracc
    DROP COLUMN IF EXISTS permission_id;

ALTER TABLE pulsar.t_permit_usracc
    ADD CONSTRAINT t_permit_usracc_permission_code_fk
    FOREIGN KEY (permission_code)
    REFERENCES pulsar.t_permission(permission_code)
    ON UPDATE CASCADE
    ON DELETE RESTRICT;

DROP INDEX IF EXISTS pulsar.t_permit_usracc_effective_idx;

CREATE INDEX IF NOT EXISTS t_permit_usracc_effective_idx
    ON pulsar.t_permit_usracc
    (c_user_id, permission_code, page_key, valid_from, valid_until)
    WHERE is_active IS TRUE;

CREATE INDEX IF NOT EXISTS t_permit_usracc_grantor_idx
    ON pulsar.t_permit_usracc(granted_by, granted_at DESC);

CREATE INDEX IF NOT EXISTS t_permit_usracc_page_scope_idx
    ON pulsar.t_permit_usracc(c_user_id, page_key, permission_code)
    WHERE is_active IS TRUE;

COMMENT ON TABLE pulsar.t_permission IS
    'Unique central catalog of permission definitions. Each permission_code is defined exactly once; assignment scope is stored in t_permit_usracc.';

COMMENT ON COLUMN pulsar.t_permission.permission_code IS
    'Unique stable permission identifier referenced by user permission grants.';

COMMENT ON TABLE pulsar.t_permit_usracc IS
    'Auditable user permission assignments. page_key NULL means global scope and requires explicit global_confirmed=true.';

COMMENT ON COLUMN pulsar.t_permit_usracc.page_key IS
    'Optional dynamic page scope. NULL means the permission applies globally and requires global_confirmed=true.';

COMMENT ON COLUMN pulsar.t_permit_usracc.global_confirmed IS
    'Explicit second confirmation required for global permission grants. The database rejects global grants unless this value is TRUE.';

-- Ensure report permission definitions exist independently of page assignments.
INSERT INTO pulsar.t_permission
(
    permission_code,
    permission_title,
    permission_desc,
    is_active,
    created_by,
    created_at
)
VALUES
(
    'REPORT.PUBLIC.PUBLISH',
    'Publish public reports',
    'Publish reports as public where the Report Generator configuration permits it.',
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
),
(
    'REPORT.DESIGN.DELETE',
    'Delete users reports',
    'Delete reports created by other users within the granted page scope.',
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
),
(
    'REPORT.FILTER.ADVANCED',
    'Use advanced report filters',
    'Use nested AND/OR groups and advanced filter logic within the granted page scope.',
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
),
(
    'REPORT.FILTER.SQL',
    'Use SQL report filters',
    'Write restricted WHERE predicates using searchable fields of the current Grid within the granted page scope.',
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
)
ON CONFLICT (permission_code)
DO UPDATE SET
    is_active = TRUE,
    permission_title = EXCLUDED.permission_title,
    permission_desc = EXCLUDED.permission_desc,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP;

INSERT INTO pulsar.translation_dictionary
(
    item_code,
    language_code,
    translated_text,
    context_type,
    owner_column_table,
    form_name
)
VALUES
('security.globalScope', 'en', 'All pages (GLOBAL)', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.globalScope', 'fa', 'تمام صفحات (سراسری)', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.pageScope', 'en', 'Selected page', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.pageScope', 'fa', 'صفحه انتخاب‌شده', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.selectPage', 'en', 'Select a page', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.selectPage', 'fa', 'انتخاب صفحه', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.confirmGlobal', 'en', 'I explicitly confirm that this permission will apply to ALL pages.', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.confirmGlobal', 'fa', 'تأیید می‌کنم که این مجوز در تمام صفحات سامانه معتبر خواهد بود.', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.globalConfirmRequired', 'en', 'Global scope requires explicit confirmation.', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.globalConfirmRequired', 'fa', 'برای اعطای مجوز سراسری، تأیید صریح الزامی است.', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.globalConfirmPrompt', 'en', 'You are granting this permission across ALL pages. Continue only if this global access is intentional.', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.globalConfirmPrompt', 'fa', 'این مجوز به تمام صفحات اعطا می‌شود. فقط در صورت اطمینان از نیاز به دسترسی سراسری ادامه دهید.', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.grantScope', 'en', 'Grant scope', 'permission_manager', 't_permit_usracc', 'permission_manager'),
('security.grantScope', 'fa', 'دامنه اعطای مجوز', 'permission_manager', 't_permit_usracc', 'permission_manager')
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;


DO $permission_model_verification$
BEGIN
    IF EXISTS (
        SELECT permission_code
        FROM pulsar.t_permission
        GROUP BY permission_code
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'Permission catalog still contains duplicate permission_code values.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pulsar.t_permit_usracc
        WHERE (page_key IS NULL AND global_confirmed IS NOT TRUE)
           OR (page_key IS NOT NULL AND global_confirmed IS NOT FALSE)
    ) THEN
        RAISE EXCEPTION 'Permission grants contain an invalid global confirmation state.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'pulsar'
          AND table_name = 't_permit_usracc'
          AND column_name = 'permission_id'
    ) THEN
        RAISE EXCEPTION 'Legacy permission_id remains in t_permit_usracc.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'pulsar'
          AND table_name = 't_permission'
          AND column_name IN ('page_key', 'scope_type', 'scope_key', 'subsystem_key')
    ) THEN
        RAISE EXCEPTION 'Legacy assignment-scope columns remain in t_permission.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permit_usracc'::regclass
          AND conname = 't_permit_usracc_page_fk'
          AND contype = 'f'
          AND confrelid = 'pulsar.dynamic_page'::regclass
    ) THEN
        RAISE EXCEPTION 'The dynamic_page foreign key is missing from t_permit_usracc.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permit_usracc'::regclass
          AND conname = 't_permit_usracc_permission_code_fk'
          AND contype = 'f'
          AND confrelid = 'pulsar.t_permission'::regclass
    ) THEN
        RAISE EXCEPTION 'The permission_code foreign key is missing from t_permit_usracc.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permission'::regclass
          AND conname = 't_permission_permission_code_uq'
          AND contype = 'u'
    ) THEN
        RAISE EXCEPTION 'The unique permission_code constraint is missing from t_permission.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'pulsar.t_permit_usracc'::regclass
          AND conname = 't_permit_usracc_global_confirmation_ck'
          AND contype = 'c'
    ) THEN
        RAISE EXCEPTION 'The global confirmation check is missing from t_permit_usracc.';
    END IF;
END;
$permission_model_verification$;

COMMIT;
