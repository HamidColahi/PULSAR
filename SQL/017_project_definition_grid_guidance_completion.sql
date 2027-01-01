-- ============================================================
-- Project Definition Grid Component Guidance completion instruction
-- Appends the Colony Inception next-step instruction to Grid guidance
-- in all supported languages.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

-- Persian
UPDATE pulsar.translation_dictionary
SET translated_text = CONCAT(
    RTRIM(translated_text),
    E'\n\n',
    '**پس از پایان تعریف پروژه، برای ادامه مراحل تحلیل و توسعه، کلید «آغاز شکل‌گیری Colony» را بزنید.**'
)
WHERE item_code = 'dw_t_cln_project_grid.list.page_t_cln_project_grid'
  AND language_code = 'fa'
  AND POSITION('آغاز شکل‌گیری Colony' IN COALESCE(translated_text, '')) = 0;

-- English
UPDATE pulsar.translation_dictionary
SET translated_text = CONCAT(
    RTRIM(translated_text),
    E'\n\n',
    '**After completing the project definition, click “Start Colony Formation” to proceed with the analysis and development stages.**'
)
WHERE item_code = 'dw_t_cln_project_grid.list.page_t_cln_project_grid'
  AND language_code = 'en'
  AND POSITION('Start Colony Formation' IN COALESCE(translated_text, '')) = 0;

-- German
UPDATE pulsar.translation_dictionary
SET translated_text = CONCAT(
    RTRIM(translated_text),
    E'\n\n',
    '**Klicken Sie nach Abschluss der Projektdefinition auf „Colony-Bildung starten“, um mit den Analyse- und Entwicklungsphasen fortzufahren.**'
)
WHERE item_code = 'dw_t_cln_project_grid.list.page_t_cln_project_grid'
  AND language_code = 'de'
  AND POSITION('Colony-Bildung starten' IN COALESCE(translated_text, '')) = 0;

-- Arabic
UPDATE pulsar.translation_dictionary
SET translated_text = CONCAT(
    RTRIM(translated_text),
    E'\n\n',
    '**بعد الانتهاء من تعريف المشروع، انقر على «بدء تشكيل Colony» للمتابعة إلى مراحل التحليل والتطوير.**'
)
WHERE item_code = 'dw_t_cln_project_grid.list.page_t_cln_project_grid'
  AND language_code = 'ar'
  AND POSITION('بدء تشكيل Colony' IN COALESCE(translated_text, '')) = 0;

-- Sorani Kurdish
UPDATE pulsar.translation_dictionary
SET translated_text = CONCAT(
    RTRIM(translated_text),
    E'\n\n',
    '**دوای تەواوکردنی پێناسەکردنی پڕۆژە، کلیک لەسەر «دەستپێکردنی پێکهاتەی Colony» بکە بۆ بەردەوامبوون لە قۆناغەکانی شیکردنەوە و گەشەپێدان.**'
)
WHERE item_code = 'dw_t_cln_project_grid.list.page_t_cln_project_grid'
  AND language_code = 'ckb'
  AND POSITION('دەستپێکردنی پێکهاتەی Colony' IN COALESCE(translated_text, '')) = 0;

COMMIT;
