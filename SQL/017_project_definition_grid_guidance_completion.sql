-- ============================================================
-- Project Definition Grid Component Guidance completion instruction
-- Appends the Colony Inception next-step instruction to Persian Grid guidance.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

UPDATE pulsar.translation_dictionary
SET translated_text = CONCAT(
    RTRIM(translated_text),
    E'\n\n',
    '**پس از پایان تعریف پروژه، برای ادامه مراحل تحلیل و توسعه، کلید «آغاز شکل‌گیری Colony» را بزنید.**'
)
WHERE item_code = 'dw_t_cln_project_grid.list.page_t_cln_project_grid'
  AND language_code = 'fa'
  AND POSITION(
      'آغاز شکل‌گیری Colony' IN COALESCE(translated_text, '')
  ) = 0;

COMMIT;
