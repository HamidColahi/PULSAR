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
    ('renderer.access.grant_note', 'fa', 'مجوز زمانی مؤثر است که قابلیت Renderer صفحه و نوع Renderer هر دو فعال باشند.')
ON CONFLICT (item_code, language_code) DO NOTHING;
