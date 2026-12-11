-- ============================================================
-- File: SQL/colony_multi_layer_decision_engine_newfunc.sql
-- Description: Register the Colony decision engine functions under the PULSAR NewFunc contract.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Modified: 2026-12-11 (Asia/Baku)
-- ============================================================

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
    v_function_pb_id bigint;
    v_next_state varchar(20);
    v_next_active boolean;
BEGIN
    SELECT c_pb_id
    INTO STRICT v_function_pb_id
    FROM pulsar.t_function_definition
    WHERE schema_name = 'pulsar'
      AND function_name = 'fn_colony_guidance';

    FOR r IN
        SELECT *
        FROM (VALUES
            (
                'fn_colony_guidance',
                'pulsar.fn_colony_guidance(bigint,bigint)',
                'SELECT pulsar.fn_colony_guidance(:p_c_project_id, :p_c_pb_id);',
                'Evaluate Colony project state and return only currently actionable Table 1 PB/SB Insert recommendations with bilingual Markdown guidance.',
                'Active read-only Panel Function. Returns legacy-compatible Inception guidance plus actionable Table 1 PB/SB Insert options, verified Owner work-item context, and English/Persian Markdown guidance. Non-actionable rules are excluded from the developer-facing matrix. It does not create or update PB/SB records.',
                '[
                    {"name":"p_c_project_id","type":"bigint","mode":"IN","required":true,
                     "panel_binding":{"source_type":"SELECTED_RECORD","source_path":"c_project_id","binding_options":{}}},
                    {"name":"p_c_pb_id","type":"bigint","mode":"IN","required":false,"default_expression":"NULL::bigint",
                     "panel_binding":{"source_type":"SELECTED_RECORD","source_path":"c_pb_id","binding_options":{}}}
                ]'::jsonb,
                '{"kind":"document","data_type":"jsonb","description":"Colony structured guidance and decision matrices"}'::jsonb,
                'ACTIVE'::varchar(20),
                true
            ),
            (
                'fn_colony_guidance_legacy',
                'pulsar.fn_colony_guidance_legacy(bigint,bigint)',
                'INTERNAL: invoked only by pulsar.fn_colony_guidance.',
                'Internal compatibility evaluator for the original Colony Inception guidance behavior.',
                'Internal, non-Panel function retained to preserve the established Inception and Primary Usecase guidance contract while the complete Table 1 evaluator is introduced. It must remain disabled for direct Panel execution.',
                '[
                    {"name":"p_c_project_id","type":"bigint","mode":"IN","required":true},
                    {"name":"p_c_pb_id","type":"bigint","mode":"IN","required":false,"default_expression":"NULL::bigint"}
                ]'::jsonb,
                '{"kind":"document","data_type":"jsonb","internal":true}'::jsonb,
                'DISABLED'::varchar(20),
                false
            ),
            (
                'fn_colony_table1_state_matrix',
                'pulsar.fn_colony_table1_state_matrix(bigint,bigint,jsonb)',
                'INTERNAL: invoked only by pulsar.fn_colony_guidance.',
                'Build the deterministic Colony Table 1 rule, dependency, and decision matrices.',
                'Internal, read-only matrix evaluator. It inventories every Table 1 rule, matches exact PB/SB rule tuples against project evidence, reports Owner dependency evidence and unresolved lifecycle semantics, and derives options only from the authoritative guidance result. It never mutates project data and must remain disabled for direct Panel execution.',
                '[
                    {"name":"p_c_project_id","type":"bigint","mode":"IN","required":true},
                    {"name":"p_c_pb_id","type":"bigint","mode":"IN","required":false},
                    {"name":"p_legacy_result","type":"jsonb","mode":"IN","required":true}
                ]'::jsonb,
                '{"kind":"document","data_type":"jsonb","internal":true}'::jsonb,
                'DISABLED'::varchar(20),
                false
            ),
            (
                'fn_colony_create_table1_backlog_item',
                'pulsar.fn_colony_create_table1_backlog_item(bigint,integer,bigint)',
                'INTERNAL: invoked only by the Colony development option selection API.',
                'Create one explicitly selected PB/SB work item from a Colony Table 1 Insert rule.',
                'Internal, non-Panel mutation handler. Revalidates the exact Table 1 Insert rule, project, Owner record, parent PB context, and duplicate state before creating a PB or SB record. It is transaction-owned by the caller and must remain disabled for direct Panel execution.',
                '[
                    {"name":"p_c_project_id","type":"bigint","mode":"IN","required":true},
                    {"name":"p_table1_row_no","type":"integer","mode":"IN","required":true},
                    {"name":"p_c_pb_id","type":"bigint","mode":"IN","required":false,"default_expression":"NULL::bigint"}
                ]'::jsonb,
                '{"kind":"document","data_type":"jsonb","internal":true}'::jsonb,
                'DISABLED'::varchar(20),
                false
            )
        ) AS x(
            function_name,
            function_signature,
            call_template,
            description,
            documentation,
            parameter_definition,
            output_definition,
            target_state,
            target_active
        )
    LOOP
        v_oid := to_regprocedure(r.function_signature);

        IF v_oid IS NULL THEN
            RAISE EXCEPTION
                'NewFunc cannot register missing installed function: %',
                r.function_signature;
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
            v_next_state := CASE
                WHEN r.function_name = 'fn_colony_guidance'
                    THEN v_existing_state
                ELSE 'DISABLED'
            END;
            v_next_active := CASE
                WHEN r.function_name = 'fn_colony_guidance'
                    THEN v_existing_active
                ELSE false
            END;

            UPDATE pulsar.t_function_definition
            SET schema_name = 'pulsar',
                source_code = v_source,
                call_template = r.call_template,
                description = r.description,
                documentation = r.documentation,
                return_type = v_return_type,
                parameter_definition = r.parameter_definition,
                output_definition = r.output_definition,
                state = v_next_state,
                is_active = v_next_active,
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
                function_name,
                schema_name,
                source_code,
                call_template,
                description,
                documentation,
                return_type,
                state,
                version,
                is_active,
                created_by,
                created_at,
                updated_by,
                updated_at,
                parameter_definition,
                output_definition,
                c_pb_id
            )
            VALUES
            (
                r.function_name,
                'pulsar',
                v_source,
                r.call_template,
                r.description,
                r.documentation,
                v_return_type,
                r.target_state,
                1,
                r.target_active,
                'PULSAR',
                CURRENT_TIMESTAMP,
                'PULSAR',
                CURRENT_TIMESTAMP,
                r.parameter_definition,
                r.output_definition,
                v_function_pb_id
            );
        END IF;
    END LOOP;
END;
$newfunc$;

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text, context_type, owner_column_table, form_name)
VALUES
    ('pulsar.fn_colony_guidance', 'en', 'Colony Multi-Layer Decision Engine', 'FUNCTION', 't_function_definition', 'fn_colony_guidance'),
    ('pulsar.fn_colony_guidance', 'fa', 'موتور تصمیم‌گیری چندلایه Colony', 'FUNCTION', 't_function_definition', 'fn_colony_guidance'),
    ('pulsar.fn_colony_guidance_legacy', 'en', 'Legacy Colony Guidance Evaluator (Internal)', 'FUNCTION', 't_function_definition', 'fn_colony_guidance_legacy'),
    ('pulsar.fn_colony_guidance_legacy', 'fa', 'ارزیاب داخلی راهنمای قدیمی Colony', 'FUNCTION', 't_function_definition', 'fn_colony_guidance_legacy'),
    ('pulsar.fn_colony_table1_state_matrix', 'en', 'Colony Table 1 State Matrix (Internal)', 'FUNCTION', 't_function_definition', 'fn_colony_table1_state_matrix'),
    ('pulsar.fn_colony_table1_state_matrix', 'fa', 'ماتریس وضعیت Table 1 در Colony (داخلی)', 'FUNCTION', 't_function_definition', 'fn_colony_table1_state_matrix')
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;

-- Verification: only the public guidance entry point remains active.
SELECT
    function_name,
    state,
    is_active,
    version,
    return_type
FROM pulsar.t_function_definition
WHERE schema_name = 'pulsar'
  AND function_name IN (
      'fn_colony_guidance',
      'fn_colony_guidance_legacy',
      'fn_colony_table1_state_matrix'
  )
ORDER BY function_name;

-- Verification: the public entry point retains explicit Panel bindings.
SELECT
    parameter->>'name' AS parameter_name,
    parameter->'panel_binding'->>'source_type' AS source_type,
    parameter->'panel_binding'->>'source_path' AS source_path
FROM pulsar.t_function_definition AS fd
CROSS JOIN LATERAL jsonb_array_elements(fd.parameter_definition) AS p(parameter)
WHERE fd.schema_name = 'pulsar'
  AND fd.function_name = 'fn_colony_guidance'
ORDER BY parameter->>'name';
