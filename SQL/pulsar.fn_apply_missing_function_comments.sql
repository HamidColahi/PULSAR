-- ============================================================
-- PULSAR Function: fn_apply_missing_function_comments
-- File: SQL/pulsar.fn_apply_missing_function_comments.sql
-- Version: 1.0
-- Modified: 2026-12-03 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Install the function, register its installed source through
-- NewFunc, and add bilingual function-title translations.
-- ============================================================

CREATE OR REPLACE FUNCTION pulsar.fn_apply_missing_function_comments
(
    p_schema_name TEXT
)
RETURNS TABLE
(
    function_signature TEXT,
    applied_comment TEXT
)
LANGUAGE plpgsql
VOLATILE
AS $function$
DECLARE
    r RECORD;
BEGIN
    IF NULLIF(BTRIM(p_schema_name), '') IS NULL THEN
        RAISE EXCEPTION 'Schema name is required.';
    END IF;

    IF NOT EXISTS
    (
        SELECT 1
        FROM pg_catalog.pg_namespace n
        WHERE n.nspname = p_schema_name
    ) THEN
        RAISE EXCEPTION 'Schema "%" does not exist.', p_schema_name;
    END IF;

    FOR r IN
        SELECT
            p.oid::pg_catalog.regprocedure::TEXT AS function_signature,
            p.oid AS function_oid,
            fd.description
        FROM pg_catalog.pg_proc p
        INNER JOIN pg_catalog.pg_namespace n
            ON n.oid = p.pronamespace
        INNER JOIN pulsar.t_function_definition fd
            ON fd.schema_name = n.nspname
           AND fd.function_name = p.proname
        WHERE n.nspname = p_schema_name
          AND p.prokind = 'f'
          AND NULLIF(BTRIM(fd.description), '') IS NOT NULL
          AND NULLIF(
                BTRIM(pg_catalog.obj_description(p.oid, 'pg_proc')),
                ''
              ) IS NULL
        ORDER BY
            p.proname,
            pg_catalog.pg_get_function_identity_arguments(p.oid)
    LOOP
        EXECUTE pg_catalog.format(
            'COMMENT ON FUNCTION %s IS %L',
            r.function_signature,
            r.description
        );

        function_signature := r.function_signature;
        applied_comment := r.description;
        RETURN NEXT;
    END LOOP;

    RETURN;
END;
$function$;

ALTER FUNCTION pulsar.fn_apply_missing_function_comments(TEXT)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_apply_missing_function_comments(TEXT)
IS 'Applies missing PostgreSQL function comments from matching PULSAR function descriptions. It only updates functions without an existing non-empty comment and never overwrites an existing comment.';

-- ============================================================
-- NewFunc registration
-- ============================================================

BEGIN;

DO $newfunc$
DECLARE
    v_function_name CONSTANT TEXT := 'fn_apply_missing_function_comments';
    v_schema_name CONSTANT TEXT := 'pulsar';
    v_signature CONSTANT TEXT :=
        'pulsar.fn_apply_missing_function_comments(text)';
    v_call_template CONSTANT TEXT :=
        'SELECT * FROM pulsar.fn_apply_missing_function_comments(:p_schema_name);';
    v_description CONSTANT TEXT :=
        'Apply missing PostgreSQL function comments from descriptions stored in the PULSAR function repository.';
    v_documentation CONSTANT TEXT :=
        'Scans ordinary PostgreSQL functions (pg_proc.prokind = f) in the requested schema. For each function with a matching schema_name and function_name entry in pulsar.t_function_definition, it reads description and checks the PostgreSQL object comment. If the comment is NULL or blank and the repository description is non-empty, it executes COMMENT ON FUNCTION using the exact function identity and returns the signature and applied comment. Existing non-empty comments are never overwritten. Functions without a matching repository record or usable description are skipped. Because t_function_definition currently identifies functions by schema_name and function_name rather than overload signature, the same stored description is applied to every undocumented overload with that name.';
    v_parameter_definition CONSTANT JSONB :=
        '[{"name":"p_schema_name","type":"text","mode":"IN","required":true}]'::JSONB;
    v_output_definition CONSTANT JSONB :=
        '{"contract_version":1,"kind":"collection","data_type":"table","nullable":false,"schema":{"columns":[{"name":"function_signature","type":"text"},{"name":"applied_comment","type":"text"}]}}'::JSONB;
    v_oid OID;
    v_source TEXT;
    v_return_type TEXT;
    v_existing_source TEXT;
    v_existing_schema TEXT;
    v_existing_version INTEGER;
BEGIN
    v_oid := pg_catalog.to_regprocedure(v_signature);

    IF v_oid IS NULL THEN
        RAISE EXCEPTION
            'NewFunc cannot register missing installed function: %',
            v_signature;
    END IF;

    v_source := pg_catalog.pg_get_functiondef(v_oid);
    v_return_type := pg_catalog.pg_get_function_result(v_oid);

    SELECT
        fd.source_code,
        fd.schema_name,
        fd.version
    INTO
        v_existing_source,
        v_existing_schema,
        v_existing_version
    FROM pulsar.t_function_definition fd
    WHERE fd.function_name = v_function_name
    FOR UPDATE;

    IF FOUND THEN
        IF v_existing_schema <> v_schema_name THEN
            RAISE EXCEPTION
                'NewFunc identity conflict: % is already registered under schema %.',
                v_function_name,
                v_existing_schema;
        END IF;

        IF v_existing_source IS DISTINCT FROM v_source THEN
            RAISE EXCEPTION
                'Installed source for %.% differs from its repository record (version %). Explicit versioning is required; no overwrite performed.',
                v_schema_name,
                v_function_name,
                v_existing_version;
        END IF;

        UPDATE pulsar.t_function_definition
        SET
            call_template = v_call_template,
            description = v_description,
            documentation = v_documentation,
            return_type = v_return_type,
            parameter_definition = v_parameter_definition,
            output_definition = v_output_definition,
            updated_by = CURRENT_USER,
            updated_at = CURRENT_TIMESTAMP
        WHERE function_name = v_function_name;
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
            output_definition
        )
        VALUES
        (
            v_function_name,
            v_schema_name,
            v_source,
            v_call_template,
            v_description,
            v_documentation,
            v_return_type,
            'DRAFT',
            1,
            FALSE,
            CURRENT_USER,
            CURRENT_TIMESTAMP,
            CURRENT_USER,
            CURRENT_TIMESTAMP,
            v_parameter_definition,
            v_output_definition
        );
    END IF;
END;
$newfunc$;

-- Register the function title in English and Persian.
INSERT INTO pulsar.translation_dictionary
(
    item_code,
    language_code,
    translated_text,
    context_type,
    owner_column_table,
    form_name
)
VALUES
(
    'pulsar.fn_apply_missing_function_comments',
    'en',
    'Apply Missing PostgreSQL Function Comments',
    'FUNCTION',
    't_function_definition',
    'fn_apply_missing_function_comments'
),
(
    'pulsar.fn_apply_missing_function_comments',
    'fa',
    'ثبت کامنت توابع ثبت‌شده فاقد کامنت PostgreSQL',
    'FUNCTION',
    't_function_definition',
    'fn_apply_missing_function_comments'
)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

COMMIT;

-- ============================================================
-- NewFunc verification
-- ============================================================

SELECT
    function_name,
    schema_name,
    return_type,
    state,
    version,
    is_active,
    parameter_definition,
    output_definition
FROM pulsar.t_function_definition
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_apply_missing_function_comments';

SELECT
    item_code,
    language_code,
    translated_text
FROM pulsar.translation_dictionary
WHERE item_code = 'pulsar.fn_apply_missing_function_comments'
ORDER BY language_code;

SELECT
    p.oid::pg_catalog.regprocedure AS function_signature,
    pg_catalog.obj_description(p.oid, 'pg_proc') AS function_comment
FROM pg_catalog.pg_proc p
JOIN pg_catalog.pg_namespace n
    ON n.oid = p.pronamespace
WHERE n.nspname = 'pulsar'
  AND p.proname = 'fn_apply_missing_function_comments';

-- Usage:
-- SELECT *
-- FROM pulsar.fn_apply_missing_function_comments('pulsar');
