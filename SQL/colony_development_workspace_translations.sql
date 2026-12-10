-- ===============================================
-- PULSAR Colony Development Workspace Translations
-- Purpose: Localize the unified Colony guidance and PB analysis workspace.
-- Modified: 2026-12-11 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('pulsar.colony.workspace.open', 'en', 'Colony Development Workspace'),
    ('pulsar.colony.workspace.open', 'fa', 'محیط توسعه Colony'),
    ('pulsar.colony.workspace.guidance', 'en', 'Development Guidance'),
    ('pulsar.colony.workspace.guidance', 'fa', 'راهنمای توسعه'),
    ('pulsar.colony.workspace.analysis', 'en', 'PB Analysis & Pali'),
    ('pulsar.colony.workspace.analysis', 'fa', 'تحلیل PB و Pali'),
    ('pulsar.colony.workspace.analysis_description', 'en', 'Run the registered Colony guidance Panel Function for the selected Product Backlog. Its configured output and Pali Analyst are displayed below.'),
    ('pulsar.colony.workspace.analysis_description', 'fa', 'فانکشن راهنمای Colony را برای Product Backlog انتخاب‌شده اجرا کنید. خروجی پیکربندی‌شده و تحلیلگر Pali در ادامه نمایش داده می‌شوند.'),
    ('pulsar.colony.workspace.run_function', 'en', 'Run Colony Guidance Function'),
    ('pulsar.colony.workspace.run_function', 'fa', 'اجرای فانکشن راهنمای Colony'),
    ('pulsar.colony.workspace.no_pb_selected', 'en', 'Select a Product Backlog first.'),
    ('pulsar.colony.workspace.no_pb_selected', 'fa', 'ابتدا یک Product Backlog انتخاب کنید.'),
    ('pulsar.colony.workspace.select_grid_record', 'en', 'Select a Grid record to execute this Panel Function.'),
    ('pulsar.colony.workspace.select_grid_record', 'fa', 'برای اجرای این Panel Function ابتدا یک رکورد از Grid انتخاب کنید.'),
    ('pulsar.colony.workspace.function_unavailable', 'en', 'The registered Colony Guidance Panel Function is not available for this Cartable or user.'),
    ('pulsar.colony.workspace.function_unavailable', 'fa', 'فانکشن راهنمای Colony برای این Cartable یا کاربر ثبت نشده یا مجوز اجرای آن در دسترس نیست.'),
    ('pulsar.colony.workspace.analysis_empty', 'en', 'Run the Colony Guidance Function to load its structured report and Pali Analyst.'),
    ('pulsar.colony.workspace.analysis_empty', 'fa', 'برای دریافت گزارش ساخت‌یافته و تحلیلگر Pali، فانکشن راهنمای Colony را اجرا کنید.')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;
