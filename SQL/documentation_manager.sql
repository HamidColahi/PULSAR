-- ===============================================
-- File: SQL/documentation_manager.sql
-- Description: Permission catalog for the Documentation Manager
-- Modified: 2026-12-05 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply using the deployment audit context required by PULSAR.
-- ===============================================

BEGIN;

DO $audit_context$
DECLARE
    v_actor UUID;
    v_ip TEXT;
BEGIN
    v_actor := NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID;
    v_ip := NULLIF(current_setting('pulsar.log_ip', TRUE), '');

    IF v_actor IS NULL OR NOT EXISTS (
        SELECT 1
        FROM pulsar.t_user
        WHERE c_user_id = v_actor
          AND c_user_active IS TRUE
    ) THEN
        RAISE EXCEPTION
            'Set pulsar.log_user to an active PULSAR user UUID before applying this migration.';
    END IF;

    IF v_ip IS NULL THEN
        RAISE EXCEPTION
            'Set pulsar.log_ip to the deployment client IP before applying this migration.';
    END IF;

    PERFORM v_ip::INET;
END;
$audit_context$;

INSERT INTO pulsar.t_permission
(
    permission_code,
    permission_title,
    page_key,
    scope_type,
    scope_key,
    permission_desc,
    created_by,
    created_at,
    is_active
)
VALUES
(
    'DOCUMENTATION.VIEW',
    'View PULSAR Documentation',
    NULL,
    'SYSTEM',
    NULL,
    'Allows an authenticated user to browse and read maintained PULSAR Markdown documentation.',
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    TRUE
),
(
    'DOCUMENTATION.EDIT',
    'Edit PULSAR Documentation',
    NULL,
    'SYSTEM',
    NULL,
    'Allows an authenticated user to modify existing Markdown documentation files inside the PULSAR docs directory.',
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    TRUE
)
ON CONFLICT (
    permission_code,
    scope_type,
    (COALESCE(scope_key, '')),
    (COALESCE(page_key, ''))
)
DO UPDATE SET
    permission_title = EXCLUDED.permission_title,
    permission_desc = EXCLUDED.permission_desc,
    is_active = TRUE;

COMMENT ON COLUMN pulsar.t_permission.permission_desc IS
    'Permission description; documentation permissions are restricted to the repository docs directory.';

COMMIT;

-- Important Learning Points:
-- 1. DOCUMENTATION.VIEW grants read access to the repository documentation.
-- 2. DOCUMENTATION.EDIT grants write access to existing Markdown files only.
-- 3. Editors implicitly receive read access through the Documentation API.
-- 4. File access is always constrained to the repository docs directory.
