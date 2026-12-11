-- ============================================================
-- File: SQL/colony_guidance_panel_bindings.sql
-- Description: Declare deterministic Panel bindings for Colony Guidance.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Last Modified: 2026-12-11 (Asia/Baku)
-- ============================================================

BEGIN;

DO $$
DECLARE
    v_definition pulsar.t_function_definition%ROWTYPE;
    v_project_parameter_exists boolean;
    v_pb_parameter_exists boolean;
BEGIN
    SELECT *
    INTO v_definition
    FROM pulsar.t_function_definition
    WHERE schema_name = 'pulsar'
      AND function_name = 'fn_colony_guidance'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Function metadata pulsar.fn_colony_guidance was not found.';
    END IF;

    IF jsonb_typeof(v_definition.parameter_definition) <> 'array' THEN
        RAISE EXCEPTION
            'Invalid parameter_definition for pulsar.fn_colony_guidance.';
    END IF;

    SELECT
        COALESCE(bool_or(item->>'name' = 'p_c_project_id'), false),
        COALESCE(bool_or(item->>'name' = 'p_c_pb_id'), false)
    INTO v_project_parameter_exists, v_pb_parameter_exists
    FROM jsonb_array_elements(v_definition.parameter_definition) AS p(item);

    IF NOT v_project_parameter_exists OR NOT v_pb_parameter_exists THEN
        RAISE EXCEPTION
            'Expected p_c_project_id and p_c_pb_id parameters were not both found.';
    END IF;

    UPDATE pulsar.t_function_definition
    SET parameter_definition = (
        SELECT jsonb_agg(
            CASE item->>'name'
                WHEN 'p_c_project_id' THEN
                    jsonb_set(
                        item,
                        '{panel_binding}',
                        jsonb_build_object(
                            'source_type', 'SELECTED_RECORD',
                            'source_path', 'c_project_id',
                            'binding_options', '{}'::jsonb
                        ),
                        true
                    )
                WHEN 'p_c_pb_id' THEN
                    jsonb_set(
                        item,
                        '{panel_binding}',
                        jsonb_build_object(
                            'source_type', 'SELECTED_RECORD',
                            'source_path', 'c_pb_id',
                            'binding_options', '{}'::jsonb
                        ),
                        true
                    )
                ELSE item
            END
            ORDER BY ordinal
        )
        FROM jsonb_array_elements(v_definition.parameter_definition)
             WITH ORDINALITY AS p(item, ordinal)
    ),
    updated_by = CURRENT_USER,
    updated_at = CURRENT_TIMESTAMP
    WHERE schema_name = 'pulsar'
      AND function_name = 'fn_colony_guidance';

    RAISE NOTICE
        'Colony Guidance Panel bindings declared: p_c_project_id -> c_project_id; p_c_pb_id -> c_pb_id.';
END;
$$;

COMMIT;

-- Verification
SELECT
    function_name,
    parameter->>'name' AS parameter_name,
    parameter->'panel_binding'->>'source_type' AS source_type,
    parameter->'panel_binding'->>'source_path' AS source_path
FROM pulsar.t_function_definition AS fd
CROSS JOIN LATERAL jsonb_array_elements(fd.parameter_definition) AS p(parameter)
WHERE fd.schema_name = 'pulsar'
  AND fd.function_name = 'fn_colony_guidance'
  AND parameter->>'name' IN ('p_c_project_id', 'p_c_pb_id')
ORDER BY parameter->>'name';
