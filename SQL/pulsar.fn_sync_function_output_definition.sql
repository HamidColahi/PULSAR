-- FUNCTION: pulsar.fn_sync_function_output_definition(text)

CREATE OR REPLACE FUNCTION pulsar.fn_sync_function_output_definition(
	p_function_name text)
    RETURNS jsonb
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_schema_name text;
    v_source_code text;
    v_returns_clause text;
    v_return_type text;
    v_data_type text;
    v_kind text;
    v_match text[];
    v_definition jsonb;
    v_existing_definition jsonb;
    v_schema_definition jsonb;
    v_nullable boolean := true;
BEGIN
    IF NULLIF(BTRIM(p_function_name), '') IS NULL THEN
        RAISE EXCEPTION 'Function name is required';
    END IF;

    SELECT
        fd.schema_name,
        fd.source_code,
        COALESCE(fd.output_definition, '{}'::jsonb)
    INTO
        v_schema_name,
        v_source_code,
        v_existing_definition
    FROM pulsar.t_function_definition fd
    WHERE fd.function_name = p_function_name;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Function "%" was not found in pulsar.t_function_definition',
            p_function_name;
    END IF;

    IF NULLIF(BTRIM(v_source_code), '') IS NULL THEN
        RAISE EXCEPTION
            'Source code is empty for function "%"',
            p_function_name;
    END IF;

    /*
     * Extract the text following RETURNS, then remove the function
     * definition suffix beginning at LANGUAGE or AS.
     *
     * Keeping extraction and suffix removal separate avoids allowing
     * the regular-expression engine to backtrack into the function
     * language clause (for example, "jsonb LANGUAGE plpgsql").
     * Supported declarations include scalar, SETOF, TABLE and void.
     */
    v_match := regexp_match(
        v_source_code,
        '(?is)\\mRETURNS[[:space:]]+(.+)'
    );

    IF v_match IS NULL THEN
        RAISE EXCEPTION
            'Could not extract RETURNS clause for function "%"',
            p_function_name;
    END IF;

    v_returns_clause := BTRIM(
        regexp_replace(
            v_match[1],
            '(?is)[[:space:]]+\\m(LANGUAGE|AS)\\M.*',
            ''
        )
    );

    IF v_returns_clause = BTRIM(v_match[1]) THEN
        RAISE EXCEPTION
            'Could not identify the end of the RETURNS clause for function "%"',
            p_function_name;
    END IF;

    v_return_type := regexp_replace(
        v_returns_clause,
        '[[:space:]]+',
        ' ',
        'g'
    );

    IF UPPER(v_return_type) LIKE 'SETOF %' THEN
        v_data_type := BTRIM(
            SUBSTRING(v_return_type FROM 7)
        );
        v_kind := 'collection';

    ELSIF UPPER(v_return_type) LIKE 'TABLE(%' THEN
        v_data_type := 'table';
        v_kind := 'collection';

    ELSIF LOWER(v_return_type) = 'record' THEN
        v_data_type := 'record';
        v_kind := 'collection';

    ELSIF LOWER(v_return_type) = 'void' THEN
        v_data_type := 'void';
        v_kind := 'none';
        v_nullable := false;

    ELSIF LOWER(v_return_type) IN ('json', 'jsonb') THEN
        v_data_type := LOWER(v_return_type);
        v_kind := 'document';

    ELSE
        v_data_type := v_return_type;
        v_kind := 'scalar';
    END IF;

    /*
     * Preserve an explicitly defined JSON Schema.
     * This function does not guess object properties from source code.
     */
    v_schema_definition := v_existing_definition -> 'schema';

    v_definition := jsonb_build_object(
        'contract_version', 1,
        'kind', v_kind,
        'data_type', v_data_type,
        'nullable', v_nullable
    );

    IF jsonb_typeof(v_schema_definition) = 'object' THEN
        v_definition := v_definition || jsonb_build_object(
            'schema',
            v_schema_definition
        );
    END IF;

    UPDATE pulsar.t_function_definition
    SET
        output_definition = v_definition,
        updated_by = CURRENT_USER,
        updated_at = CURRENT_TIMESTAMP
    WHERE schema_name = v_schema_name
      AND function_name = p_function_name;

    RETURN jsonb_build_object(
        'function_name', p_function_name,
        'schema_name', v_schema_name,
        'return_type', v_return_type,
        'output_definition', v_definition,
        'status', 'SUCCESS'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_sync_function_output_definition(text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_sync_function_output_definition(text)
    IS 'Extracts the PostgreSQL RETURNS declaration and synchronizes output_definition while preserving an explicitly defined JSON Schema.';

    );

    IF v_match IS NULL THEN
        RAISE EXCEPTION
            'Could not extract RETURNS clause for function "%"',
            p_function_name;
    END IF;

    v_returns_clause := BTRIM(
        regexp_replace(
            v_match[1],
            '(?is)[[:space:]]+\\m(LANGUAGE|AS)\\M.*
    v_return_type := regexp_replace(
        v_returns_clause,
        '[[:space:]]+',
        ' ',
        'g'
    );

    IF UPPER(v_return_type) LIKE 'SETOF %' THEN
        v_data_type := BTRIM(
            SUBSTRING(v_return_type FROM 7)
        );
        v_kind := 'collection';

    ELSIF UPPER(v_return_type) LIKE 'TABLE(%' THEN
        v_data_type := 'table';
        v_kind := 'collection';

    ELSIF LOWER(v_return_type) = 'record' THEN
        v_data_type := 'record';
        v_kind := 'collection';

    ELSIF LOWER(v_return_type) = 'void' THEN
        v_data_type := 'void';
        v_kind := 'none';
        v_nullable := false;

    ELSIF LOWER(v_return_type) IN ('json', 'jsonb') THEN
        v_data_type := LOWER(v_return_type);
        v_kind := 'document';

    ELSE
        v_data_type := v_return_type;
        v_kind := 'scalar';
    END IF;

    /*
     * Preserve an explicitly defined JSON Schema.
     * This function does not guess object properties from source code.
     */
    v_schema_definition := v_existing_definition -> 'schema';

    v_definition := jsonb_build_object(
        'contract_version', 1,
        'kind', v_kind,
        'data_type', v_data_type,
        'nullable', v_nullable
    );

    IF jsonb_typeof(v_schema_definition) = 'object' THEN
        v_definition := v_definition || jsonb_build_object(
            'schema',
            v_schema_definition
        );
    END IF;

    UPDATE pulsar.t_function_definition
    SET
        output_definition = v_definition,
        updated_by = CURRENT_USER,
        updated_at = CURRENT_TIMESTAMP
    WHERE schema_name = v_schema_name
      AND function_name = p_function_name;

    RETURN jsonb_build_object(
        'function_name', p_function_name,
        'schema_name', v_schema_name,
        'return_type', v_return_type,
        'output_definition', v_definition,
        'status', 'SUCCESS'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_sync_function_output_definition(text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_sync_function_output_definition(text)
    IS 'Extracts the PostgreSQL RETURNS declaration and synchronizes output_definition while preserving an explicitly defined JSON Schema.';
,
            ''
        )
    );

    IF v_returns_clause = BTRIM(v_match[1]) THEN
        RAISE EXCEPTION
            'Could not identify the end of the RETURNS clause for function "%"',
            p_function_name;
    END IF;
    v_return_type := regexp_replace(
        v_returns_clause,
        '[[:space:]]+',
        ' ',
        'g'
    );

    IF UPPER(v_return_type) LIKE 'SETOF %' THEN
        v_data_type := BTRIM(
            SUBSTRING(v_return_type FROM 7)
        );
        v_kind := 'collection';

    ELSIF UPPER(v_return_type) LIKE 'TABLE(%' THEN
        v_data_type := 'table';
        v_kind := 'collection';

    ELSIF LOWER(v_return_type) = 'record' THEN
        v_data_type := 'record';
        v_kind := 'collection';

    ELSIF LOWER(v_return_type) = 'void' THEN
        v_data_type := 'void';
        v_kind := 'none';
        v_nullable := false;

    ELSIF LOWER(v_return_type) IN ('json', 'jsonb') THEN
        v_data_type := LOWER(v_return_type);
        v_kind := 'document';

    ELSE
        v_data_type := v_return_type;
        v_kind := 'scalar';
    END IF;

    /*
     * Preserve an explicitly defined JSON Schema.
     * This function does not guess object properties from source code.
     */
    v_schema_definition := v_existing_definition -> 'schema';

    v_definition := jsonb_build_object(
        'contract_version', 1,
        'kind', v_kind,
        'data_type', v_data_type,
        'nullable', v_nullable
    );

    IF jsonb_typeof(v_schema_definition) = 'object' THEN
        v_definition := v_definition || jsonb_build_object(
            'schema',
            v_schema_definition
        );
    END IF;

    UPDATE pulsar.t_function_definition
    SET
        output_definition = v_definition,
        updated_by = CURRENT_USER,
        updated_at = CURRENT_TIMESTAMP
    WHERE schema_name = v_schema_name
      AND function_name = p_function_name;

    RETURN jsonb_build_object(
        'function_name', p_function_name,
        'schema_name', v_schema_name,
        'return_type', v_return_type,
        'output_definition', v_definition,
        'status', 'SUCCESS'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_sync_function_output_definition(text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_sync_function_output_definition(text)
    IS 'Extracts the PostgreSQL RETURNS declaration and synchronizes output_definition while preserving an explicitly defined JSON Schema.';
