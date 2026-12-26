-- ============================================================
-- PULSAR Developer Field Metadata Inspector
-- Adds a global capability to reveal physical database field names
-- in metadata-driven Grid and Form labels.
-- Requires the permission catalog migrations 003 and 004.
-- Safe to re-run.
-- ============================================================

BEGIN;

INSERT INTO pulsar.t_permission
(
    permission_code,
    permission_title,
    permission_desc,
    permission_desc_fa,
    is_active
)
VALUES
(
    'DEVELOPER.FIELD_METADATA.INSPECT',
    'Inspect Database Field Names',
    'Enable the Developer Field Metadata Inspector to reveal the physical schema, table, and field name when hovering over Grid column headers and Form field labels.',
    'فعال‌سازی بازرس فراداده فیلدها برای نمایش نام فیزیکی Schema، Table و Field هنگام قرار گرفتن نشانگر ماوس روی عنوان ستون‌های Grid و برچسب فیلدهای Form.',
    TRUE
)
ON CONFLICT (permission_code)
DO UPDATE SET
    permission_title = EXCLUDED.permission_title,
    permission_desc = EXCLUDED.permission_desc,
    permission_desc_fa = EXCLUDED.permission_desc_fa,
    is_active = TRUE,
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
(
    'pulsar.developer.fieldMetadataInspector',
    'en',
    'Show database field names',
    'developer',
    't_permission',
    'Permission Manager'
),
(
    'pulsar.developer.fieldMetadataInspector',
    'fa',
    'نمایش نام فیلدهای دیتابیس',
    'developer',
    't_permission',
    'مدیریت مجوزها'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;
