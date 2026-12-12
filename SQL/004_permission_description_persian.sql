-- ============================================================
-- PULSAR Persian Permission Description
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply once after SQL/003_permission_catalog_and_grant_scope.sql.
-- Adds a required Persian description to every permission definition.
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

ALTER TABLE pulsar.t_permission
    ADD COLUMN IF NOT EXISTS permission_desc_fa TEXT;

COMMENT ON COLUMN pulsar.t_permission.permission_desc_fa IS
    'Persian translation of permission_desc, displayed when the interface language is Persian.';

UPDATE pulsar.t_permission
SET permission_desc_fa = CASE permission_code
    WHEN 'SECURITY.PERMISSION.GRANT' THEN 'امکان اعطا، ویرایش، غیرفعال‌سازی و لغو مجوزها در محدوده مدیریتی مجاز.'
    WHEN 'PAGE.SUPERVISOR' THEN 'اختیارات نظارتی و مدیریتی مرتبط با صفحه مربوطه.'
    WHEN 'REPORT.PUBLIC.PUBLISH' THEN 'امکان انتشار عمومی گزارش‌ها، مشروط به فعال بودن قابلیت مربوطه در تنظیمات Report Generator.'
    WHEN 'REPORT.DESIGN.DELETE' THEN 'امکان حذف گزارش‌هایی که توسط کاربران دیگر در محدوده صفحه مجاز ایجاد شده‌اند.'
    WHEN 'REPORT.FILTER.ADVANCED' THEN 'امکان استفاده از گروه‌بندی‌های تو‌در‌تو AND/OR و منطق پیشرفته فیلترگذاری گزارش.'
    WHEN 'REPORT.FILTER.SQL' THEN 'امکان نوشتن شرط‌های محدودشده WHERE بر اساس فیلدهای قابل جستجوی گرید جاری.'
    WHEN 'GRID.BULK_DELETE' THEN 'امکان حذف هم‌زمان چند رکورد انتخاب‌شده از گرید؛ دسترسی حذف (DELETE) همان صفحه نیز الزامی است.'
    WHEN 'FUNCTION.ONBOARDING.MANAGE' THEN 'امکان شناسایی، اعتبارسنجی و پیکربندی فانکشن‌های ثبت‌شده PostgreSQL برای استفاده مجاز در پنل‌های PULSAR.'
    WHEN 'COLONY.GUIDANCE.VIEW' THEN 'امکان بازکردن و مشاهده راهنمای توسعه مبتنی بر زمینه در صفحات مجاز Colony.'
    WHEN 'DOCUMENTATION.EDIT' THEN 'امکان ایجاد و ویرایش مستندات و محتوای راهنمای سامانه در محدوده دسترسی مجاز.'
    WHEN 'DOCUMENTATION.VIEW' THEN 'امکان مشاهده مستندات و محتوای راهنمای سامانه در محدوده دسترسی مجاز.'
    WHEN 'GRID.PERSONALIZATION.ANALYTICS' THEN 'امکان مشاهده و تحلیل اطلاعات آماری مربوط به شخصی‌سازی گریدها.'
    WHEN 'GRID.PERSONALIZATION.SAVE' THEN 'امکان ذخیره و مدیریت تنظیمات شخصی‌سازی گریدها، مانند چیدمان و ترجیحات نمایش.'
    WHEN 'SOURCE_TRACE.VIEW' THEN 'امکان مشاهده زنجیره ردیابی منبع و ارتباطات بین اجزای سامانه.'
    WHEN 'SUPPORT.INBOX.VIEW' THEN 'امکان مشاهده درخواست‌ها و پیام‌های ثبت‌شده در صندوق ورودی پشتیبانی.'
    ELSE permission_desc_fa
END,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP
WHERE permission_desc_fa IS NULL
   OR NULLIF(BTRIM(permission_desc_fa), '') IS NULL;

DO $permission_description_validation$
DECLARE
    v_missing_codes TEXT;
BEGIN
    SELECT STRING_AGG(permission_code, ', ' ORDER BY permission_code)
    INTO v_missing_codes
    FROM pulsar.t_permission
    WHERE NULLIF(BTRIM(permission_desc_fa), '') IS NULL;

    IF v_missing_codes IS NOT NULL THEN
        RAISE EXCEPTION 'Persian permission descriptions are missing for: %', v_missing_codes;
    END IF;
END;
$permission_description_validation$;

ALTER TABLE pulsar.t_permission
    ALTER COLUMN permission_desc_fa SET NOT NULL;

COMMIT;
