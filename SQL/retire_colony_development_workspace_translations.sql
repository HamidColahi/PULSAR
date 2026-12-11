-- ============================================================
-- File: SQL/retire_colony_development_workspace_translations.sql
-- Description: Remove translations used only by the retired Colony workspace.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Last Modified: 2026-12-11 (Asia/Baku)
-- ============================================================

BEGIN;

DELETE FROM pulsar.translation_dictionary
WHERE item_code LIKE 'pulsar.colony.workspace.%';

COMMIT;

-- Verification
SELECT item_code, language_code
FROM pulsar.translation_dictionary
WHERE item_code LIKE 'pulsar.colony.workspace.%'
ORDER BY item_code, language_code;
