-- ============================================================
-- PULSAR Dynamic Field Guidance Designer
-- Adds a separately authorized global capability and its navigation action.
-- Apply after SQL/004_permission_description_persian.sql,
-- SQL/006_permission_assignment_numeric_fk_and_uniqueness.sql,
-- SQL/007_permission_icon_metadata.sql, and SQL/navigation_metadata.sql.
-- Modified: 2026-12-30 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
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

INSERT INTO pulsar.t_permission
(
    permission_code,
    permission_title,
    permission_desc,
    permission_desc_fa,
    permission_icon,
    is_active,
    created_by,
    created_at
)
VALUES
(
    'DEVELOPER.FIELD_GUIDANCE.MANAGE',
    'Manage Dynamic Field Guidance',
    'Create, update, and delete localized Markdown guidance for registered metadata-driven component fields.',
    'ایجاد، ویرایش و حذف راهنمای Markdown چندزبانه برای فیلدهای کامپوننت‌های ثبت‌شده و مبتنی بر Metadata.',
    'book-open-check',
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
)
ON CONFLICT (permission_code)
DO UPDATE SET
    permission_title = EXCLUDED.permission_title,
    permission_desc = EXCLUDED.permission_desc,
    permission_desc_fa = EXCLUDED.permission_desc_fa,
    permission_icon = EXCLUDED.permission_icon,
    is_active = TRUE,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP;

-- Give the new capability to existing, effective, explicitly confirmed
-- GLOBAL security permission administrators. No page-scoped grants are widened.
INSERT INTO pulsar.t_permit_usracc
(
    c_user_id,
    permission_id,
    valid_from,
    valid_until,
    is_active,
    granted_by,
    granted_at,
    grant_reason,
    page_key,
    global_confirmed
)
SELECT DISTINCT
    source_grant.c_user_id,
    capability.permission_id,
    CURRENT_TIMESTAMP,
    NULL,
    TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    'Field Guidance Designer capability assigned to an effective confirmed GLOBAL SECURITY.PERMISSION.GRANT administrator.',
    NULL,
    TRUE
FROM pulsar.t_permit_usracc source_grant
INNER JOIN pulsar.t_permission source_permission
    ON source_permission.permission_id = source_grant.permission_id
INNER JOIN pulsar.t_permission capability
    ON capability.permission_code = 'DEVELOPER.FIELD_GUIDANCE.MANAGE'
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
  );

-- Register the dedicated workspace as a navigation action page.
INSERT INTO pulsar.dynamic_page
    (page_key, page_type, page_level, "Page_desc")
VALUES
    ('developer_field_guidance', 'O', 'C', 'Field Guidance Designer')
ON CONFLICT (page_key)
DO UPDATE SET
    page_type = EXCLUDED.page_type,
    page_level = EXCLUDED.page_level,
    "Page_desc" = EXCLUDED."Page_desc";

INSERT INTO pulsar.t_navigation_group
    (c_group_code, c_title, c_icon, c_order, c_state)
VALUES
    ('DEVELOPMENT', 'Development & Documentation', 'code', 50, 'active')
ON CONFLICT (c_group_code)
DO UPDATE SET
    c_state = 'active';

INSERT INTO pulsar.t_navigation_item
(
    c_group_id,
    page_key,
    c_title,
    c_icon,
    c_order,
    c_state,
    c_action_key,
    c_route_path,
    c_permission_code,
    c_access_page_key
)
SELECT
    nav_group.c_group_id,
    'developer_field_guidance',
    NULL,
    'book-open-check',
    35,
    'active',
    'DEVELOPER_FIELD_GUIDANCE',
    '/developer/field-guidance',
    'DEVELOPER.FIELD_GUIDANCE.MANAGE',
    NULL
FROM pulsar.t_navigation_group nav_group
WHERE nav_group.c_group_code = 'DEVELOPMENT'
ON CONFLICT (c_group_id, c_action_key)
WHERE c_action_key IS NOT NULL
DO UPDATE SET
    page_key = EXCLUDED.page_key,
    c_title = EXCLUDED.c_title,
    c_icon = EXCLUDED.c_icon,
    c_order = EXCLUDED.c_order,
    c_state = 'active',
    c_route_path = EXCLUDED.c_route_path,
    c_permission_code = EXCLUDED.c_permission_code,
    c_access_page_key = EXCLUDED.c_access_page_key;

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('developer_field_guidance', 'en', 'Field Guidance Designer'),
    ('developer_field_guidance', 'fa', 'طراح راهنمای فیلدها'),

    ('field_guidance.designer.title', 'en', 'Field Guidance Designer'),
    ('field_guidance.designer.title', 'fa', 'طراح راهنمای فیلدها'),
    ('field_guidance.designer.subtitle', 'en', 'Create localized, metadata-bound guidance for dynamic form fields.'),
    ('field_guidance.designer.subtitle', 'fa', 'راهنمای چندزبانه و متصل به Metadata را برای فیلدهای فرم‌های پویا تعریف کنید.'),
    ('field_guidance.designer.back', 'en', 'Back to Dashboard'),
    ('field_guidance.designer.back', 'fa', 'بازگشت به داشبورد'),
    ('field_guidance.designer.component', 'en', 'Component'),
    ('field_guidance.designer.component', 'fa', 'کامپوننت'),
    ('field_guidance.designer.mode', 'en', 'Field mode'),
    ('field_guidance.designer.mode', 'fa', 'حالت فیلد'),
    ('field_guidance.designer.language', 'en', 'Language'),
    ('field_guidance.designer.language', 'fa', 'زبان'),
    ('field_guidance.designer.field', 'en', 'Field'),
    ('field_guidance.designer.field', 'fa', 'فیلد'),
    ('field_guidance.designer.chooseComponent', 'en', 'Select a registered component'),
    ('field_guidance.designer.chooseComponent', 'fa', 'یک کامپوننت ثبت‌شده انتخاب کنید'),
    ('field_guidance.designer.chooseField', 'en', 'Select a configured field'),
    ('field_guidance.designer.chooseField', 'fa', 'یک فیلد پیکربندی‌شده انتخاب کنید'),
    ('field_guidance.designer.key', 'en', 'Guidance key'),
    ('field_guidance.designer.key', 'fa', 'کلید راهنما'),
    ('field_guidance.designer.editor', 'en', 'Markdown editor'),
    ('field_guidance.designer.editor', 'fa', 'ویرایشگر Markdown'),
    ('field_guidance.designer.preview', 'en', 'Preview'),
    ('field_guidance.designer.preview', 'fa', 'پیش‌نمایش'),
    ('field_guidance.designer.previewEmpty', 'en', 'Nothing to preview yet.'),
    ('field_guidance.designer.previewEmpty', 'fa', 'هنوز محتوایی برای پیش‌نمایش وجود ندارد.'),
    ('field_guidance.designer.placeholder', 'en', 'Write field guidance in Markdown...'),
    ('field_guidance.designer.placeholder', 'fa', 'راهنمای فیلد را با قالب Markdown بنویسید...'),
    ('field_guidance.designer.save', 'en', 'Save guidance'),
    ('field_guidance.designer.save', 'fa', 'ذخیره راهنما'),
    ('field_guidance.designer.delete', 'en', 'Delete guidance'),
    ('field_guidance.designer.delete', 'fa', 'حذف راهنما'),
    ('field_guidance.designer.saved', 'en', 'Guidance saved successfully.'),
    ('field_guidance.designer.saved', 'fa', 'راهنما با موفقیت ذخیره شد.'),
    ('field_guidance.designer.deleted', 'en', 'Guidance deleted successfully.'),
    ('field_guidance.designer.deleted', 'fa', 'راهنما با موفقیت حذف شد.'),
    ('field_guidance.designer.deleteConfirm', 'en', 'Delete the guidance for this field and language?'),
    ('field_guidance.designer.deleteConfirm', 'fa', 'راهنمای این فیلد در زبان انتخاب‌شده حذف شود؟'),
    ('field_guidance.designer.denied', 'en', 'You do not have permission to manage field guidance.'),
    ('field_guidance.designer.denied', 'fa', 'مجوز مدیریت راهنمای فیلدها برای حساب شما فعال نیست.'),
    ('field_guidance.designer.noComponents', 'en', 'No registered components with configured fields were found.'),
    ('field_guidance.designer.noComponents', 'fa', 'کامپوننت ثبت‌شده‌ای با فیلدهای پیکربندی‌شده یافت نشد.'),
    ('field_guidance.designer.noFields', 'en', 'No fields are configured for this component and mode.'),
    ('field_guidance.designer.noFields', 'fa', 'برای این کامپوننت و حالت، فیلدی پیکربندی نشده است.'),
    ('field_guidance.designer.selectHint', 'en', 'Select a field to create or edit its guidance.'),
    ('field_guidance.designer.selectHint', 'fa', 'برای ایجاد یا ویرایش راهنما، یک فیلد انتخاب کنید.'),
    ('field_guidance.designer.loading', 'en', 'Loading metadata...'),
    ('field_guidance.designer.loading', 'fa', 'در حال بارگذاری Metadata...'),
    ('field_guidance.designer.unsaved', 'en', 'Unsaved changes'),
    ('field_guidance.designer.unsaved', 'fa', 'تغییرات ذخیره‌نشده'),
    ('field_guidance.designer.savedState', 'en', 'Saved'),
    ('field_guidance.designer.savedState', 'fa', 'ذخیره‌شده'),
    ('field_guidance.designer.notSaved', 'en', 'No guidance is saved for this language.'),
    ('field_guidance.designer.notSaved', 'fa', 'برای این زبان هنوز راهنمایی ذخیره نشده است.'),
    ('field_guidance.designer.insert', 'en', 'Insert'),
    ('field_guidance.designer.insert', 'fa', 'ایجاد'),
    ('field_guidance.designer.update', 'en', 'Update'),
    ('field_guidance.designer.update', 'fa', 'ویرایش'),
    ('field_guidance.designer.view', 'en', 'View'),
    ('field_guidance.designer.view', 'fa', 'مشاهده'),
    ('field_guidance.designer.deleteMode', 'en', 'Delete'),
    ('field_guidance.designer.deleteMode', 'fa', 'حذف'),
    ('field_guidance.designer.list', 'en', 'List'),
    ('field_guidance.designer.list', 'fa', 'فهرست')
    ('field_guidance.designer.page', 'en', 'Dashboard page'),
    ('field_guidance.designer.page', 'fa', 'صفحه داشبورد'),
    ('field_guidance.designer.searchPages', 'en', 'Search pages by title or key...'),
    ('field_guidance.designer.searchPages', 'fa', 'جست‌وجوی صفحه بر اساس عنوان یا نام فنی...'),
    ('field_guidance.designer.choosePage', 'en', 'Select a dashboard page'),
    ('field_guidance.designer.choosePage', 'fa', 'یک صفحه از داشبورد انتخاب کنید'),
    ('field_guidance.designer.noPages', 'en', 'No pages with registered components were found.'),
    ('field_guidance.designer.noPages', 'fa', 'صفحه‌ای دارای کامپوننت ثبت‌شده یافت نشد.'),
    ('field_guidance.designer.discardConfirm', 'en', 'You have unsaved changes. Discard them?'),
    ('field_guidance.designer.discardConfirm', 'fa', 'تغییرات ذخیره‌نشده هستند. از آن‌ها صرف‌نظر می‌کنید؟'),
    ('administration.fieldGuidance', 'en', 'Field Guidance Designer'),
    ('administration.fieldGuidance', 'fa', 'طراح راهنمای فیلدها'),
    ('administration.fieldGuidanceCapability', 'en', 'Create localized, mode-specific guidance for fields across dashboard pages.'),
    ('administration.fieldGuidanceCapability', 'fa', 'راهنمای چندزبانه و متناسب با حالت هر فیلد را در صفحات داشبورد تعریف کنید.'),
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
