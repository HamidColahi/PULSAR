-- ===============================================
-- Function Output Configuration Synchronizer translations
-- Modified: 2026-12-09 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('PULSAR.FUNCTION.SYNC_OUTPUT_CONFIG', 'en', 'Automatic Function Output Configuration'),
    ('PULSAR.FUNCTION.SYNC_OUTPUT_CONFIG', 'fa', 'پیکربندی خودکار خروجی فانکشن')
ON CONFLICT (item_code, language_code) DO NOTHING;
