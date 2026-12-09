-- FUNCTION: pulsar.fn_sync_function_parameters(text)

CREATE OR REPLACE FUNCTION pulsar.fn_sync_function_parameters(
	p_function_name text)
    RETURNS jsonb
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_schema_name text;
    v_source_code text;
    v_match text[];
    v_header text;
    v_open_pos integer;
    v_close_pos integer;
    v_i integer;
    v_len integer;
    v_depth integer;
    v_char text;
    v_quote text;
    v_arg text;
    v_arg_start integer;
    v_args text[] := ARRAY[]::text[];
    v_param_match text[];
    v_param_name text;
    v_param_mode text;
    v_param_rest text;
    v_param_type text;
    v_default_expression text;
    v_default_pos integer;
    v_has_default boolean;
    v_definition jsonb := '[]'::jsonb;
    v_entry jsonb;
    v_existing_definition jsonb := '[]'::jsonb;
    v_existing_entry jsonb;
BEGIN
    IF NULLIF(BTRIM(p_function_name), '') IS NULL THEN
        RAISE EXCEPTION 'Function name is required';
    END IF;

    SELECT
        fd.schema_name,
        fd.source_code,
        COALESCE(fd.parameter_definition, '[]'::jsonb)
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

    v_match := regexp_match(
        v_source_code,
        '(?is)FUNCTION[[:space:]]+(?:(?:"?([a-z_][a-z0-9_$]*)"?)\s*\.\s*)?"?([a-z_][a-z0-9_$]*)"?[[:space:]]*\('
    );

    IF v_match IS NULL THEN
        RAISE EXCEPTION
            'Unsupported function declaration for "%"',
            p_function_name;
    END IF;

    IF LOWER(COALESCE(v_match[1], v_schema_name))
           <> LOWER(v_schema_name)
       OR LOWER(v_match[2]) <> LOWER(p_function_name)
    THEN
        RAISE EXCEPTION
            'Source declaration does not match registered function %.%',
            v_schema_name,
            p_function_name;
    END IF;

    /*
     * substring(... FROM regex) returns the complete matched header.
     * regexp_match(), in contrast, returns only capture groups.
     */
    v_header := substring(
        v_source_code
        FROM '(?is)FUNCTION[[:space:]]+(?:"?[a-z_][a-z0-9_$]*"?[[:space:]]*\.[[:space:]]*)?"?[a-z_][a-z0-9_$]*"?[[:space:]]*\('
    );

    IF v_header IS NULL THEN
        RAISE EXCEPTION
            'Could not locate parameter list for "%"',
            p_function_name;
    END IF;

    v_open_pos := STRPOS(v_source_code, v_header)
                  + LENGTH(v_header) - 1;

    v_len := LENGTH(v_source_code);
    v_i := v_open_pos + 1;
    v_depth := 1;
    v_quote := NULL;
    v_close_pos := NULL;

    WHILE v_i <= v_len LOOP
        v_char := SUBSTRING(v_source_code FROM v_i FOR 1);

        IF v_quote IS NOT NULL THEN
            IF v_char = v_quote THEN
                IF v_i < v_len
                   AND SUBSTRING(
                       v_source_code FROM v_i + 1 FOR 1
                   ) = v_quote
                THEN
                    v_i := v_i + 2;
                    CONTINUE;
                ELSE
                    v_quote := NULL;
                END IF;
            END IF;
        ELSE
            IF v_char IN ('''', '"') THEN
                v_quote := v_char;
            ELSIF v_char = '(' THEN
                v_depth := v_depth + 1;
            ELSIF v_char = ')' THEN
                v_depth := v_depth - 1;

                IF v_depth = 0 THEN
                    v_close_pos := v_i;
                    EXIT;
                END IF;
            END IF;
        END IF;

        v_i := v_i + 1;
    END LOOP;

    IF v_close_pos IS NULL THEN
        RAISE EXCEPTION
            'Unclosed parameter list in function "%"',
            p_function_name;
    END IF;

    /*
     * Split arguments on commas outside parentheses and quotes.
     */
    v_i := v_open_pos + 1;
    v_arg_start := v_i;
    v_depth := 0;
    v_quote := NULL;

    WHILE v_i < v_close_pos LOOP
        v_char := SUBSTRING(v_source_code FROM v_i FOR 1);

        IF v_quote IS NOT NULL THEN
            IF v_char = v_quote THEN
                IF v_i + 1 < v_close_pos
                   AND SUBSTRING(
                       v_source_code FROM v_i + 1 FOR 1
                   ) = v_quote
                THEN
                    v_i := v_i + 2;
                    CONTINUE;
                ELSE
                    v_quote := NULL;
                END IF;
            END IF;
        ELSE
            IF v_char IN ('''', '"') THEN
                v_quote := v_char;
            ELSIF v_char = '(' THEN
                v_depth := v_depth + 1;
            ELSIF v_char = ')' THEN
                v_depth := v_depth - 1;
            ELSIF v_char = ','
                  AND v_depth = 0
            THEN
                v_arg := BTRIM(
                    SUBSTRING(
                        v_source_code
                        FROM v_arg_start
                        FOR v_i - v_arg_start
                    )
                );

                IF v_arg <> '' THEN
                    v_args := ARRAY_APPEND(v_args, v_arg);
                END IF;

                v_arg_start := v_i + 1;
            END IF;
        END IF;

        v_i := v_i + 1;
    END LOOP;

    v_arg := BTRIM(
        SUBSTRING(
            v_source_code
            FROM v_arg_start
            FOR v_close_pos - v_arg_start
        )
    );

    IF v_arg <> '' THEN
        v_args := ARRAY_APPEND(v_args, v_arg);
    END IF;

    /*
     * Parse each argument declaration.
     */
    FOREACH v_arg IN ARRAY v_args LOOP
        v_param_match := regexp_match(
            v_arg,
            '^[[:space:]]*(?:(INOUT|IN|OUT|VARIADIC)[[:space:]]+)?("[^"]+"|[a-zA-Z_][a-zA-Z0-9_$]*)[[:space:]]+(.+?)[[:space:]]*$',
            'i'
        );

        IF v_param_match IS NULL THEN
            RAISE EXCEPTION
                'Unsupported parameter declaration in function "%": %',
                p_function_name,
                v_arg;
        END IF;

        v_param_mode := UPPER(COALESCE(v_param_match[1], 'IN'));
        v_param_name := v_param_match[2];

        IF LEFT(v_param_name, 1) = '"'
           AND RIGHT(v_param_name, 1) = '"'
        THEN
            v_param_name := SUBSTRING(
                v_param_name FROM 2 FOR LENGTH(v_param_name) - 2
            );
        END IF;

        v_param_rest := BTRIM(v_param_match[3]);
        v_param_type := v_param_rest;
        v_default_expression := NULL;
        v_has_default := FALSE;

        /*
         * Locate a default operator outside parentheses and quotes.
         */
        v_i := 1;
        v_len := LENGTH(v_param_rest);
        v_depth := 0;
        v_quote := NULL;
        v_default_pos := 0;

        WHILE v_i <= v_len LOOP
            v_char := SUBSTRING(v_param_rest FROM v_i FOR 1);

            IF v_quote IS NOT NULL THEN
                IF v_char = v_quote THEN
                    IF v_i < v_len
                       AND SUBSTRING(
                           v_param_rest FROM v_i + 1 FOR 1
                       ) = v_quote
                    THEN
                        v_i := v_i + 2;
                        CONTINUE;
                    ELSE
                        v_quote := NULL;
                    END IF;
                END IF;
            ELSE
                IF v_char IN ('''', '"') THEN
                    v_quote := v_char;
                ELSIF v_char = '(' THEN
                    v_depth := v_depth + 1;
                ELSIF v_char = ')' THEN
                    v_depth := v_depth - 1;
                ELSIF v_depth = 0 THEN
                    IF UPPER(SUBSTRING(v_param_rest FROM v_i FOR 7))
                           = 'DEFAULT'
                       AND (v_i = 1 OR SUBSTRING(
                           v_param_rest FROM v_i - 1 FOR 1
                       ) ~ '[[:space:]]')
                       AND (v_i + 7 > v_len OR SUBSTRING(
                           v_param_rest FROM v_i + 7 FOR 1
                       ) ~ '[[:space:]]')
                    THEN
                        v_default_pos := v_i;
                        EXIT;
                    ELSIF SUBSTRING(v_param_rest FROM v_i FOR 2) = ':='
                    THEN
                        v_default_pos := v_i;
                        EXIT;
                    END IF;
                END IF;
            END IF;

            v_i := v_i + 1;
        END LOOP;

        IF v_default_pos > 0 THEN
            IF UPPER(SUBSTRING(
                v_param_rest FROM v_default_pos FOR 7
            )) = 'DEFAULT'
            THEN
                v_param_type := BTRIM(
                    SUBSTRING(v_param_rest FROM 1 FOR v_default_pos - 1)
                );
                v_default_expression := BTRIM(
                    SUBSTRING(v_param_rest FROM v_default_pos + 7)
                );
            ELSE
                v_param_type := BTRIM(
                    SUBSTRING(v_param_rest FROM 1 FOR v_default_pos - 1)
                );
                v_default_expression := BTRIM(
                    SUBSTRING(v_param_rest FROM v_default_pos + 2)
                );
            END IF;

            IF v_param_type = '' OR v_default_expression = '' THEN
                RAISE EXCEPTION
                    'Invalid default declaration in function "%": %',
                    p_function_name,
                    v_arg;
            END IF;

            v_has_default := TRUE;
        END IF;

        IF v_param_type = '' THEN
            RAISE EXCEPTION
                'Parameter type is missing in function "%": %',
                p_function_name,
                v_arg;
        END IF;

        v_entry := jsonb_build_object(
            'name', v_param_name,
            'type', v_param_type,
            'mode', v_param_mode,
            'required',
                NOT v_has_default
                AND v_param_mode IN ('IN', 'INOUT', 'VARIADIC')
        );

        IF v_has_default THEN
            v_entry := v_entry || jsonb_build_object(
                'default_expression',
                v_default_expression
            );
        END IF;

        /*
         * Preserve explicitly configured Panel binding metadata when the
         * source signature is synchronized. Source parsing owns the
         * parameter contract, not the developer-authored binding policy.
         */
        v_existing_entry := NULL;
        SELECT existing_parameter
        INTO v_existing_entry
        FROM jsonb_array_elements(v_existing_definition)
            AS existing_parameters(existing_parameter)
        WHERE existing_parameter ->> 'name' = v_param_name
        LIMIT 1;

        IF jsonb_typeof(v_existing_entry -> 'panel_binding') = 'object' THEN
            v_entry := v_entry || jsonb_build_object(
                'panel_binding',
                v_existing_entry -> 'panel_binding'
            );
        END IF;

        v_definition := v_definition || jsonb_build_array(v_entry);
    END LOOP;

    UPDATE pulsar.t_function_definition
    SET
        parameter_definition = v_definition,
        updated_by = CURRENT_USER,
        updated_at = CURRENT_TIMESTAMP
    WHERE function_name = p_function_name;

    RETURN jsonb_build_object(
        'function_name', p_function_name,
        'schema_name', v_schema_name,
        'parameter_count', jsonb_array_length(v_definition),
        'parameter_definition', v_definition,
        'status', 'SUCCESS'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_sync_function_parameters(text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_sync_function_parameters(text)
    IS 'Extracts Function parameter metadata from stored source code, synchronizes the PostgreSQL contract, and preserves developer-authored panel_binding metadata by exact parameter name.';
