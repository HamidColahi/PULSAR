/*
File: PULSAR/SQL/colony_guidance_translation.sql
Description: English and Persian labels for the Colony developer guidance panel
Change Date: 2026-12-02 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
*/

INSERT INTO pulsar.translation_dictionary (
    item_code,
    language_code,
    translated_text
)
SELECT
    source.item_code,
    source.language_code,
    source.translated_text
FROM (
    VALUES
        ('pulsar.colony.guidance.title', 'en', 'Colony Development Guidance'),
        ('pulsar.colony.guidance.title', 'fa', 'راهنمای توسعه کلونی'),
        ('pulsar.colony.guidance.subtitle', 'en', 'Guidance is generated from the authoritative Colony function.'),
        ('pulsar.colony.guidance.subtitle', 'fa', 'راهنمایی بر اساس تابع مرجع کلونی تولید می‌شود.'),
        ('pulsar.colony.guidance.refresh', 'en', 'Refresh'),
        ('pulsar.colony.guidance.refresh', 'fa', 'به‌روزرسانی'),
        ('pulsar.colony.guidance.loading', 'en', 'Evaluating Colony guidance...'),
        ('pulsar.colony.guidance.loading', 'fa', 'در حال ارزیابی راهنمای کلونی...'),
        ('pulsar.colony.guidance.select_pb', 'en', 'Select a Product Backlog item to inspect its Colony rule'),
        ('pulsar.colony.guidance.select_pb', 'fa', 'برای بررسی قانون کلونی، یک رکورد از بک‌لاگ محصول انتخاب کنید'),
        ('pulsar.colony.guidance.selected', 'en', 'Selected'),
        ('pulsar.colony.guidance.selected', 'fa', 'انتخاب‌شده'),
        ('pulsar.colony.guidance.review', 'en', 'Review'),
        ('pulsar.colony.guidance.review', 'fa', 'بررسی'),
        ('pulsar.colony.guidance.rule_row', 'en', 'Table 1 · Row'),
        ('pulsar.colony.guidance.rule_row', 'fa', 'جدول ۱ · ردیف'),
        ('pulsar.colony.guidance.processing', 'en', 'Processing...'),
        ('pulsar.colony.guidance.processing', 'fa', 'در حال اجرا...'),
        ('pulsar.colony.guidance.select_execute', 'en', 'Select and create record'),
        ('pulsar.colony.guidance.select_execute', 'fa', 'انتخاب و ایجاد رکورد'),
        ('pulsar.colony.guidance.review_only', 'en', 'Review only — no record creation action is defined.'),
        ('pulsar.colony.guidance.review_only', 'fa', 'صرفاً جهت بررسی — اقدام ایجاد رکورد تعریف نشده است.'),
        ('pulsar.colony.guidance.no_action', 'en', 'No actionable option is currently proposed by the Colony guidance function.'),
        ('pulsar.colony.guidance.no_action', 'fa', 'در حال حاضر تابع راهنمای کلونی گزینه اجرایی ارائه نکرده است.'),
        ('pulsar.colony.guidance.select_inception', 'en', 'Select the Inception PB item above to evaluate its next Table 1 transition.'),
        ('pulsar.colony.guidance.select_inception', 'fa', 'برای ارزیابی مرحله بعدی جدول ۱، رکورد Inception را در بالا انتخاب کنید.'),
        ('pulsar.colony.guidance.confirm', 'en', 'Execute the selected Colony action:'),
        ('pulsar.colony.guidance.confirm', 'fa', 'اقدام انتخاب‌شده کلونی اجرا شود:')
) AS source(item_code, language_code, translated_text)
WHERE NOT EXISTS (
    SELECT 1
    FROM pulsar.translation_dictionary AS existing
    WHERE existing.item_code = source.item_code
      AND existing.language_code = source.language_code
);
