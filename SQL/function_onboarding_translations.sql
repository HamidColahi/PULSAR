-- ===============================================
-- PULSAR Function Onboarding UI translations
-- Modified: 2026-12-09 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('pulsar.function.onboarding.provision_automatic', 'en', 'Apply automatic setup'),
    ('pulsar.function.onboarding.provision_automatic', 'fa', 'اعمال تنظیمات خودکار'),
    ('pulsar.function.onboarding.provisioning', 'en', 'Applying automatic setup...'),
    ('pulsar.function.onboarding.provisioning', 'fa', 'در حال اعمال تنظیمات خودکار...'),
    ('pulsar.function.onboarding.provision_complete', 'en', 'Automatic setup completed.'),
    ('pulsar.function.onboarding.provision_complete', 'fa', 'تنظیمات خودکار انجام شد.'),
    ('pulsar.function.onboarding.provision_outputs', 'en', 'Output Configurations'),
    ('pulsar.function.onboarding.provision_outputs', 'fa', 'پیکربندی‌های خروجی'),
    ('pulsar.function.onboarding.provision_bindings', 'en', 'Panel Bindings'),
    ('pulsar.function.onboarding.provision_bindings', 'fa', 'اتصال پارامترهای پنل'),
    ('pulsar.function.onboarding.created', 'en', 'created'),
    ('pulsar.function.onboarding.created', 'fa', 'ایجادشده'),
    ('pulsar.function.onboarding.unchanged', 'en', 'unchanged'),
    ('pulsar.function.onboarding.unchanged', 'fa', 'بدون تغییر'),
    ('pulsar.function.onboarding.unresolved', 'en', 'unresolved'),
    ('pulsar.function.onboarding.unresolved', 'fa', 'حل‌نشده'),
    ('pulsar.function.onboarding.provision_unresolved_details', 'en', 'Unresolved provisioning items'),
    ('pulsar.function.onboarding.provision_unresolved_details', 'fa', 'موارد حل‌نشده در تنظیمات خودکار'),
    ('pulsar.function.onboarding.select_source_type', 'en', 'Select a source type'),
    ('pulsar.function.onboarding.select_source_type', 'fa', 'نوع منبع را انتخاب کنید')
ON CONFLICT (item_code, language_code) DO NOTHING;
