-- ============================================================
-- File: SQL/colony_guidance_panel_bindings.sql
-- Description: Declare context-aware, per-Panel bindings for Colony Guidance.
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
    v_panel record;
    v_panel_count integer := 0;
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

    /*
     * p_c_project_id is deliberately configured per Cartable Panel:
     * Product Backlog pages read it from the selected PB record;
     * Sprint Backlog pages read it from the PB parent-record context.
     * A Function-level declaration cannot represent both contexts.
     */
    UPDATE pulsar.t_function_definition
    SET parameter_definition = (
        SELECT jsonb_agg(
            CASE item->>'name'
                WHEN 'p_c_project_id' THEN item - 'panel_binding'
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

    /*
     * Determine each Panel's source from its registered component metadata.
     * No page key or frontend component name is hard-coded.
     */
    FOR v_panel IN
        SELECT
            cp.c_cartable_key,
            CASE
                WHEN EXISTS (
                    SELECT 1
                    FROM pulsar.dynamic_components dc
                    INNER JOIN pulsar.components_base cb
                        ON cb.component_name = dc.component_name
                    WHERE dc.page_key = cp.c_cartable_key
                      AND LOWER(BTRIM(cb.schm_name)) = 'pulsar'
                      AND LOWER(BTRIM(cb.tbl_name)) = 't_cln_sprint_backlog'
                )
                THEN 'PARENT_RECORD'
                ELSE 'SELECTED_RECORD'
            END AS project_source_type
        FROM pulsar.t_cartable_panel cp
        WHERE cp.c_panel_key = 'fn_colony_guidance'
          AND cp.c_panel_type = 'FUNCTION'
    LOOP
        v_panel_count := v_panel_count + 1;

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
        VALUES
        (
            v_panel.c_cartable_key,
            'fn_colony_guidance',
            'p_c_project_id',
            v_panel.project_source_type,
            'c_project_id',
            '{}'::jsonb,
            TRUE,
            'inserted',
            CURRENT_USER
        )
        ON CONFLICT (c_cartable_key, c_panel_key, parameter_name)
        DO UPDATE SET
            source_type = EXCLUDED.source_type,
            source_path = EXCLUDED.source_path,
            binding_options = EXCLUDED.binding_options,
            log_time = CURRENT_TIMESTAMP,
            log_state = 'updated',
            log_user = CURRENT_USER
        WHERE pulsar.t_cartable_panel_function_parameter.source_type
                  IS DISTINCT FROM EXCLUDED.source_type
           OR pulsar.t_cartable_panel_function_parameter.source_path
                  IS DISTINCT FROM EXCLUDED.source_path
           OR pulsar.t_cartable_panel_function_parameter.binding_options
                  IS DISTINCT FROM EXCLUDED.binding_options;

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
        VALUES
        (
            v_panel.c_cartable_key,
            'fn_colony_guidance',
            'p_c_pb_id',
            'SELECTED_RECORD',
            'c_pb_id',
            '{}'::jsonb,
            TRUE,
            'inserted',
            CURRENT_USER
        )
        ON CONFLICT (c_cartable_key, c_panel_key, parameter_name)
        DO UPDATE SET
            source_type = EXCLUDED.source_type,
            source_path = EXCLUDED.source_path,
            binding_options = EXCLUDED.binding_options,
            log_time = CURRENT_TIMESTAMP,
            log_state = 'updated',
            log_user = CURRENT_USER
        WHERE pulsar.t_cartable_panel_function_parameter.source_type
                  IS DISTINCT FROM EXCLUDED.source_type
           OR pulsar.t_cartable_panel_function_parameter.source_path
                  IS DISTINCT FROM EXCLUDED.source_path
           OR pulsar.t_cartable_panel_function_parameter.binding_options
                  IS DISTINCT FROM EXCLUDED.binding_options;
    END LOOP;

    IF v_panel_count = 0 THEN
        RAISE NOTICE
            'No active or inactive Function Panel placement for fn_colony_guidance was found; per-Panel bindings were not inserted.';
    ELSE
        RAISE NOTICE
            'Configured Colony Guidance bindings for % Panel placement(s).',
            v_panel_count;
    END IF;
END;
$$;

COMMIT;

-- Verification: inspect the effective source for each Colony Guidance Panel.
SELECT
    binding.c_cartable_key,
    binding.c_panel_key,
    binding.parameter_name,
    binding.source_type,
    binding.source_path,
    binding.is_active
FROM pulsar.t_cartable_panel_function_parameter AS binding
WHERE binding.c_panel_key = 'fn_colony_guidance'
  AND binding.parameter_name IN ('p_c_project_id', 'p_c_pb_id')
ORDER BY binding.c_cartable_key, binding.parameter_name;
