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

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('documentation.manager', 'en', 'PULSAR Documentation'),
    ('documentation.back', 'en', 'Back to PULSAR'),
    ('documentation.back', 'fa', 'بازگشت به PULSAR'),
    ('documentation.manager', 'fa', 'مستندات PULSAR'),
    ('documentation.subtitle', 'en', 'Browse and maintain the Markdown sources in the repository docs directory.'),
    ('documentation.subtitle', 'fa', 'مشاهده و نگهداری مستندات Markdown در پوشه docs مخزن.'),
    ('documentation.documents', 'en', 'Documents'),
    ('documentation.documents', 'fa', 'مستندات'),
    ('documentation.search', 'en', 'Search documents...'),
    ('documentation.search', 'fa', 'جستجو در مستندات...'),
    ('documentation.markdownFiles', 'en', 'Markdown files'),
    ('documentation.markdownFiles', 'fa', 'فایل Markdown'),
    ('documentation.editorAccess', 'en', 'Editor access'),
    ('documentation.editorAccess', 'fa', 'دسترسی ویرایش'),
    ('documentation.readOnlyAccess', 'en', 'Read-only access'),
    ('documentation.readOnlyAccess', 'fa', 'دسترسی فقط خواندنی'),
    ('documentation.loadingTree', 'en', 'Loading documentation...'),
    ('documentation.loadingTree', 'fa', 'در حال بارگذاری مستندات...'),
    ('documentation.noMarkdownFiles', 'en', 'No Markdown files found.'),
    ('documentation.noMarkdownFiles', 'fa', 'فایل Markdown یافت نشد.'),
    ('documentation.edit', 'en', 'Edit'),
    ('documentation.edit', 'fa', 'ویرایش'),
    ('documentation.cancel', 'en', 'Cancel'),
    ('documentation.cancel', 'fa', 'انصراف'),
    ('documentation.save', 'en', 'Save'),
    ('documentation.save', 'fa', 'ذخیره'),
    ('documentation.saving', 'en', 'Saving...'),
    ('documentation.saving', 'fa', 'در حال ذخیره...'),
    ('documentation.gitHistory', 'en', 'Git History'),
    ('documentation.gitHistory', 'fa', 'تاریخچه Git'),
    ('documentation.hideHistory', 'en', 'Hide History'),
    ('documentation.hideHistory', 'fa', 'بستن تاریخچه'),
    ('documentation.recentRevisions', 'en', 'Recent Git revisions'),
    ('documentation.recentRevisions', 'fa', 'نسخه‌های اخیر Git'),
    ('documentation.gitUnavailable', 'en', 'Git history is unavailable in this runtime.'),
    ('documentation.gitUnavailable', 'fa', 'تاریخچه Git در این محیط در دسترس نیست.'),
    ('documentation.loadingHistory', 'en', 'Loading history...'),
    ('documentation.loadingHistory', 'fa', 'در حال بارگذاری تاریخچه...'),
    ('documentation.loadingDocument', 'en', 'Loading document...'),
    ('documentation.loadingDocument', 'fa', 'در حال بارگذاری سند...'),
    ('documentation.selectDocument', 'en', 'Select a Markdown document from the left panel.'),
    ('documentation.selectDocument', 'fa', 'یک سند Markdown از پنل سمت چپ انتخاب کنید.'),
    ('documentation.markdownSource', 'en', 'Markdown Source'),
    ('documentation.markdownSource', 'fa', 'متن Markdown'),
    ('documentation.livePreview', 'en', 'Live Preview'),
    ('documentation.livePreview', 'fa', 'پیش‌نمایش زنده'),
    ('documentation.unsavedDiscardFile', 'en', 'This document has unsaved changes. Discard them and open another file?'),
    ('documentation.unsavedDiscardFile', 'fa', 'این سند تغییرات ذخیره‌نشده دارد. تغییرات حذف و سند دیگری باز شود؟'),
    ('documentation.unsavedDiscardEdit', 'en', 'Discard all unsaved changes to this document?'),
    ('documentation.unsavedDiscardEdit', 'fa', 'تمام تغییرات ذخیره‌نشده این سند حذف شوند؟'),
    ('documentation.unsavedLeavePage', 'en', 'Leave this page and discard unsaved documentation changes?'),
    ('documentation.unsavedLeavePage', 'fa', 'صفحه ترک شود و تغییرات ذخیره‌نشده مستندات حذف شوند؟'),
    ('documentation.saveSuccess', 'en', 'Documentation saved to the repository working tree.'),
    ('documentation.saveSuccess', 'fa', 'مستندات در پوشه کاری مخزن ذخیره شد.'),
    ('documentation.reloadConflict', 'en', 'This file was changed elsewhere after it was opened. Reload it before saving to avoid overwriting another change.'),
    ('documentation.reloadFile', 'en', 'Reload file'),
    ('documentation.reloadFile', 'fa', 'بارگذاری مجدد فایل'),
    ('documentation.reloadConflict', 'fa', 'این فایل پس از باز شدن در محل دیگری تغییر کرده است. برای جلوگیری از بازنویسی تغییرات دیگر، ابتدا آن را دوباره بارگذاری کنید.'),
    ('documentation.loadTreeError', 'en', 'Unable to load the documentation tree.'),
    ('documentation.loadTreeError', 'fa', 'بارگذاری ساختار مستندات امکان‌پذیر نیست.'),
    ('documentation.loadFileError', 'en', 'Unable to read this Markdown document.'),
    ('documentation.loadFileError', 'fa', 'خواندن این سند Markdown امکان‌پذیر نیست.'),
    ('documentation.saveError', 'en', 'Unable to save the documentation file.'),
    ('documentation.saveError', 'fa', 'ذخیره فایل مستندات امکان‌پذیر نیست.')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;

-- Important Learning Points:
-- 1. DOCUMENTATION.VIEW grants read access to the repository documentation.
-- 2. DOCUMENTATION.EDIT grants write access to existing Markdown files only.
-- 3. Editors implicitly receive read access through the Documentation API.
-- 4. File access is always constrained to the repository docs directory.
