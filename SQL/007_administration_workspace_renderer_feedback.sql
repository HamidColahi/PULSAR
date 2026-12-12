-- ============================================================
-- PULSAR Administration Workspace Renderer Availability Translations
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Adds localized feedback when Renderer administration has no pages
-- in the caller's separately authorized grant scope.
-- ============================================================

BEGIN;

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    (
        'administration.rendererNoPages',
        'en',
        'No pages are currently available within your Renderer administration scope.'
    ),
    (
        'administration.rendererNoPages',
        'fa',
        'در محدوده مجوز مدیریتی Renderer شما، در حال حاضر صفحه‌ای در دسترس نیست.'
    )
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text;

COMMIT;
