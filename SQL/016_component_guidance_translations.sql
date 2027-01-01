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
    ('field_guidance.designer.componentTarget', 'fa', 'فرم / گرید'),
    ('field_guidance.designer.subtitle', 'en', 'Create localized, metadata-bound guidance for dynamic Forms, Grids, and fields.'),
    ('field_guidance.designer.subtitle', 'fa', 'برای فرم‌ها، گریدها و فیلدهای پویا، راهنمای چندزبانه و متصل به Metadata تعریف کنید.'),
    ('field_guidance.designer.placeholder', 'en', 'Write guidance in Markdown...'),
    ('field_guidance.designer.placeholder', 'fa', 'راهنما را با قالب Markdown بنویسید...'),
    ('field_guidance.designer.deleteConfirm', 'en', 'Delete this guidance for the selected target and language?'),
    ('field_guidance.designer.deleteConfirm', 'fa', 'راهنمای هدف انتخاب‌شده در زبان موردنظر حذف شود؟')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;
