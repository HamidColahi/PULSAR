-- ============================================================
-- PULSAR Function: fn_find_undefined_functions
-- File: SQL/pulsar.fn_find_undefined_functions.sql
-- Version: 1.0
-- Modified: 2026-12-03 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Install the diagnostic function, register its installed source
-- through NewFunc, and add bilingual function-title translations.
-- The function performs read-only catalog/repository inspection.
-- ============================================================
drop function pulsar.fn_find_undefined_functions;

CREATE OR REPLACE FUNCTION pulsar.fn_find_undefined_functions
(
    p_schema_name TEXT
)
RETURNS TABLE
(
    function_name TEXT,
    identity_arguments TEXT,
    return_type TEXT,
    source_code TEXT
)
LANGUAGE plpgsql
STABLE
AS $function$
BEGIN
    IF NULLIF(BTRIM(p_schema_name), '') IS NULL THEN
        RAISE EXCEPTION
            'Schema name is required.';
    END IF;

    IF NOT EXISTS
    (
        SELECT 1
        FROM pg_catalog.pg_namespace n
        WHERE n.nspname = p_schema_name
    ) THEN
        RAISE EXCEPTION
            'Schema "%" does not exist.',
            p_schema_name;
    END IF;

    RETURN QUERY
    SELECT
        p.proname::TEXT,
        pg_catalog.pg_get_function_identity_arguments(p.oid)::TEXT,
        pg_catalog.pg_get_function_result(p.oid)::TEXT,
        pg_catalog.pg_get_functiondef(p.oid)::TEXT
    FROM pg_catalog.pg_proc p
    INNER JOIN pg_catalog.pg_namespace n
        ON n.oid = p.pronamespace
    WHERE n.nspname = p_schema_name
      AND p.prokind = 'f'
      AND NOT EXISTS
      (
          SELECT 1
          FROM pulsar.t_function_definition fd
          WHERE fd.schema_name = p_schema_name
            AND fd.function_name = p.proname
      )
    ORDER BY
        p.proname,
        pg_catalog.pg_get_function_identity_arguments(p.oid);
END;
$function$;

ALTER FUNCTION pulsar.fn_find_undefined_functions(TEXT)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_find_undefined_functions(TEXT)
IS 'Lists user-defined PostgreSQL functions in the requested schema that do not have a matching schema_name and function_name entry in the PULSAR function definition repository. Returns each function identity signature, return type, and complete installed source without modifying database metadata. Overload-level registration cannot be distinguished until the function repository adopts a signature-based identity.';

-- ============================================================
-- NewFunc registration
-- ============================================================

BEGIN;

DO $newfunc$
DECLARE
    v_function_name CONSTANT TEXT := 'fn_find_undefined_functions';
    v_schema_name CONSTANT TEXT := 'pulsar';
    v_signature CONSTANT TEXT :=
        'pulsar.fn_find_undefined_functions(text)';
    v_call_template CONSTANT TEXT :=
        'SELECT * FROM pulsar.fn_find_undefined_functions(:p_schema_name);';
    v_description CONSTANT TEXT :=
        'Find PostgreSQL functions in a schema that are not registered in the PULSAR function repository.';
    v_documentation CONSTANT TEXT :=
        'Read-only diagnostic function. Scans pg_proc and pg_namespace for ordinary PostgreSQL functions in the requested schema, then checks pulsar.t_function_definition by schema_name and function_name. Returns the function identity arguments, return type, and installed source code for missing repository entries. The current repository primary key is function_name, so this check does not establish independent registration of individual overloads. Does not include procedures or aggregates and does not modify repository data.';
    v_parameter_definition CONSTANT JSONB :=
        '[{"name":"p_schema_name","type":"text","mode":"IN","required":true}]'::JSONB;
    v_output_definition CONSTANT JSONB :=
        '{"contract_version":1,"kind":"collection","data_type":"table","nullable":false,"schema":{"columns":[{"name":"function_name","type":"text"},{"name":"identity_arguments","type":"text"},{"name":"return_type","type":"text"},{"name":"source_code","type":"text"}]}}'::JSONB;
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
    'pulsar.fn_find_undefined_functions',
    'en',
    'Find Undefined PostgreSQL Functions',
    'FUNCTION',
    't_function_definition',
    'fn_find_undefined_functions'
),
(
    'pulsar.fn_find_undefined_functions',
    'fa',
    'شناسایی فانکشن‌های ثبت‌نشده در مخزن PULSAR',
    'FUNCTION',
    't_function_definition',
    'fn_find_undefined_functions'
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
  AND function_name = 'fn_find_undefined_functions';

SELECT
    item_code,
    language_code,
    translated_text
FROM pulsar.translation_dictionary
WHERE item_code = 'pulsar.fn_find_undefined_functions'
ORDER BY language_code;

-- Usage:
-- SELECT *
-- FROM pulsar.fn_find_undefined_functions('public');
