-- ============================================================
-- PULSAR Administration Workspace Capability Permissions
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply once after SQL/004_permission_description_persian.sql.
-- Adds independent capability permissions for the three Administration
-- Workspace tools and preserves existing effective administrator access.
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
        SELECT 1 FROM pulsar.t_user
        WHERE c_user_id = v_actor AND c_user_active IS TRUE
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

INSERT INTO pulsar.t_permission
    (permission_code, permission_title, page_key, scope_type, scope_key,
     subsystem_key, permission_desc, permission_desc_fa, is_active,
     created_by, created_at)
SELECT
    seed.permission_code,
    seed.permission_title,
    NULL,
    'SYSTEM',
    NULL,
    NULL,
    seed.permission_desc,
    seed.permission_desc_fa,
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
FROM (VALUES
    ('SECURITY.PERMISSION.MANAGE',
     'Permission Management',
     'Access the Permission Management workspace and its catalog, user search, grant history, and grant administration tools.',
     'دسترسی به بخش مدیریت مجوزها، کاتالوگ مجوزها، جستجوی کاربران، سوابق و مدیریت اعطای مجوزها.'),
    ('RENDERER.ACCESS.MANAGE',
     'Renderer Access Management',
     'Access Renderer administration and manage user Renderer access within the separately assigned page grant scope.',
     'دسترسی به مدیریت Renderer و تنظیم دسترسی کاربران در محدوده مجوز صفحه‌ای که جداگانه تخصیص یافته است.'),
    ('EXTERNAL_COMPONENT.MANAGE',
     'External Component Management',
     'Access external component registry and placement management; page view/update access remains independently required.',
     'دسترسی به مدیریت کاتالوگ و محل استقرار کامپاننت‌های خارجی؛ دسترسی مشاهده و ویرایش صفحه همچنان جداگانه الزامی است.')
) AS seed(permission_code, permission_title, permission_desc, permission_desc_fa)
WHERE NOT EXISTS (
    SELECT 1 FROM pulsar.t_permission existing
    WHERE existing.permission_code = seed.permission_code
);

-- Preserve effective Permission Management and Renderer administrators.
-- Their existing SECURITY.PERMISSION.GRANT scope remains an additional
-- mandatory boundary for grant and per-page Renderer operations.
INSERT INTO pulsar.t_permit_usracc
    (c_user_id, permission_id, permission_code, valid_from, valid_until,
     is_active, granted_by, granted_at, grant_reason, page_key, global_confirmed)
SELECT DISTINCT
    source_grant.c_user_id,
    capability.permission_id,
    capability.permission_code,
    CURRENT_TIMESTAMP,
    NULL,
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    'Migrated from an effective SECURITY.PERMISSION.GRANT assignment to preserve Administration Workspace access; original grant scope remains separately enforced.',
    NULL,
    TRUE
FROM pulsar.t_permit_usracc source_grant
JOIN pulsar.t_permission source_permission
  ON source_permission.permission_code = source_grant.permission_code
JOIN pulsar.t_permission capability
  ON capability.permission_code IN (
      'SECURITY.PERMISSION.MANAGE',
      'RENDERER.ACCESS.MANAGE'
  )
WHERE source_grant.permission_code = 'SECURITY.PERMISSION.GRANT'
  AND source_permission.is_active IS TRUE
  AND source_grant.is_active IS TRUE
  AND source_grant.valid_from <= CURRENT_TIMESTAMP
  AND (source_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < source_grant.valid_until)
  AND (source_grant.page_key IS NOT NULL OR source_grant.global_confirmed IS TRUE)
  AND NOT EXISTS (
      SELECT 1
      FROM pulsar.t_permit_usracc existing
      WHERE existing.c_user_id = source_grant.c_user_id
        AND existing.permission_code = capability.permission_code
        AND existing.page_key IS NULL
        AND existing.global_confirmed IS TRUE
        AND existing.is_active IS TRUE
        AND existing.valid_from <= CURRENT_TIMESTAMP
        AND (existing.valid_until IS NULL OR CURRENT_TIMESTAMP < existing.valid_until)
  );

-- Preserve access for users who already had active External Component Manager
-- view access. The existing page-level view/update flags remain mandatory.
INSERT INTO pulsar.t_permit_usracc
    (c_user_id, permission_id, permission_code, valid_from, valid_until,
     is_active, granted_by, granted_at, grant_reason, page_key, global_confirmed)
SELECT DISTINCT
    page_access.c_user_id,
    capability.permission_id,
    capability.permission_code,
    CURRENT_TIMESTAMP,
    NULL,
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    'Migrated from existing active External Component Manager page access.',
    NULL,
    TRUE
FROM pulsar.t_page_usracc page_access
JOIN pulsar.t_permission capability
  ON capability.permission_code = 'EXTERNAL_COMPONENT.MANAGE'
WHERE page_access.page_key = 'page_external_component_manager'
  AND page_access.c_page_state = 'active'
  AND page_access.c_page_view IS TRUE
  AND CURRENT_TIMESTAMP >= COALESCE(page_access.c_page_acc_start, '-infinity'::timestamptz)
  AND CURRENT_TIMESTAMP <= COALESCE(page_access.c_page_acc_end, 'infinity'::timestamptz)
  AND NOT EXISTS (
      SELECT 1
      FROM pulsar.t_permit_usracc existing
      WHERE existing.c_user_id = page_access.c_user_id
        AND existing.permission_code = 'EXTERNAL_COMPONENT.MANAGE'
        AND existing.page_key IS NULL
        AND existing.global_confirmed IS TRUE
        AND existing.is_active IS TRUE
        AND existing.valid_from <= CURRENT_TIMESTAMP
        AND (existing.valid_until IS NULL OR CURRENT_TIMESTAMP < existing.valid_until)
  );

DELETE FROM pulsar.translation_dictionary
WHERE item_code IN (
    'user_menu.system_administrator',
    'user_menu.administration_workspace'
);

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('administration.workspaceTitle', 'en', 'Administration Workspace'),
    ('administration.workspaceTitle', 'fa', 'محیط مدیریت'),
    ('administration.workspaceSubtitle', 'en', 'Administrative capabilities available to your account'),
    ('administration.workspaceSubtitle', 'fa', 'امکانات مدیریتی مجاز برای حساب کاربری شما'),
    ('administration.permissions', 'en', 'Permission Management'),
    ('administration.permissions', 'fa', 'مدیریت مجوزها'),
    ('administration.permissionCapability', 'en', 'Manage permission definitions and user grants.'),
    ('administration.permissionCapability', 'fa', 'مدیریت تعاریف مجوزها و تخصیص آن‌ها به کاربران.'),
    ('administration.renderer', 'en', 'Renderer Access Management'),
    ('administration.renderer', 'fa', 'مدیریت دسترسی Renderer'),
    ('administration.rendererCapability', 'en', 'Manage Renderer access for authorized pages.'),
    ('administration.rendererCapability', 'fa', 'مدیریت دسترسی Renderer برای صفحات مجاز.'),
    ('administration.externalComponents', 'en', 'External Component Management'),
    ('administration.externalComponents', 'fa', 'مدیریت کامپاننت‌های خارجی'),
    ('administration.externalCapability', 'en', 'Manage external component definitions and placements.'),
    ('administration.externalCapability', 'fa', 'مدیریت تعاریف و محل استقرار کامپاننت‌های خارجی.'),
    ('administration.searchPages', 'en', 'Search pages...'),
    ('administration.searchPages', 'fa', 'جستجوی صفحات...'),
    ('administration.selectPage', 'en', 'Select a page'),
    ('administration.selectPage', 'fa', 'انتخاب صفحه'),
    ('administration.manageRendererAccess', 'en', 'Manage Renderer Access'),
    ('administration.manageRendererAccess', 'fa', 'مدیریت دسترسی Renderer'),
    ('administration.permissionCapability', 'fa', 'مدیریت تعاریف مجوزها و تخصیص آن‌ها به کاربران.'),
    ('administration.rendererCapability', 'en', 'Manage Renderer access for authorized pages.'),
    ('administration.rendererCapability', 'fa', 'مدیریت دسترسی Renderer برای صفحات مجاز.'),
    ('administration.externalCapability', 'en', 'Manage external component definitions and placements.'),
    ('administration.externalCapability', 'fa', 'مدیریت تعاریف و محل استقرار کامپاننت‌های خارجی.'),
    ('administration.open', 'en', 'Open'),
    ('administration.open', 'fa', 'باز کردن')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
