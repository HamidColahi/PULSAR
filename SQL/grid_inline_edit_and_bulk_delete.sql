-- PULSAR Grid Inline Editing and Bulk Delete
-- Requires SQL/003_permission_catalog_and_grant_scope.sql and SQL/004_permission_description_persian.sql.
-- Additive migration for metadata-driven Grid editing and page-scoped bulk deletion.

BEGIN;

ALTER TABLE pulsar.components_config
    ADD COLUMN IF NOT EXISTS grid_editable BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN pulsar.components_config.grid_editable
    IS 'Allows direct editing of this field in the Grid when the user has page UPDATE access; is_readonly must be false.';

COMMENT ON COLUMN pulsar.components_config.grid_editable
    IS 'Allows direct editing of this field in the Grid when the user has page UPDATE access; is_readonly must be false.';

-- Register one unique catalog definition. Page scope belongs to each user grant.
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
    'GRID.BULK_DELETE',
    'Bulk Delete Grid Records',
    'Allows deleting multiple selected records from a Grid. Page DELETE access is also required.',
    'امکان حذف هم‌زمان چند رکورد انتخاب‌شده از گرید؛ دسترسی حذف (DELETE) همان صفحه نیز الزامی است.',
    TRUE
)
ON CONFLICT DO NOTHING;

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
    'pulsar.components_config.grid_editable',
    'en',
    'Editable in Grid',
    'COLUMN',
    'components_config',
    'components_config'
),
(
    'pulsar.components_config.grid_editable',
    'fa',
    'قابل ویرایش در گرید',
    'COLUMN',
    'components_config',
    'components_config'
),
(
    'GRID.BULK_DELETE',
    'en',
    'Bulk Delete Grid Records',
    'permission',
    't_permission',
    'permission_catalog'
),
(
    'GRID.BULK_DELETE',
    'fa',
    'حذف دسته‌ای رکوردهای گرید',
    'permission',
    't_permission',
    'permission_catalog'
),
(
    'pulsar.grid.inline_save',
    'en',
    'Save cell',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.inline_save',
    'fa',
    'ذخیره سلول',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.edit_cell',
    'en',
    'Edit cell',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.edit_cell',
    'fa',
    'ویرایش سلول',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.cancel_edit',
    'en',
    'Cancel',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.cancel_edit',
    'fa',
    'انصراف',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete',
    'en',
    'Delete selected',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete',
    'fa',
    'حذف موارد انتخاب‌شده',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete_confirm',
    'en',
    'Delete the selected records? This action cannot be undone.',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete_confirm',
    'fa',
    'رکوردهای انتخاب‌شده حذف شوند؟ این عملیات قابل بازگشت نیست.',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete_success',
    'en',
    'Selected records were deleted.',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete_success',
    'fa',
    'رکوردهای انتخاب‌شده حذف شدند.',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete_partial',
    'en',
    'Bulk deletion was not completed. No selected record was deleted.',
    'grid',
    'components_config',
    'DefaultGrid'
),
(
    'pulsar.grid.bulk_delete_partial',
    'fa',
    'حذف دسته‌ای انجام نشد؛ هیچ‌یک از رکوردهای انتخاب‌شده حذف نشد.',
    'grid',
    'components_config',
    'DefaultGrid'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;
