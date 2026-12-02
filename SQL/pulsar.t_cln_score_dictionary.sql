-- Dictionary titles for Colony scoring tables.
-- Version: 1.0 | Date: 2026-12-02
-- Run after pulsar.t_cln_score_definition.sql and pulsar.t_cln_score_ledger.sql.

BEGIN;

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text, context_type, owner_column_table, form_name)
VALUES
    ('pulsar.t_cln_score_definition', 'en', 'Colony Score Definitions', 'TABLE', 't_cln_score_definition', 't_cln_score_definition'),
    ('pulsar.t_cln_score_definition', 'fa', 'تعاریف امتیازدهی کلونی', 'TABLE', 't_cln_score_definition', 't_cln_score_definition'),
    ('pulsar.t_cln_score_ledger', 'en', 'Colony Contribution Score Ledger', 'TABLE', 't_cln_score_ledger', 't_cln_score_ledger'),
    ('pulsar.t_cln_score_ledger', 'fa', 'دفتر ثبت تغییرات امتیاز مشارکت کلونی', 'TABLE', 't_cln_score_ledger', 't_cln_score_ledger')
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;

-- Verification: each scoring table must have EN and FA titles.
SELECT item_code, language_code, translated_text, context_type,
       owner_column_table, form_name
FROM pulsar.translation_dictionary
WHERE item_code IN (
    'pulsar.t_cln_score_definition',
    'pulsar.t_cln_score_ledger'
)
ORDER BY item_code, language_code;
