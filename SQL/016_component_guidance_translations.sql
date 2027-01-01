-- ============================================================
-- PULSAR Component Guidance Designer translations
-- Adds localized labels for the shared Form / Grid guidance target.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('component_guidance', 'en', 'Component Guidance'),
    ('component_guidance', 'fa', 'راهنمای کامپوننت'),
    ('field_guidance.designer.target', 'en', 'Guidance target'),
    ('field_guidance.designer.target', 'fa', 'موضوع راهنما'),
    ('field_guidance.designer.fieldTarget', 'en', 'Field'),
    ('field_guidance.designer.fieldTarget', 'fa', 'فیلد'),
    ('field_guidance.designer.componentTarget', 'en', 'Form / Grid'),
    ('field_guidance.designer.componentTarget', 'fa', 'فرم / گرید')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;
