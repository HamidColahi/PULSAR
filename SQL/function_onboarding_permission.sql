-- PULSAR Function Onboarding Manager permission
-- Requires SQL/003_permission_catalog_and_grant_scope.sql and SQL/004_permission_description_persian.sql.
-- Apply after the PULSAR permission catalog is installed. Safe to re-run to refresh translations.
-- The catalog definition is global-neutral; global or page scope is selected only when a user grant is created.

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
    'FUNCTION.ONBOARDING.MANAGE',
    'Manage Function Onboarding',
    'Discover, validate, and configure registered PostgreSQL Functions for authorized PULSAR Panel use.',
    'امکان شناسایی، اعتبارسنجی و پیکربندی فانکشن‌های ثبت‌شده PostgreSQL برای استفاده مجاز در پنل‌های PULSAR.',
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
    'pulsar.function.onboarding.open',
    'en',
    'Function Onboarding',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.open',
    'fa',
    'آماده‌سازی فانکشن',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.title',
    'en',
    'Function Onboarding Manager',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.title',
    'fa',
    'مدیریت آماده‌سازی فانکشن',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.validate',
    'en',
    'Validate Function',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.validate',
    'fa',
    'اعتبارسنجی فانکشن',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.close',
    'en',
    'Close',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.close',
    'fa',
    'بستن',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.loading',
    'en',
    'Validating Function metadata...',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.loading',
    'fa',
    'در حال اعتبارسنجی فراداده فانکشن...',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.checks',
    'en',
    'Validation Checks',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.checks',
    'fa',
    'بررسی‌های اعتبارسنجی',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.developer_input',
    'en',
    'Developer Input Required',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.developer_input',
    'fa',
    'اطلاعات موردنیاز از تیم توسعه',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.execution_performed',
    'en',
    'Function execution performed',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.execution_performed',
    'fa',
    'اجرای فانکشن انجام شده',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.mutations_performed',
    'en',
    'Database mutations performed',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.mutations_performed',
    'fa',
    'تغییرات دیتابیس انجام شده',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.yes',
    'en',
    'Yes',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.yes',
    'fa',
    'بله',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.no',
    'en',
    'No',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.no',
    'fa',
    'خیر',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;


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
    'FUNCTION.ONBOARDING.MANAGE',
    'en',
    'Manage Function Onboarding',
    'permission',
    't_permission',
    'permission_catalog'
),
(
    'FUNCTION.ONBOARDING.MANAGE',
    'fa',
    'مدیریت آماده‌سازی فانکشن',
    'permission',
    't_permission',
    'permission_catalog'
),
(
    'pulsar.function.onboarding.context_required',
    'en',
    'Function identity and source page context are required.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.context_required',
    'fa',
    'شناسه فانکشن و صفحه مبدأ الزامی است.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.failed',
    'en',
    'Function Onboarding validation failed.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.failed',
    'fa',
    'اعتبارسنجی آماده‌سازی فانکشن ناموفق بود.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;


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
    'pulsar.function.onboarding.send_request',
    'en',
    'Send to development team',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.send_request',
    'fa',
    'ارسال درخواست به تیم توسعه',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_sent',
    'en',
    'Developer request submitted',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_sent',
    'fa',
    'درخواست برای تیم توسعه ارسال شد',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_status',
    'en',
    'Developer request status',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_status',
    'fa',
    'وضعیت درخواست توسعه',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.developer_response',
    'en',
    'Developer response',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.developer_response',
    'fa',
    'پاسخ تیم توسعه',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;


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
    'pulsar.function.onboarding.sending',
    'en',
    'Sending...',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.sending',
    'fa',
    'در حال ارسال...',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;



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
    'pulsar.function.onboarding.request_load_failed',
    'en',
    'The existing developer request could not be loaded.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_load_failed',
    'fa',
    'بارگذاری درخواست قبلی تیم توسعه ناموفق بود.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_send_failed',
    'en',
    'The developer request could not be submitted.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
),
(
    'pulsar.function.onboarding.request_send_failed',
    'fa',
    'ارسال درخواست به تیم توسعه ناموفق بود.',
    'function_onboarding',
    't_function_definition',
    'function_onboarding'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;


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
('pulsar.function.onboarding.parameter_bindings', 'en', 'Automatic Parameter Binding', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.parameter_bindings', 'fa', 'اتصال خودکار پارامترها', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.binding_help', 'en', 'Configure missing required parameters and any optional parameters you need. Existing bindings are never overwritten automatically.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.binding_help', 'fa', 'منبع پارامترهای اجباریِ تنظیم‌نشده و پارامترهای اختیاری موردنیاز را مشخص کنید. اتصال‌های موجود خودکار بازنویسی نمی‌شوند.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.target_cartable', 'en', 'Target Cartable Panel', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.target_cartable', 'fa', 'پنل مقصد', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.select_target', 'en', 'Select a Cartable', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.select_target', 'fa', 'یک کارتابل انتخاب کنید', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.panel_must_be_active', 'en', 'Only an active FUNCTION Panel can receive bindings.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.panel_must_be_active', 'fa', 'فقط پنل FUNCTION فعال می‌تواند اتصال پارامتر دریافت کند.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.all_required_bound', 'en', 'All required parameters are bound. Optional parameters may also be configured.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.all_required_bound', 'fa', 'تمام پارامترهای اجباری دارای اتصال فعال هستند.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.required', 'en', 'Required', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.required', 'fa', 'اجباری', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.optional', 'en', 'Optional', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.optional', 'fa', 'اختیاری', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.configure_optional', 'en', 'Configure', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.configure_optional', 'fa', 'تنظیم', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.source_type', 'en', 'Source Type', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.source_type', 'fa', 'نوع منبع', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.source_path', 'en', 'Source Path', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.source_path', 'fa', 'مسیر منبع', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.static_json_value', 'en', 'Static JSON Value', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.static_json_value', 'fa', 'مقدار ثابت JSON', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.apply_bindings', 'en', 'Review and Insert Bindings', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.apply_bindings', 'fa', 'بازبینی و ثبت اتصال‌ها', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.applying_bindings', 'en', 'Applying...', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.applying_bindings', 'fa', 'در حال ثبت...', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.binding_apply_failed', 'en', 'Parameter bindings could not be saved.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.binding_apply_failed', 'fa', 'ثبت اتصال پارامترها ناموفق بود.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.binding_apply_succeeded', 'en', 'Parameter bindings were inserted successfully.', 'function_onboarding', 't_function_definition', 'function_onboarding'),
('pulsar.function.onboarding.binding_apply_succeeded', 'fa', 'اتصال پارامترها با موفقیت ثبت شد.', 'function_onboarding', 't_function_definition', 'function_onboarding')
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;
