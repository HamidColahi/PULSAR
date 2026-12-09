-- FUNCTION: pulsar.fn_sync_function_output_config(text)
-- Modified: 2026-12-09 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram

CREATE OR REPLACE FUNCTION pulsar.fn_sync_function_output_config(
    p_function_name text
)
RETURNS jsonb
LANGUAGE plpgsql
VOLATILE
PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_schema_name text;
    v_output_definition jsonb;
    v_kind text;
    v_data_type text;
    v_output_type_code text;
    v_renderer_key text;
    v_presentation_code text;
    v_display_options jsonb := '{}'::jsonb;
    v_identity text;
    v_config_code text;
    v_config_group text;
    v_output_config_id bigint;
    v_existing_config jsonb;
    v_known_scalar_types text[] := ARRAY[
        'smallint', 'integer', 'bigint', 'numeric', 'real',
        'double precision', 'boolean', 'text', 'character varying',
        'character', 'date', 'time', 'time without time zone',
        'time with time zone', 'timestamp',
        'timestamp without time zone', 'timestamp with time zone',
        'interval', 'uuid', 'bytea', 'json', 'jsonb', 'xml',
        'inet', 'cidr', 'macaddr', 'money'
    ];
BEGIN
    IF NULLIF(BTRIM(p_function_name), '') IS NULL THEN
        RAISE EXCEPTION 'Function name is required';
    END IF;

    SELECT
        fd.schema_name,
        COALESCE(fd.output_definition, '{}'::jsonb)
    INTO
        v_schema_name,
        v_output_definition
    FROM pulsar.t_function_definition fd
    WHERE fd.function_name = BTRIM(p_function_name)
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Function "%" was not found in pulsar.t_function_definition',
            p_function_name;
    END IF;

    IF jsonb_typeof(v_output_definition) IS DISTINCT FROM 'object' THEN
        RETURN jsonb_build_object(
            'function_name', p_function_name,
            'schema_name', v_schema_name,
            'status', 'UNRESOLVED',
            'reason', 'The registered output_definition is not a JSON object.'
        );
    END IF;

    /*
     * Preserve an existing active default. Custom output configurations
     * are never updated or replaced by this synchronization function.
     */
    SELECT jsonb_agg(
               jsonb_build_object(
                   'output_config_id', c.output_config_id,
                   'config_code', c.config_code,
                   'config_group', c.config_group
               )
               ORDER BY c.priority, c.config_code
           )
    INTO v_existing_config
    FROM pulsar.t_function_output_config c
    WHERE c.schema_name = v_schema_name
      AND c.function_name = BTRIM(p_function_name)
      AND c.is_active IS TRUE
      AND c.is_default IS TRUE;

    IF v_existing_config IS NOT NULL THEN
        RETURN jsonb_build_object(
            'function_name', p_function_name,
            'schema_name', v_schema_name,
            'status', 'UNCHANGED',
            'reason', 'An active default output configuration already exists.',
            'output_configurations', v_existing_config
        );
    END IF;

    v_kind := LOWER(BTRIM(COALESCE(v_output_definition ->> 'kind', '')));
    v_data_type := LOWER(
        REGEXP_REPLACE(
            BTRIM(COALESCE(v_output_definition ->> 'data_type', '')),
            '[[:space:]]*[(][[:space:]]*[0-9]+([[:space:]]*,[[:space:]]*[0-9]+)?[[:space:]]*[)]',
            '',
            'g'
        )
    );
    v_data_type := REGEXP_REPLACE(v_data_type, '[[:space:]]+', ' ', 'g');

    v_data_type := CASE v_data_type
        WHEN 'int2' THEN 'smallint'
        WHEN 'int4' THEN 'integer'
        WHEN 'int8' THEN 'bigint'
        WHEN 'bool' THEN 'boolean'
        WHEN 'varchar' THEN 'character varying'
        WHEN 'decimal' THEN 'numeric'
        WHEN 'float4' THEN 'real'
        WHEN 'float8' THEN 'double precision'
        ELSE v_data_type
    END;

    IF v_kind = 'none' OR v_data_type = 'void' THEN
        RETURN jsonb_build_object(
            'function_name', p_function_name,
            'schema_name', v_schema_name,
            'status', 'UNRESOLVED',
            'reason', 'Void outputs do not have a presentation configuration.'
        );
    ELSIF v_kind = 'document' THEN
        IF v_data_type NOT IN ('json', 'jsonb') THEN
            RETURN jsonb_build_object(
                'function_name', p_function_name,
                'schema_name', v_schema_name,
                'status', 'UNRESOLVED',
                'reason', 'Document output is supported only for json and jsonb.'
            );
        END IF;

        v_output_type_code := 'json';
        v_renderer_key := 'json-view';
        v_presentation_code := 'json';
        v_display_options := jsonb_build_object('pretty', TRUE);

    ELSIF v_kind = 'collection' THEN
        IF v_data_type IN ('record', 'table') THEN
            v_output_type_code := 'table';
            v_renderer_key := 'data-grid';
            v_presentation_code := 'table';
            v_display_options := '{}'::jsonb;
        ELSIF v_data_type = ANY(v_known_scalar_types) THEN
            v_output_type_code := 'json';
            v_renderer_key := 'json-view';
            v_presentation_code := 'json';
            v_display_options := jsonb_build_object('pretty', TRUE);
        ELSE
            RETURN jsonb_build_object(
                'function_name', p_function_name,
                'schema_name', v_schema_name,
                'status', 'UNRESOLVED',
                'reason', 'The collection element type has no deterministic supported presentation profile.',
                'data_type', v_data_type
            );
        END IF;

    ELSIF v_kind = 'scalar' THEN
        v_output_type_code := 'value';
        v_renderer_key := 'json-view';
        v_presentation_code := 'value';
        v_display_options := '{}'::jsonb;

    ELSE
        RETURN jsonb_build_object(
            'function_name', p_function_name,
            'schema_name', v_schema_name,
            'status', 'UNRESOLVED',
            'reason', 'The output kind has no deterministic supported presentation profile.',
            'kind', v_kind,
            'data_type', v_data_type
        );
    END IF;

    /*
     * The function-scoped identifier is stable and remains within the
     * output configuration column limit, including long schema/function names.
     */
    v_identity := LEFT(
        REGEXP_REPLACE(
            UPPER(v_schema_name || '_' || BTRIM(p_function_name)),
            '[^A-Z0-9_]+',
            '_',
            'g'
        ),
        70
    );

    v_config_code := 'FUNCTION_' || v_identity || '_' ||
                     SUBSTRING(MD5(v_schema_name || '.' || p_function_name) FROM 1 FOR 12) ||
                     '_AUTO';
    v_config_group := v_config_code;

    INSERT INTO pulsar.t_function_output_config
    (
        config_code,
        config_group,
        schema_name,
        function_name,
        match_condition,
        output_type_code,
        renderer_key,
        presentation_code,
        label_code,
        display_options,
        is_default,
        priority,
        is_active
    )
    VALUES
    (
        v_config_code,
        v_config_group,
        v_schema_name,
        BTRIM(p_function_name),
        '{}'::jsonb,
        v_output_type_code,
        v_renderer_key,
        v_presentation_code,
        'PULSAR.FUNCTION.SYNC_OUTPUT_CONFIG',
        v_display_options,
        TRUE,
        10,
        TRUE
    )
    ON CONFLICT DO NOTHING
    RETURNING output_config_id INTO v_output_config_id;

    IF v_output_config_id IS NOT NULL THEN
        RETURN jsonb_build_object(
            'function_name', p_function_name,
            'schema_name', v_schema_name,
            'status', 'CREATED',
            'output_config_id', v_output_config_id,
            'config_code', v_config_code,
            'config_group', v_config_group,
            'output_type_code', v_output_type_code,
            'renderer_key', v_renderer_key,
            'presentation_code', v_presentation_code
        );
    END IF;

    /*
     * ON CONFLICT may have matched either the deterministic config code
     * or the active-default-per-group index. Verify instead of overwriting.
     */
    SELECT to_jsonb(c)
    INTO v_existing_config
    FROM pulsar.t_function_output_config c
    WHERE c.config_code = v_config_code;

    IF v_existing_config IS NOT NULL
       AND v_existing_config ->> 'schema_name' = v_schema_name
       AND v_existing_config ->> 'function_name' = BTRIM(p_function_name)
       AND v_existing_config ->> 'output_type_code' = v_output_type_code
       AND v_existing_config ->> 'renderer_key' = v_renderer_key
       AND v_existing_config ->> 'presentation_code' = v_presentation_code
       AND v_existing_config -> 'display_options' = v_display_options
       AND (v_existing_config ->> 'is_default')::boolean IS TRUE
       AND (v_existing_config ->> 'is_active')::boolean IS TRUE
    THEN
        RETURN jsonb_build_object(
            'function_name', p_function_name,
            'schema_name', v_schema_name,
            'status', 'UNCHANGED',
            'output_config_id', (v_existing_config ->> 'output_config_id')::bigint,
            'config_code', v_config_code,
            'reason', 'The deterministic output configuration already exists and matches the expected profile.'
        );
    END IF;

    RETURN jsonb_build_object(
        'function_name', p_function_name,
        'schema_name', v_schema_name,
        'status', 'UNRESOLVED',
        'config_code', v_config_code,
        'reason', 'A conflicting configuration prevented insertion. Existing configuration was preserved.'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_sync_function_output_config(text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_sync_function_output_config(text)
    IS 'Creates a deterministic default Function Output Configuration from output_definition when the output profile is explicitly supported; preserves existing configurations and reports unresolved contracts without guessing.';

-- Register the Function source without activating it. The metadata trigger
-- synchronizes parameter_definition and output_definition from this source.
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
    c_pb_id
)
VALUES
(
    'fn_sync_function_output_config',
    'pulsar',
    pg_get_functiondef('pulsar.fn_sync_function_output_config(text)'::regprocedure),
    'SELECT pulsar.fn_sync_function_output_config(:p_function_name);',
    'Synchronizes deterministic presentation configuration for a registered Function.',
    'Reads output_definition and provisions one active default presentation configuration only when a supported output profile can be resolved. Existing configurations are preserved.',
    'jsonb',
    'DRAFT',
    1,
    FALSE,
    CURRENT_USER,
    24
)
ON CONFLICT (function_name) DO NOTHING;

-- Declare the deterministic Panel source in Function metadata so runtime
-- preparation can recreate a missing per-Panel row without inferring names.
UPDATE pulsar.t_function_definition fd
SET parameter_definition = (
    SELECT COALESCE(
        jsonb_agg(
            CASE
                WHEN parameter_item ->> 'name' = 'p_function_name'
                     AND NOT (parameter_item ? 'panel_binding')
                THEN parameter_item || jsonb_build_object(
                    'panel_binding',
                    jsonb_build_object(
                        'source_type', 'SELECTED_RECORD',
                        'source_path', 'function_name',
                        'binding_options', '{}'::jsonb
                    )
                )
                ELSE parameter_item
            END
            ORDER BY parameter_ordinality
        ),
        '[]'::jsonb
    )
    FROM jsonb_array_elements(fd.parameter_definition)
         WITH ORDINALITY AS parameter_rows(parameter_item, parameter_ordinality)
)
WHERE fd.function_name = 'fn_sync_function_output_config'
  AND jsonb_typeof(fd.parameter_definition) = 'array'
  AND EXISTS (
      SELECT 1
      FROM jsonb_array_elements(fd.parameter_definition) AS parameter_rows(parameter_item)
      WHERE parameter_item ->> 'name' = 'p_function_name'
        AND NOT (parameter_item ? 'panel_binding')
  );

-- Bootstrap a renderer configuration for this synchronization Function itself.
INSERT INTO pulsar.t_function_output_config
(
    config_code,
    config_group,
    schema_name,
    function_name,
    match_condition,
    output_type_code,
    renderer_key,
    presentation_code,
    label_code,
    display_options,
    is_default,
    priority,
    is_active
)
VALUES
(
    'FUNCTION_METADATA_SYNC_OUTPUT_CONFIG',
    'FUNCTION_METADATA_SYNC_OUTPUT_CONFIG',
    'pulsar',
    'fn_sync_function_output_config',
    '{}'::jsonb,
    'json',
    'json-view',
    'json',
    'PULSAR.FUNCTION.SYNC_OUTPUT_CONFIG',
    '{"pretty": true}'::jsonb,
    TRUE,
    10,
    TRUE
)
ON CONFLICT DO NOTHING;

-- Bind the synchronizer to the existing Function Definitions Panel when present.
-- No Panel placement or permission is created by this seed.
INSERT INTO pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key,
    c_panel_key,
    parameter_name,
    source_type,
    source_path,
    binding_options,
    is_active,
    log_state,
    log_user
)
SELECT
    'page_t_function_definition_grid',
    'fn_sync_function_output_config',
    'p_function_name',
    'SELECTED_RECORD',
    'function_name',
    '{}'::jsonb,
    TRUE,
    'inserted',
    CURRENT_USER
WHERE EXISTS
(
    SELECT 1
    FROM pulsar.t_cartable_panel
    WHERE c_cartable_key = 'page_t_function_definition_grid'
      AND c_panel_key = 'fn_sync_function_output_config'
      AND c_panel_type = 'FUNCTION'
      AND c_panel_state = 'active'
)
ON CONFLICT (c_cartable_key, c_panel_key, parameter_name) DO NOTHING;
