/*
File: PULSAR/SQL/colony_guidance_access.sql
Description: Permission catalog and translations for context-aware Colony Guidance
Change Date: 2026-12-03 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
*/

SET pulsar.log_user = '50b693d7-c4a6-4a77-8b40-482651930f2a';
SET pulsar.log_ip = '127.0.0.1';

BEGIN;

INSERT INTO pulsar.t_permission (
    permission_code,
    permission_title,
    page_key,
    scope_type,
    scope_key,
    subsystem_key,
    permission_desc,
    is_active
)
SELECT
    'COLONY.GUIDANCE.VIEW',
    'View Colony Development Guidance',
    NULL,
    'SYSTEM',
    NULL,
    NULL,
    'Allows the user to open and view the context-aware Colony development guidance panel on authorized Colony pages.',
    TRUE
WHERE NOT EXISTS (
    SELECT 1
    FROM pulsar.t_permission
    WHERE permission_code = 'COLONY.GUIDANCE.VIEW'
);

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
        ('pulsar.colony.guidance.open', 'en', 'Colony Guidance'),
        ('pulsar.colony.guidance.open', 'fa', 'راهنمای Colony'),
        ('pulsar.colony.guidance.close', 'en', 'Close'),
        ('pulsar.colony.guidance.close', 'fa', 'بستن'),
        ('pulsar.colony.guidance.assessment', 'en', 'Methodology Assessment'),
        ('pulsar.colony.guidance.assessment', 'fa', 'ارزیابی روش‌شناسی'),
        ('pulsar.colony.guidance.summary', 'en', 'Backlog Summary'),
        ('pulsar.colony.guidance.summary', 'fa', 'خلاصه Backlog'),
        ('pulsar.colony.guidance.item_count', 'en', 'PB Items'),
        ('pulsar.colony.guidance.item_count', 'fa', 'تعداد آیتم‌های PB'),
        ('pulsar.colony.guidance.mapping', 'en', 'Mapping'),
        ('pulsar.colony.guidance.mapping', 'fa', 'تطبیق'),
        ('pulsar.colony.guidance.not_applicable', 'en', 'Not applicable'),
        ('pulsar.colony.guidance.not_applicable', 'fa', 'قابل اعمال نیست'),
        ('pulsar.colony.guidance.actions', 'en', 'Recommended Actions'),
        ('pulsar.colony.guidance.actions', 'fa', 'اقدامات پیشنهادی'),
        ('pulsar.colony.guidance.warnings', 'en', 'Warnings'),
        ('pulsar.colony.guidance.warnings', 'fa', 'هشدارها'),
        ('pulsar.colony.guidance.read_only_notice', 'en', 'Guidance evaluation is read-only. No data was changed by this request.'),
        ('pulsar.colony.guidance.read_only_notice', 'fa', 'ارزیابی راهنمایی فقط‌خواندنی است و این درخواست هیچ داده‌ای را تغییر نداده است.'),
        ('pulsar.colony.guidance.empty', 'en', 'No guidance data is available for this context.'),
        ('pulsar.colony.guidance.empty', 'fa', 'برای این زمینه اطلاعات راهنمایی در دسترس نیست.')
) AS source(item_code, language_code, translated_text)
WHERE NOT EXISTS (
    SELECT 1
    FROM pulsar.translation_dictionary AS existing
    WHERE existing.item_code = source.item_code
      AND existing.language_code = source.language_code
);

COMMIT;
