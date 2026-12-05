-- ===============================================
-- PULSAR Renderer UI translations
-- Modified: 2026-12-05 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('renderer.loading', 'en', 'Loading available formats...'),
    ('renderer.loading', 'fa', 'در حال بارگذاری قالب‌های خروجی...'),
    ('renderer.no_available_formats', 'en', 'No available formats'),
    ('renderer.no_available_formats', 'fa', 'هیچ قالب خروجی در دسترس نیست'),
    ('renderer.access.management', 'en', 'Renderer Access Management'),
    ('renderer.access.management', 'fa', 'مدیریت دسترسی Renderer'),
    ('renderer.access.refresh', 'en', 'Refresh'),
    ('renderer.access.refresh', 'fa', 'بازخوانی'),
    ('renderer.access.close', 'en', 'Close'),
    ('renderer.access.close', 'fa', 'بستن'),
    ('renderer.access.loading', 'en', 'Loading Renderer access...'),
    ('renderer.access.loading', 'fa', 'در حال بارگذاری دسترسی‌های Renderer...'),
    ('renderer.access.no_users', 'en', 'No active users have access to this page.'),
    ('renderer.access.no_users', 'fa', 'هیچ کاربر فعالی به این صفحه دسترسی ندارد.'),
    ('renderer.access.user_id', 'en', 'User ID'),
    ('renderer.access.user_id', 'fa', 'شناسه کاربر'),
    ('renderer.access.page_renderer_enabled', 'en', 'Renderer enabled'),
    ('renderer.access.page_renderer_enabled', 'fa', 'Renderer فعال است'),
    ('renderer.access.page_renderer_disabled', 'en', 'Renderer disabled'),
    ('renderer.access.page_renderer_disabled', 'fa', 'Renderer غیرفعال است'),
    ('renderer.access.grant_note', 'en', 'A grant takes effect only when the page Renderer capability and the Renderer type are both active.'),
    ('renderer.access.grant_note', 'fa', 'مجوز زمانی مؤثر است که قابلیت Renderer صفحه و نوع Renderer هر دو فعال باشند.'),
    ('renderer.error.grid_refresh_required', 'en', 'Refresh the Grid before exporting its current result set.'),
    ('renderer.error.grid_refresh_required', 'fa', 'پیش از خروجی گرفتن، گرید را بازخوانی کنید.'),
    ('renderer.error.report_not_ready', 'en', 'The Report Generator export context is not ready.'),
    ('renderer.error.report_not_ready', 'fa', 'زمینه خروجی Report Generator آماده نیست.'),
    ('renderer.error.no_visible_columns', 'en', 'The Grid has no visible columns to export.'),
    ('renderer.error.no_visible_columns', 'fa', 'هیچ ستون قابل‌نمایشی برای خروجی گرفتن وجود ندارد.'),
    ('renderer.error.wait_report', 'en', 'Wait for the Report Generator execution to finish.'),
    ('renderer.error.wait_report', 'fa', 'تا پایان اجرای Report Generator صبر کنید.'),
    ('renderer.error.run_report', 'en', 'Run the Report Generator before exporting its result set.'),
    ('renderer.error.run_report', 'fa', 'پیش از خروجی گرفتن، Report Generator را اجرا کنید.'),
    ('renderer.error.invalid_file', 'en', 'The Renderer returned an invalid file.'),
    ('renderer.error.invalid_file', 'fa', 'فایل خروجی Renderer معتبر نیست.'),
    ('renderer.error.failed', 'en', 'Renderer export failed.'),
    ('renderer.error.failed', 'fa', 'تولید خروجی با Renderer ناموفق بود.')
ON CONFLICT (item_code, language_code) DO NOTHING;
