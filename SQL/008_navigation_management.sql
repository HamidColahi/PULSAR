-- ============================================================
-- PULSAR Navigation Management Capability
-- Modified: 2026-12-13 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Adds a separately authorized Administration Workspace capability.
-- Existing confirmed GLOBAL SECURITY.PERMISSION.GRANT administrators
-- receive the capability while the original grant remains independently
-- enforced for permission operations.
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
    (permission_code, permission_title, permission_desc,
     permission_desc_fa, is_active, created_by, created_at)
VALUES
    (
        'NAVIGATION.MANAGE',
        'Navigation Management',
        'Manage navigation groups, nested group hierarchy, page assignments, labels, icons, ordering, and active states.',
        'مدیریت گروه‌ها و زیرگروه‌های ناوبری، انتساب صفحات، عنوان‌ها، آیکون‌ها، ترتیب نمایش و وضعیت فعال‌بودن.',
        TRUE,
        NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
        CURRENT_TIMESTAMP
    )
ON CONFLICT (permission_code)
DO UPDATE SET
    permission_title = EXCLUDED.permission_title,
    permission_desc = EXCLUDED.permission_desc,
    permission_desc_fa = EXCLUDED.permission_desc_fa,
    is_active = TRUE,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP;

INSERT INTO pulsar.t_permit_usracc
    (c_user_id, permission_id, valid_from, valid_until,
     is_active, granted_by, granted_at, grant_reason, page_key, global_confirmed)
SELECT DISTINCT
    source_grant.c_user_id,
    capability.permission_id,
    CURRENT_TIMESTAMP,
    NULL,
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    'Navigation Management capability migrated from an effective confirmed GLOBAL SECURITY.PERMISSION.GRANT.',
    NULL,
    TRUE
FROM pulsar.t_permit_usracc source_grant
JOIN pulsar.t_permission source_permission
  ON source_permission.permission_id = source_grant.permission_id
JOIN pulsar.t_permission capability
  ON capability.permission_code = 'NAVIGATION.MANAGE'
WHERE source_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
  AND source_permission.is_active IS TRUE
  AND source_grant.is_active IS TRUE
  AND source_grant.valid_from <= CURRENT_TIMESTAMP
  AND (source_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < source_grant.valid_until)
  AND source_grant.page_key IS NULL
  AND source_grant.global_confirmed IS TRUE
  AND NOT EXISTS (
      SELECT 1
      FROM pulsar.t_permit_usracc existing
      WHERE existing.c_user_id = source_grant.c_user_id
        AND existing.permission_id = capability.permission_id
        AND existing.page_key IS NULL
        AND existing.global_confirmed IS TRUE
        AND existing.is_active IS TRUE
        AND existing.valid_from <= CURRENT_TIMESTAMP
        AND (existing.valid_until IS NULL OR CURRENT_TIMESTAMP < existing.valid_until)
  );

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('administration.navigation', 'en', 'Navigation Management'),
    ('administration.navigation', 'fa', 'مدیریت ناوبری'),
    ('administration.navigationCapability', 'en', 'Manage navigation groups, nested categories, and page placement.'),
    ('administration.navigationCapability', 'fa', 'مدیریت گروه‌ها، دسته‌بندی‌های تو‌در‌تو و محل قرارگیری صفحات در منو.'),
    ('navigation.manager.title', 'en', 'Navigation Management'),
    ('navigation.manager.title', 'fa', 'مدیریت ناوبری'),
    ('navigation.manager.subtitle', 'en', 'Configure navigation groups and assign dynamic pages without changing application code.'),
    ('navigation.manager.subtitle', 'fa', 'گروه‌های ناوبری را تنظیم و صفحات پویا را بدون تغییر کد برنامه به آن‌ها متصل کنید.'),
    ('navigation.manager.groups', 'en', 'Navigation Groups'),
    ('navigation.manager.groups', 'fa', 'گروه‌های ناوبری'),
    ('navigation.manager.items', 'en', 'Page Assignments'),
    ('navigation.manager.items', 'fa', 'انتساب صفحات'),
    ('navigation.manager.addGroup', 'en', 'Add Group'),
    ('navigation.manager.addGroup', 'fa', 'افزودن گروه'),
    ('navigation.manager.editGroup', 'en', 'Edit Group'),
    ('navigation.manager.editGroup', 'fa', 'ویرایش گروه'),
    ('navigation.manager.addPage', 'en', 'Assign Page'),
    ('navigation.manager.addPage', 'fa', 'انتساب صفحه'),
    ('navigation.manager.editPage', 'en', 'Edit Assignment'),
    ('navigation.manager.editPage', 'fa', 'ویرایش انتساب'),
    ('navigation.manager.code', 'en', 'Group Code'),
    ('navigation.manager.code', 'fa', 'کد گروه'),
    ('navigation.manager.titleField', 'en', 'Title'),
    ('navigation.manager.titleField', 'fa', 'عنوان'),
    ('navigation.manager.icon', 'en', 'Icon'),
    ('navigation.manager.icon', 'fa', 'آیکون'),
    ('navigation.manager.parent', 'en', 'Parent Group'),
    ('navigation.manager.parent', 'fa', 'گروه والد'),
    ('navigation.manager.root', 'en', 'Root Group'),
    ('navigation.manager.root', 'fa', 'گروه اصلی'),
    ('navigation.manager.order', 'en', 'Display Order'),
    ('navigation.manager.order', 'fa', 'ترتیب نمایش'),
    ('navigation.manager.state', 'en', 'State'),
    ('navigation.manager.state', 'fa', 'وضعیت'),
    ('navigation.manager.active', 'en', 'Active'),
    ('navigation.manager.active', 'fa', 'فعال'),
    ('navigation.manager.inactive', 'en', 'Inactive'),
    ('navigation.manager.inactive', 'fa', 'غیرفعال'),
    ('navigation.manager.page', 'en', 'Dynamic Page'),
    ('navigation.manager.page', 'fa', 'صفحه پویا'),
    ('navigation.manager.search', 'en', 'Search groups, pages or page keys...'),
    ('navigation.manager.search', 'fa', 'جستجوی گروه‌ها، صفحات یا کلید صفحه...'),
    ('navigation.manager.save', 'en', 'Save'),
    ('navigation.manager.save', 'fa', 'ذخیره'),
    ('navigation.manager.cancel', 'en', 'Cancel'),
    ('navigation.manager.cancel', 'fa', 'انصراف'),
    ('navigation.manager.refresh', 'en', 'Refresh'),
    ('navigation.manager.refresh', 'fa', 'بارگذاری مجدد'),
    ('navigation.manager.emptyGroups', 'en', 'No navigation groups are defined.'),
    ('navigation.manager.emptyGroups', 'fa', 'هنوز گروه ناوبری تعریف نشده است.'),
    ('navigation.manager.emptyItems', 'en', 'No page assignments match this search.'),
    ('navigation.manager.emptyItems', 'fa', 'انتساب صفحه‌ای مطابق جستجو یافت نشد.'),
    ('navigation.manager.confirmDeactivate', 'en', 'Deactivate this navigation entry?'),
    ('navigation.manager.confirmDeactivate', 'fa', 'این مورد ناوبری غیرفعال شود؟'),
    ('navigation.manager.saved', 'en', 'Navigation metadata saved successfully.'),
    ('navigation.manager.saved', 'fa', 'اطلاعات ناوبری با موفقیت ذخیره شد.')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
