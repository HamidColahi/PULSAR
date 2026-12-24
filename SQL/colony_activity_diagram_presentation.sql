/*
File: SQL/colony_activity_diagram_presentation.sql
Description: Register the Colony Activity Diagram function and its Structured Report presentation.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
Date: 2026-12-24

Run after SQL/pulsar.fn_colony_activity_diagram.sql.
The function is intended to be attached to a Use Case cartable page, where
SELECTED_RECORD.c_usecase_id is available.
*/

BEGIN;

DO $setup$
DECLARE
    v_source_code text;
    v_pb_id bigint;
    v_presentation jsonb;
    v_display_options jsonb;
BEGIN
    SELECT pb.c_pb_id
    INTO v_pb_id
    FROM pulsar.t_cln_product_backlog AS pb
    INNER JOIN pulsar.t_cln_project AS project
        ON project.c_project_id = pb.c_project_id
    WHERE project.c_project_code = 'PULSAR-GENERAL'
      AND pb.c_pb_code = 'PB-3-INIT'
    ORDER BY pb.c_pb_id
    LIMIT 1;

    IF v_pb_id IS NULL THEN
        RAISE EXCEPTION
            'The PULSAR-GENERAL root Product Backlog (PB-3-INIT) was not found. Register the Function under the appropriate methodology PB before continuing.';
    END IF;

    v_source_code := pg_get_functiondef(
        'pulsar.fn_colony_activity_diagram(uuid)'::regprocedure
    );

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
        c_pb_id
    )
    VALUES
    (
        'fn_colony_activity_diagram',
        'pulsar',
        v_source_code,
        'SELECT pulsar.fn_colony_activity_diagram(:p_c_usecase_id);',
        'Builds a read-only Colony Activity Diagram report for one Use Case.',
        'Returns a structured JSON report containing the Use Case ownership context, semantic graph nodes and edges, inline SVG markup, and structural diagnostics. The function does not evaluate conditions or execute workflow transitions.',
        'jsonb',
        'ACTIVE',
        1,
        TRUE,
        v_pb_id
    )
    ON CONFLICT (function_name)
    DO UPDATE SET
        schema_name = EXCLUDED.schema_name,
        source_code = EXCLUDED.source_code,
        call_template = EXCLUDED.call_template,
        description = EXCLUDED.description,
        documentation = EXCLUDED.documentation,
        return_type = EXCLUDED.return_type,
        state = 'ACTIVE',
        is_active = TRUE,
        version = CASE
            WHEN pulsar.t_function_definition.source_code IS DISTINCT FROM EXCLUDED.source_code
                THEN pulsar.t_function_definition.version + 1
            ELSE pulsar.t_function_definition.version
        END,
        updated_by = CURRENT_USER,
        updated_at = CURRENT_TIMESTAMP;

    /*
     * Preserve the parsed parameter contract and attach an explicit binding.
     * Function execution provisions this binding per cartable when required.
     */
    UPDATE pulsar.t_function_definition
    SET
        parameter_definition = (
            SELECT jsonb_agg(
                CASE
                    WHEN item->>'name' = 'p_c_usecase_id'
                    THEN item || jsonb_build_object(
                        'panel_binding',
                        jsonb_build_object(
                            'source_type', 'SELECTED_RECORD',
                            'source_path', 'c_usecase_id',
                            'binding_options', '{}'::jsonb
                        )
                    )
                    ELSE item
                END
                ORDER BY ordinal
            )
            FROM jsonb_array_elements(parameter_definition)
                 WITH ORDINALITY AS parameters(item, ordinal)
        ),
        updated_by = CURRENT_USER,
        updated_at = CURRENT_TIMESTAMP
    WHERE schema_name = 'pulsar'
      AND function_name = 'fn_colony_activity_diagram'
      AND EXISTS (
          SELECT 1
          FROM jsonb_array_elements(parameter_definition) AS p(item)
          WHERE item->>'name' = 'p_c_usecase_id'
            AND item->>'type' = 'uuid'
      );

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Function metadata does not contain the expected p_c_usecase_id uuid parameter.';
    END IF;

    v_presentation := $definition$
    {
      "version": 1,
      "translation_prefix": "pulsar.colony.activity_diagram",
      "title": "Colony Activity Diagram",
      "hide_header_title": true,
      "show_unmapped": false,
      "header": {
        "title": "Colony Activity Diagram",
        "badges": [
          { "path": "status", "label": "Report" },
          { "path": "diagnostics.status", "label": "Validation" }
        ]
      },
      "sections": [
        {
          "key": "usecase",
          "title": "Use Case Context",
          "type": "record",
          "path": "usecase",
          "fields": [
            { "path": "c_project_name", "label": "Project" },
            { "path": "c_pb_code", "label": "Product Backlog" },
            { "path": "c_sb_code", "label": "Sprint Backlog" },
            { "path": "c_title", "label": "Use Case" },
            { "path": "c_component_name", "label": "Component" },
            { "path": "c_status", "label": "Use Case Status", "display": "status" }
          ]
        },
        {
          "key": "diagram",
          "title": "Activity Diagram",
          "type": "fields",
          "path": "diagram",
          "fields": [
            { "path": "svg_markup", "label": "Colony Activity Diagram", "display": "markdown" }
          ]
        },
        {
          "key": "elements",
          "title": "Diagram Elements",
          "type": "table",
          "path": "diagram.nodes",
          "compact": true,
          "columns": [
            { "path": "type", "label": "Element Type" },
            { "path": "label", "label": "Label" },
            { "path": "order", "label": "Order" },
            { "path": "data_flow_count", "label": "Data Flows" },
            { "path": "id", "label": "Node ID" }
          ]
        },
        {
          "key": "connections",
          "title": "Diagram Connections",
          "type": "table",
          "path": "diagram.edges",
          "compact": true,
          "columns": [
            { "path": "type", "label": "Connection Type" },
            { "path": "label", "label": "Direction / Guard" },
            { "path": "source", "label": "Source" },
            { "path": "target", "label": "Target" }
          ]
        },
        {
          "key": "validation",
          "title": "Diagram Validation",
          "type": "record",
          "path": "diagnostics",
          "fields": [
            { "path": "status", "label": "Validation Status", "display": "status" },
            { "path": "initial_count", "label": "Initial Nodes" },
            { "path": "final_count", "label": "Final Nodes" },
            { "path": "error_count", "label": "Errors" },
            { "path": "warning_count", "label": "Warnings" }
          ]
        },
        {
          "key": "errors",
          "title": "Validation Errors",
          "type": "alerts",
          "path": "diagnostics.errors"
        },
        {
          "key": "warnings",
          "title": "Validation Warnings",
          "type": "alerts",
          "path": "diagnostics.warnings"
        }
      ]
    }
    $definition$::jsonb;

    v_display_options := jsonb_build_object(
        'display_type', 'structured_report',
        'title', 'Colony Activity Diagram',
        'presentation_definition', v_presentation
    );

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
        'COLONY_ACTIVITY_DIAGRAM_JSON',
        'COLONY_ACTIVITY_DIAGRAM',
        'pulsar',
        'fn_colony_activity_diagram',
        '{}'::jsonb,
        'json',
        'structured-report',
        'COLONY_ACTIVITY_DIAGRAM_REPORT',
        'pulsar.colony.activity_diagram.title',
        v_display_options,
        TRUE,
        10,
        TRUE
    )
    ON CONFLICT (config_code)
    DO UPDATE SET
        config_group = EXCLUDED.config_group,
        schema_name = EXCLUDED.schema_name,
        function_name = EXCLUDED.function_name,
        match_condition = EXCLUDED.match_condition,
        output_type_code = EXCLUDED.output_type_code,
        renderer_key = EXCLUDED.renderer_key,
        presentation_code = EXCLUDED.presentation_code,
        label_code = EXCLUDED.label_code,
        display_options = EXCLUDED.display_options,
        is_default = EXCLUDED.is_default,
        priority = EXCLUDED.priority,
        is_active = EXCLUDED.is_active,
        updated_at = CURRENT_TIMESTAMP;

END;
$setup$;

COMMIT;

-- Verify the registered Function contract and output presentation.
SELECT
    fd.schema_name,
    fd.function_name,
    fd.return_type,
    fd.state,
    fd.is_active,
    fd.parameter_definition
FROM pulsar.t_function_definition AS fd
WHERE fd.schema_name = 'pulsar'
  AND fd.function_name = 'fn_colony_activity_diagram';

SELECT
    config_code,
    renderer_key,
    output_type_code,
    display_options->>'display_type' AS display_type,
    is_default,
    is_active
FROM pulsar.t_function_output_config
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_colony_activity_diagram'
ORDER BY priority, config_code;
