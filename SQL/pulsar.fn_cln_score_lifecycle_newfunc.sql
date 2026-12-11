-- NewFunc registration for Colony score lifecycle functions.
-- Version: 1.1 | Date: 2026-12-11
-- Run after pulsar.fn_cln_score_lifecycle.sql has been installed.
-- Installed source is captured from pg_proc; source changes require explicit versioning.

BEGIN;

DO $newfunc$
DECLARE
    r record;
    v_oid oid;
    v_source text;
    v_return_type text;
    v_existing_source text;
    v_existing_version integer;
    v_existing_state varchar(20);
    v_existing_active boolean;
BEGIN
    FOR r IN
        SELECT *
        FROM (VALUES
            (
                'fn_cln_score_resolve_table1',
                'pulsar.fn_cln_score_resolve_table1(text,text,text,text)',
                'SELECT * FROM pulsar.fn_cln_score_resolve_table1(:backlog, :inquiry, :event, :reaction);',
                'Resolve a Table_1 record mapping to its active versioned Colony score definition.',
                'Looks up the exact backlog, inquiry, event, and reaction tuple in pulsar.table_1 and derives its stable score code. Insert/Create rules require an active score definition; Update rules return a zero-score classification without requiring a score definition.',
                '[{"name":"p_backlog","type":"text","mode":"IN"},{"name":"p_inquiry","type":"text","mode":"IN"},{"name":"p_event","type":"text","mode":"IN"},{"name":"p_reaction","type":"text","mode":"IN"}]'::jsonb,
                '{"columns":[{"name":"c_score_id","type":"bigint"},{"name":"c_score_code","type":"varchar(80)"},{"name":"c_score_value","type":"numeric(12,2)"},{"name":"c_score_action","type":"text"}]}'::jsonb
            ),
            (
                'fn_cln_score_assign_pb_base',
                'pulsar.fn_cln_score_assign_pb_base()',
                'TRIGGER: BEFORE INSERT ON pulsar.t_cln_product_backlog',
                'Assign the active Table_1 score definition to a new Product Backlog record.',
                'Trigger function that assigns a score definition only to Insert or (Create) PB products; Update work products remain valid planning records with zero initial score and no score definition.',
                '[]'::jsonb,
                '{"trigger_table":"pulsar.t_cln_product_backlog","timing":"BEFORE INSERT","level":"ROW","returns":"trigger"}'::jsonb
            ),
            (
                'fn_cln_score_assign_sb_base',
                'pulsar.fn_cln_score_assign_sb_base()',
                'TRIGGER: BEFORE INSERT ON pulsar.t_cln_sprint_backlog',
                'Assign the active Table_1 score definition to a new Sprint Backlog record.',
                'Trigger function that assigns a score definition only to Insert SB products; Update work products remain valid planning records with zero initial score and no score definition.',
                '[]'::jsonb,
                '{"trigger_table":"pulsar.t_cln_sprint_backlog","timing":"BEFORE INSERT","level":"ROW","returns":"trigger"}'::jsonb
            ),
            (
                'fn_cln_score_post_pb_ownership',
                'pulsar.fn_cln_score_post_pb_ownership()',
                'TRIGGER: AFTER INSERT OR UPDATE OF c_pb_owner_id ON pulsar.t_cln_product_backlog',
                'Post PB ownership contribution and attribute existing eligible SB contributions to the PB owner.',
                'Trigger function that posts an Insert PB base contribution, when applicable, and eligible existing Insert SB contributions to the first PB owner. Update-only PB planning records receive no creation score. Ownership release or reassignment remains blocked until a dedicated reversal workflow exists. Ledger posting is idempotent and transactional.',
                '[]'::jsonb,
                '{"trigger_table":"pulsar.t_cln_product_backlog","timing":"AFTER INSERT OR UPDATE OF c_pb_owner_id","level":"ROW","returns":"trigger","ledger_event_types":["OWNERSHIP_CLAIM"]}'::jsonb
            ),
            (
                'fn_cln_score_post_sb_creation',
                'pulsar.fn_cln_score_post_sb_creation()',
                'TRIGGER: AFTER INSERT ON pulsar.t_cln_sprint_backlog',
                'Update the parent PB score and credit a newly created SB contribution to its PB owner.',
                'Trigger function that locks the parent PB and recomputes its aggregate score. It posts an SB creation contribution only when the new SB record has an Insert-rule score definition; Update-only planning records remain unscored until a completion-scoring workflow is defined.',
                '[]'::jsonb,
                '{"trigger_table":"pulsar.t_cln_sprint_backlog","timing":"AFTER INSERT","level":"ROW","returns":"trigger","ledger_event_types":["SB_ITEM_CREATED"]}'::jsonb
            )
        ) AS x(function_name, function_signature, call_template, description, documentation, parameter_definition, output_definition)
    LOOP
        v_oid := to_regprocedure(r.function_signature);

        IF v_oid IS NULL THEN
            RAISE EXCEPTION 'NewFunc cannot register missing installed function: %', r.function_signature;
        END IF;

        v_source := pg_get_functiondef(v_oid);
        SELECT pg_get_function_result(v_oid)
        INTO v_return_type;

        SELECT source_code, version, state, is_active
        INTO v_existing_source, v_existing_version, v_existing_state, v_existing_active
        FROM pulsar.t_function_definition
        WHERE function_name = r.function_name
        FOR UPDATE;

        IF FOUND THEN
            UPDATE pulsar.t_function_definition
            SET schema_name = 'pulsar',
                source_code = v_source,
                call_template = r.call_template,
                description = r.description,
                documentation = r.documentation,
                return_type = v_return_type,
                parameter_definition = r.parameter_definition,
                output_definition = r.output_definition,
                version = CASE
                    WHEN v_existing_source IS DISTINCT FROM v_source
                        THEN v_existing_version + 1
                    ELSE v_existing_version
                END,
                updated_by = 'PULSAR',
                updated_at = CURRENT_TIMESTAMP
            WHERE function_name = r.function_name;
        ELSE
            INSERT INTO pulsar.t_function_definition
            (
                function_name, schema_name, source_code, call_template,
                description, documentation, return_type, state, version,
                is_active, created_by, created_at, updated_by, updated_at,
                parameter_definition, output_definition
            )
            VALUES
            (
                r.function_name, 'pulsar', v_source, r.call_template,
                r.description, r.documentation, v_return_type, 'TEST', 1,
                false, 'PULSAR-COLONY', CURRENT_TIMESTAMP,
                'PULSAR-COLONY', CURRENT_TIMESTAMP,
                r.parameter_definition, r.output_definition
            );
        END IF;
    END LOOP;
END;
$newfunc$;

-- Register bilingual function titles.
INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text, context_type, owner_column_table, form_name)
VALUES
    ('pulsar.fn_cln_score_resolve_table1', 'en', 'Resolve Colony Table_1 Score Rule', 'FUNCTION', 't_function_definition', 'fn_cln_score_resolve_table1'),
    ('pulsar.fn_cln_score_resolve_table1', 'fa', 'بازیابی قاعده امتیازدهی از جدول یک کلونی', 'FUNCTION', 't_function_definition', 'fn_cln_score_resolve_table1'),
    ('pulsar.fn_cln_score_assign_pb_base', 'en', 'Assign Product Backlog Base Score', 'FUNCTION', 't_function_definition', 'fn_cln_score_assign_pb_base'),
    ('pulsar.fn_cln_score_assign_pb_base', 'fa', 'تخصیص امتیاز پایه به رکورد بک‌لاگ محصول', 'FUNCTION', 't_function_definition', 'fn_cln_score_assign_pb_base'),
    ('pulsar.fn_cln_score_assign_sb_base', 'en', 'Assign Sprint Backlog Base Score', 'FUNCTION', 't_function_definition', 'fn_cln_score_assign_sb_base'),
    ('pulsar.fn_cln_score_assign_sb_base', 'fa', 'تخصیص امتیاز پایه به رکورد بک‌لاگ اسپرینت', 'FUNCTION', 't_function_definition', 'fn_cln_score_assign_sb_base'),
    ('pulsar.fn_cln_score_post_pb_ownership', 'en', 'Post Product Backlog Ownership Score', 'FUNCTION', 't_function_definition', 'fn_cln_score_post_pb_ownership'),
    ('pulsar.fn_cln_score_post_pb_ownership', 'fa', 'ثبت امتیاز مالکیت بک‌لاگ محصول', 'FUNCTION', 't_function_definition', 'fn_cln_score_post_pb_ownership'),
    ('pulsar.fn_cln_score_post_sb_creation', 'en', 'Post Sprint Backlog Creation Score', 'FUNCTION', 't_function_definition', 'fn_cln_score_post_sb_creation'),
    ('pulsar.fn_cln_score_post_sb_creation', 'fa', 'ثبت امتیاز ایجاد آیتم بک‌لاگ اسپرینت', 'FUNCTION', 't_function_definition', 'fn_cln_score_post_sb_creation')
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;

-- Verification: all five installed functions must be registered with TEST/DRAFT lifecycle state.
SELECT
    function_name, schema_name, return_type, state, version, is_active,
    parameter_definition, output_definition
FROM pulsar.t_function_definition
WHERE schema_name = 'pulsar'
  AND function_name IN (
      'fn_cln_score_resolve_table1',
      'fn_cln_score_assign_pb_base',
      'fn_cln_score_assign_sb_base',
      'fn_cln_score_post_pb_ownership',
      'fn_cln_score_post_sb_creation'
  )
ORDER BY function_name;

-- Verification: each function must have both EN and FA titles.
SELECT item_code, language_code, translated_text
FROM pulsar.translation_dictionary
WHERE item_code IN (
    'pulsar.fn_cln_score_resolve_table1',
    'pulsar.fn_cln_score_assign_pb_base',
    'pulsar.fn_cln_score_assign_sb_base',
    'pulsar.fn_cln_score_post_pb_ownership',
    'pulsar.fn_cln_score_post_sb_creation'
)
ORDER BY item_code, language_code;
