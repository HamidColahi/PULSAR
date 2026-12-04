-- PULSAR Function Onboarding Manager permission
-- Apply once after the PULSAR permission catalog is installed.
-- The permission is SYSTEM-scoped; grant it only to trusted developers.

INSERT INTO pulsar.t_permission
(
    permission_code,
    permission_title,
    page_key,
    scope_type,
    scope_key,
    subsystem_key,
    permission_desc,
    is_active
)
VALUES
(
    'FUNCTION.ONBOARDING.MANAGE',
    'Manage Function Onboarding',
    NULL,
    'SYSTEM',
    NULL,
    NULL,
    'Discover, validate, and configure registered PostgreSQL Functions for authorized PULSAR Panel use.',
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

,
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
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;
