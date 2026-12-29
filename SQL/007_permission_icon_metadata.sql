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

-- Assign semantic icons to known permission definitions.
UPDATE pulsar.t_permission
SET permission_icon = CASE permission_code
    WHEN 'SECURITY.PERMISSION.GRANT' THEN 'shield-check'
    WHEN 'SECURITY.PERMISSION.MANAGE' THEN 'shield'
    WHEN 'PAGE.SUPERVISOR' THEN 'layout-dashboard'
    WHEN 'REPORT.PUBLIC.PUBLISH' THEN 'globe'
    WHEN 'REPORT.DESIGN.DELETE' THEN 'file-x'
    WHEN 'REPORT.FILTER.ADVANCED' THEN 'list-filter'
    WHEN 'REPORT.FILTER.SQL' THEN 'database'
    WHEN 'GRID.BULK_DELETE' THEN 'rows-3'
    WHEN 'FUNCTION.ONBOARDING.MANAGE' THEN 'workflow'
    WHEN 'COLONY.GUIDANCE.VIEW' THEN 'compass'
    WHEN 'DOCUMENTATION.EDIT' THEN 'file-pen-line'
    WHEN 'DOCUMENTATION.VIEW' THEN 'book-open'
    WHEN 'GRID.PERSONALIZATION.ANALYTICS' THEN 'chart-no-axes-combined'
    WHEN 'GRID.PERSONALIZATION.SAVE' THEN 'save'
    WHEN 'SOURCE_TRACE.VIEW' THEN 'route'
    WHEN 'SUPPORT.INBOX.VIEW' THEN 'inbox'
    WHEN 'RENDERER.ACCESS.MANAGE' THEN 'monitor-cog'
    WHEN 'EXTERNAL_COMPONENT.MANAGE' THEN 'puzzle'
    WHEN 'GRID.PERSONALIZATION.MANAGE_SHARED' THEN 'panels-top-left'
    ELSE permission_icon
END
WHERE permission_icon IS NULL
  AND permission_code IN (
      'SECURITY.PERMISSION.GRANT',
      'SECURITY.PERMISSION.MANAGE',
      'PAGE.SUPERVISOR',
      'REPORT.PUBLIC.PUBLISH',
      'REPORT.DESIGN.DELETE',
      'REPORT.FILTER.ADVANCED',
      'REPORT.FILTER.SQL',
      'GRID.BULK_DELETE',
      'FUNCTION.ONBOARDING.MANAGE',
      'COLONY.GUIDANCE.VIEW',
      'DOCUMENTATION.EDIT',
      'DOCUMENTATION.VIEW',
      'GRID.PERSONALIZATION.ANALYTICS',
      'GRID.PERSONALIZATION.SAVE',
      'SOURCE_TRACE.VIEW',
      'SUPPORT.INBOX.VIEW',
      'RENDERER.ACCESS.MANAGE',
      'EXTERNAL_COMPONENT.MANAGE',
      'GRID.PERSONALIZATION.MANAGE_SHARED'
  );

-- Keep every permission visually distinguishable, including future or
-- application-specific definitions not covered by the semantic mapping.
DO $permission_icon_fallback$
DECLARE
    v_icon_pool TEXT[] := ARRAY[
        'activity', 'alarm-clock', 'archive', 'arrow-left-right', 'badge-check',
        'banknote', 'bell', 'book', 'boxes', 'briefcase', 'calendar',
        'camera', 'check-circle', 'clipboard', 'clock', 'cloud', 'code',
        'contact', 'file', 'file-check', 'file-cog', 'filter', 'fingerprint',
        'folder', 'grid-2x2', 'hard-drive', 'heart-pulse', 'house',
        'key-round', 'layers', 'life-buoy', 'lock', 'mail', 'map',
        'megaphone', 'monitor', 'network', 'notebook', 'package', 'radio',
        'refresh-cw', 'search', 'server', 'settings', 'sliders-horizontal',
        'sparkles', 'table', 'tag', 'terminal', 'ticket', 'users',
        'wrench', 'calendar-check', 'chart-pie', 'clipboard-list',
        'file-search', 'folder-open', 'list-checks', 'message-square',
        'panel-top', 'scan-search', 'square-kanban', 'workflow'
    ];
    v_missing_count BIGINT;
BEGIN
    SELECT COUNT(*)
    INTO v_missing_count
    FROM pulsar.t_permission
    WHERE permission_icon IS NULL;

    IF v_missing_count > CARDINALITY(v_icon_pool) THEN
        RAISE EXCEPTION
            'Permission icon pool is too small: % permissions need icons, but only % fallback icons are available.',
            v_missing_count,
            CARDINALITY(v_icon_pool);
    END IF;

    WITH unassigned AS (
        SELECT
            permission_id,
            ROW_NUMBER() OVER (ORDER BY permission_code, permission_id) AS row_number
        FROM pulsar.t_permission
        WHERE permission_icon IS NULL
    )
    UPDATE pulsar.t_permission permission_row
    SET permission_icon = v_icon_pool[unassigned.row_number]
    FROM unassigned
    WHERE permission_row.permission_id = unassigned.permission_id;
END;
$permission_icon_fallback$;

CREATE UNIQUE INDEX IF NOT EXISTS t_permission_permission_icon_uq
    ON pulsar.t_permission (LOWER(permission_icon))
    WHERE permission_icon IS NOT NULL;

COMMENT ON COLUMN pulsar.t_permission.permission_icon IS
    'Unique Lucide icon name in kebab-case, used to visually identify this permission in the interface.';

COMMIT;
