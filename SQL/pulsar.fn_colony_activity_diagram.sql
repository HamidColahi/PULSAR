/*
File: SQL/pulsar.fn_colony_activity_diagram.sql
Description: Read-only Colony Activity Diagram report provider with semantic graph JSON and inline SVG.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
Date: 2026-12-24

The function reads the persisted Colony Activity Diagram for one Use Case.
It does not evaluate SQL conditions, execute jumps, or mutate project data.
Object Action / Actor / Class references remain codes because the repository
does not define authoritative lookup tables or foreign keys for those references.
*/

BEGIN;

CREATE OR REPLACE FUNCTION pulsar.fn_colony_activity_diagram(
    p_c_usecase_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
PARALLEL UNSAFE
AS $function$
DECLARE
    v_usecase jsonb;
    v_rows jsonb := '[]'::jsonb;
    v_execution_nodes jsonb := '[]'::jsonb;
    v_nodes jsonb := '[]'::jsonb;
    v_edges jsonb := '[]'::jsonb;
    v_errors jsonb := '[]'::jsonb;
    v_warnings jsonb := '[]'::jsonb;
    v_positions jsonb := '{}'::jsonb;
    v_flow_counts jsonb := '{}'::jsonb;

    v_row jsonb;
    v_node jsonb;
    v_from_node jsonb;
    v_to_node jsonb;
    v_jump_row jsonb;
    v_target_row jsonb;
    v_position jsonb;

    v_node_id text;
    v_target_node_id text;
    v_action_node_id text;
    v_endpoint_node_id text;
    v_edge_type text;
    v_edge_label text;
    v_label text;
    v_xml_label text;

    v_initial_count integer := 0;
    v_final_count integer := 0;
    v_element_count integer := 0;
    v_execution_count integer := 0;
    v_error_count integer := 0;
    v_warning_count integer := 0;
    v_index integer;
    v_jump_index integer := 0;
    v_flow_count integer := 0;
    v_max_flow_count integer := 0;
    v_x integer;
    v_y integer;
    v_target_y integer;
    v_source_bottom integer;
    v_target_top integer;
    v_source_x integer;
    v_svg_height integer;
    v_svg text := '';
    v_has_reference_cycle boolean := false;
BEGIN
    IF p_c_usecase_id IS NULL THEN
        RETURN jsonb_build_object(
            'report_type', 'COLONY_ACTIVITY_DIAGRAM',
            'status', 'VALIDATION_ERROR',
            'message', 'Use Case ID is required.',
            'usecase', '{}'::jsonb,
            'diagram', jsonb_build_object(
                'nodes', '[]'::jsonb,
                'edges', '[]'::jsonb,
                'svg_markup', ''
            ),
            'diagnostics', jsonb_build_object(
                'status', 'INVALID',
                'errors', jsonb_build_array(
                    jsonb_build_object(
                        'code', 'USECASE_ID_REQUIRED',
                        'message', 'A Use Case identifier must be supplied.'
                    )
                ),
                'warnings', '[]'::jsonb,
                'error_count', 1,
                'warning_count', 0
            ),
            'mutation_performed', false
        );
    END IF;

    /*
     * Resolve the owning Sprint Backlog, Product Backlog, and Project
     * through the persisted Use Case ownership chain.
     */
    SELECT jsonb_build_object(
        'c_usecase_id', uc.c_usecase_id,
        'c_title', uc.c_title,
        'c_component_name', uc.c_component_name,
        'c_user_story', uc.c_user_story,
        'c_status', uc.c_status,
        'c_created_at', uc.c_created_at,
        'c_sb_id', sb.c_sb_id,
        'c_sb_code', sb.c_sb_code,
        'c_sb_title', sb.c_sb_title,
        'c_pb_id', pb.c_pb_id,
        'c_pb_code', pb.c_pb_code,
        'c_pb_title', pb.c_pb_title,
        'c_project_id', project.c_project_id,
        'c_project_code', project.c_project_code,
        'c_project_name', project.c_project_name
    )
    INTO v_usecase
    FROM pulsar.t_cln_usecase AS uc
    INNER JOIN pulsar.t_cln_sprint_backlog AS sb
        ON sb.c_sb_id = uc.c_sb_id
    INNER JOIN pulsar.t_cln_product_backlog AS pb
        ON pb.c_pb_id = sb.c_pb_id
    INNER JOIN pulsar.t_cln_project AS project
        ON project.c_project_id = pb.c_project_id
    WHERE uc.c_usecase_id = p_c_usecase_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'report_type', 'COLONY_ACTIVITY_DIAGRAM',
            'status', 'USECASE_NOT_FOUND',
            'message', 'The requested Use Case or its owning backlog context was not found.',
            'usecase', jsonb_build_object(
                'c_usecase_id', p_c_usecase_id
            ),
            'diagram', jsonb_build_object(
                'nodes', '[]'::jsonb,
                'edges', '[]'::jsonb,
                'svg_markup', ''
            ),
            'diagnostics', jsonb_build_object(
                'status', 'INVALID',
                'errors', jsonb_build_array(
                    jsonb_build_object(
                        'code', 'USECASE_NOT_FOUND',
                        'message', 'No Use Case with a complete SB/PB/Project ownership chain was found.'
                    )
                ),
                'warnings', '[]'::jsonb,
                'error_count', 1,
                'warning_count', 0
            ),
            'mutation_performed', false
        );
    END IF;

    /*
     * Load only persisted Activity Diagram facts. No assumptions are made
     * about external Object Action, Actor, or Class lookup tables.
     */
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', d.c_activity_diagram_id,
                'order', d.c_order,
                'element_type', d.c_element_type,
                'data_direction', d.c_data_direction,
                'object_action_code', d.c_object_action_code,
                'endpoint_type', d.c_source_destination_type,
                'actor_code', d.c_actor_code,
                'class_code', d.c_class_code,
                'include_extend', d.c_inc_ext,
                'target_usecase_id', d.c_inc_ext_usecase_id,
                'target_usecase_title', target_uc.c_title,
                'condition_type', d.c_condition_type,
                'condition', d.c_condition,
                'true_jump_code', d.c_true_jump_code,
                'jump_code', d.c_jump_code,
                'jump_target_id', d.c_jump_target_id
            )
            ORDER BY d.c_order
        ),
        '[]'::jsonb
    )
    INTO v_rows
    FROM pulsar.t_cln_activiy_diagram AS d
    LEFT JOIN pulsar.t_cln_usecase AS target_uc
        ON target_uc.c_usecase_id = d.c_inc_ext_usecase_id
    WHERE d.c_usecase_id = p_c_usecase_id;

    v_element_count := jsonb_array_length(v_rows);

    SELECT
        COUNT(*) FILTER (WHERE d.c_element_type = 'INITIAL')::integer,
        COUNT(*) FILTER (WHERE d.c_element_type = 'FINAL')::integer
    INTO v_initial_count, v_final_count
    FROM pulsar.t_cln_activiy_diagram AS d
    WHERE d.c_usecase_id = p_c_usecase_id;

    IF v_element_count = 0 THEN
        v_errors := v_errors || jsonb_build_array(
            jsonb_build_object(
                'code', 'ACTIVITY_DIAGRAM_EMPTY',
                'message', 'No Activity Diagram elements have been defined for this Use Case.'
            )
        );
    END IF;

    IF v_initial_count <> 1 THEN
        v_errors := v_errors || jsonb_build_array(
            jsonb_build_object(
                'code', 'INITIAL_NODE_COUNT_INVALID',
                'message', format(
                    'Exactly one INITIAL element is required; found %s.',
                    v_initial_count
                )
            )
        );
    END IF;

    IF v_final_count <> 1 THEN
        v_errors := v_errors || jsonb_build_array(
            jsonb_build_object(
                'code', 'FINAL_NODE_COUNT_INVALID',
                'message', format(
                    'Exactly one FINAL element is required; found %s.',
                    v_final_count
                )
            )
        );
    END IF;

    IF v_initial_count = 1 AND EXISTS (
        SELECT 1
        FROM pulsar.t_cln_activiy_diagram AS initial_node
        WHERE initial_node.c_usecase_id = p_c_usecase_id
          AND initial_node.c_element_type = 'INITIAL'
          AND initial_node.c_order > (
              SELECT MIN(d.c_order)
              FROM pulsar.t_cln_activiy_diagram AS d
              WHERE d.c_usecase_id = p_c_usecase_id
          )
    ) THEN
        v_errors := v_errors || jsonb_build_array(
            jsonb_build_object(
                'code', 'INITIAL_NODE_NOT_FIRST',
                'message', 'The unique INITIAL element must be the first element in c_order.'
            )
        );
    END IF;

    IF v_final_count = 1 AND EXISTS (
        SELECT 1
        FROM pulsar.t_cln_activiy_diagram AS final_node
        INNER JOIN pulsar.t_cln_activiy_diagram AS later_node
            ON later_node.c_usecase_id = final_node.c_usecase_id
           AND later_node.c_order > final_node.c_order
        WHERE final_node.c_usecase_id = p_c_usecase_id
          AND final_node.c_element_type = 'FINAL'
    ) THEN
        v_errors := v_errors || jsonb_build_array(
            jsonb_build_object(
                'code', 'FINAL_NODE_NOT_LAST',
                'message', 'The unique FINAL element must be the last element in c_order.'
            )
        );
    END IF;

    /*
     * Build the executable visual sequence.
     *
     * DATA_FLOW rows are grouped by Object Action code into one Action node.
     * Each persisted DATA_FLOW row remains a separate Object Flow edge.
     * JUMP_CODE rows remain in c_order as control-transfer nodes. They can be
     * reached by ordinary sequence or a Decision TRUE branch, then transfer
     * control to their declared target instead of continuing to the next row.
     */
    SELECT COALESCE(
        jsonb_agg(q.node ORDER BY q.sort_order, q.node_id),
        '[]'::jsonb
    )
    INTO v_execution_nodes
    FROM (
        SELECT
            jsonb_build_object(
                'id', 'INITIAL:' || d.c_activity_diagram_id::text,
                'type', 'INITIAL',
                'label', 'Start',
                'order', d.c_order,
                'source_id', d.c_activity_diagram_id
            ) AS node,
            d.c_order AS sort_order,
            'INITIAL:' || d.c_activity_diagram_id::text AS node_id
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'INITIAL'

        UNION ALL

        SELECT
            jsonb_build_object(
                'id', 'FINAL:' || d.c_activity_diagram_id::text,
                'type', 'FINAL',
                'label', 'End',
                'order', d.c_order,
                'source_id', d.c_activity_diagram_id
            ),
            d.c_order,
            'FINAL:' || d.c_activity_diagram_id::text
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'FINAL'

        UNION ALL

        SELECT
            jsonb_build_object(
                'id', 'ACTION:' || d.c_object_action_code,
                'type', 'ACTION',
                'label', d.c_object_action_code,
                'order', MIN(d.c_order),
                'data_flow_count', COUNT(*),
                'source_record_ids', jsonb_agg(
                    d.c_activity_diagram_id
                    ORDER BY d.c_order
                ),
                'object_action_code', d.c_object_action_code
            ),
            MIN(d.c_order),
            'ACTION:' || d.c_object_action_code
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'DATA_FLOW'
        GROUP BY d.c_object_action_code

        UNION ALL

        SELECT
            jsonb_build_object(
                'id', 'JUMP:' || d.c_jump_code,
                'type', 'JUMP_CONNECTOR',
                'label', d.c_jump_code,
                'order', d.c_order,
                'source_id', d.c_activity_diagram_id,
                'target_id', d.c_jump_target_id
            ),
            d.c_order,
            'JUMP:' || d.c_jump_code
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'JUMP_CODE'

        UNION ALL

        SELECT
            jsonb_build_object(
                'id', 'DECISION:' || d.c_activity_diagram_id::text,
                'type', 'DECISION_POINT',
                'label', d.c_condition,
                'order', d.c_order,
                'source_id', d.c_activity_diagram_id,
                'condition_type', d.c_condition_type,
                'true_jump_code', d.c_true_jump_code
            ),
            d.c_order,
            'DECISION:' || d.c_activity_diagram_id::text
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'DECISION_POINT'

        UNION ALL

        SELECT
            jsonb_build_object(
                'id', 'USECASE:' || d.c_activity_diagram_id::text,
                'type', 'USECASE_REFERENCE',
                'label', COALESCE(target_uc.c_title, d.c_inc_ext_usecase_id::text),
                'order', d.c_order,
                'source_id', d.c_activity_diagram_id,
                'reference_type', d.c_inc_ext,
                'target_usecase_id', d.c_inc_ext_usecase_id
            ),
            d.c_order,
            'USECASE:' || d.c_activity_diagram_id::text
        FROM pulsar.t_cln_activiy_diagram AS d
        LEFT JOIN pulsar.t_cln_usecase AS target_uc
            ON target_uc.c_usecase_id = d.c_inc_ext_usecase_id
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'USECASE_REFERENCE'
    ) AS q;

    v_execution_count := jsonb_array_length(v_execution_nodes);

    IF EXISTS (
        SELECT 1
        FROM (
            SELECT
                d.c_object_action_code,
                MIN(d.c_order) AS first_order,
                MAX(d.c_order) AS last_order
            FROM pulsar.t_cln_activiy_diagram AS d
            WHERE d.c_usecase_id = p_c_usecase_id
              AND d.c_element_type = 'DATA_FLOW'
            GROUP BY d.c_object_action_code
            HAVING COUNT(*) > 1
        ) AS grouped_action
        INNER JOIN pulsar.t_cln_activiy_diagram AS intervening
            ON intervening.c_usecase_id = p_c_usecase_id
           AND intervening.c_order > grouped_action.first_order
           AND intervening.c_order < grouped_action.last_order
           AND (
                intervening.c_element_type <> 'DATA_FLOW'
                OR intervening.c_object_action_code
                    IS DISTINCT FROM grouped_action.c_object_action_code
           )
    ) THEN
        v_warnings := v_warnings || jsonb_build_array(
            jsonb_build_object(
                'code', 'OBJECT_ACTION_FLOWS_NOT_CONTIGUOUS',
                'message', 'Rows for the same Object Action are separated by another Activity Diagram element. The report groups them into one Action node at the first c_order; review the intended execution ordering.'
            )
        );
    END IF;

    v_nodes := v_execution_nodes;

    /*
     * Add one external Actor/Class node for every persisted Object Flow.
     * Repeated endpoint codes remain traceable to their individual source rows.
     * Jump Code connector nodes are already part of the ordered node sequence.
     */
    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
    LOOP
        IF v_row->>'element_type' = 'DATA_FLOW' THEN
            v_endpoint_node_id := 'ENDPOINT:' || (v_row->>'id');
            v_label := left(CASE
                WHEN v_row->>'endpoint_type' = 'ACTOR'
                    THEN 'Actor: ' || COALESCE(v_row->>'actor_code', '')
                ELSE 'Class: ' || COALESCE(v_row->>'class_code', '')
            END, 38);

            v_nodes := v_nodes || jsonb_build_array(
                jsonb_build_object(
                    'id', v_endpoint_node_id,
                    'type', v_row->>'endpoint_type',
                    'label', v_label,
                    'order', (v_row->>'order')::integer,
                    'source_id', v_row->>'id',
                    'data_direction', v_row->>'data_direction'
                )
            );
        END IF;
    END LOOP;

    /*
     * Ordinary sequential edges connect the behavioural sequence.
     * A Decision Point's ordinary successor is explicitly labelled FALSE.
     */
    IF v_execution_count > 1 THEN
        FOR v_index IN 0..(v_execution_count - 2)
        LOOP
            v_from_node := v_execution_nodes->v_index;
            v_to_node := v_execution_nodes->(v_index + 1);

            IF v_from_node->>'type' NOT IN ('JUMP_CONNECTOR', 'FINAL')
               AND v_to_node->>'type' <> 'INITIAL' THEN
                v_edge_type := CASE
                    WHEN v_from_node->>'type' = 'DECISION_POINT'
                        THEN 'DECISION_FALSE'
                    ELSE 'SEQUENCE'
                END;

                v_edge_label := CASE
                    WHEN v_edge_type = 'DECISION_FALSE' THEN 'FALSE'
                    ELSE NULL
                END;

                v_edges := v_edges || jsonb_build_array(
                    jsonb_build_object(
                        'id', 'EDGE:SEQUENCE:' || v_index::text,
                        'type', v_edge_type,
                        'source', v_from_node->>'id',
                        'target', v_to_node->>'id',
                        'label', v_edge_label
                    )
                );
            END IF;
        END LOOP;
    END IF;

    /*
     * Decision TRUE edges point to their declared Jump Code connector.
     * The connector then points to the exact persisted target element.
     */
    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'DECISION_POINT'
    LOOP
        v_jump_row := NULL;

        SELECT value
        INTO v_jump_row
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'JUMP_CODE'
          AND value->>'jump_code' = v_row->>'true_jump_code'
        LIMIT 1;

        IF v_jump_row IS NULL THEN
            v_errors := v_errors || jsonb_build_array(
                jsonb_build_object(
                    'code', 'DECISION_JUMP_CODE_NOT_FOUND',
                    'message', format(
                        'Decision Point at order %s references missing Jump Code "%s".',
                        v_row->>'order',
                        v_row->>'true_jump_code'
                    ),
                    'source_id', v_row->>'id'
                )
            );
        ELSE
            v_edges := v_edges || jsonb_build_array(
                jsonb_build_object(
                    'id', 'EDGE:TRUE:' || (v_row->>'id'),
                    'type', 'DECISION_TRUE',
                    'source', 'DECISION:' || (v_row->>'id'),
                    'target', 'JUMP:' || (v_jump_row->>'jump_code'),
                    'label', 'TRUE'
                )
            );
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM jsonb_array_elements(v_execution_nodes) AS execution_node(value)
            WHERE value->>'id' = 'DECISION:' || (v_row->>'id')
        ) THEN
            v_errors := v_errors || jsonb_build_array(
                jsonb_build_object(
                    'code', 'DECISION_NODE_NOT_RENDERABLE',
                    'message', 'A Decision Point could not be mapped to an executable diagram node.',
                    'source_id', v_row->>'id'
                )
            );
        END IF;
    END LOOP;

    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'JUMP_CODE'
    LOOP
        v_target_row := NULL;

        SELECT value
        INTO v_target_row
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'id' = v_row->>'jump_target_id'
        LIMIT 1;

        IF v_target_row IS NULL THEN
            v_errors := v_errors || jsonb_build_array(
                jsonb_build_object(
                    'code', 'JUMP_TARGET_NOT_FOUND',
                    'message', format(
                        'Jump Code "%s" references an Activity Diagram element that does not exist.',
                        v_row->>'jump_code'
                    ),
                    'source_id', v_row->>'id'
                )
            );
        ELSE
            v_target_node_id := CASE v_target_row->>'element_type'
                WHEN 'INITIAL' THEN 'INITIAL:' || (v_target_row->>'id')
                WHEN 'FINAL' THEN 'FINAL:' || (v_target_row->>'id')
                WHEN 'DATA_FLOW' THEN 'ACTION:' || (v_target_row->>'object_action_code')
                WHEN 'USECASE_REFERENCE' THEN 'USECASE:' || (v_target_row->>'id')
                WHEN 'DECISION_POINT' THEN 'DECISION:' || (v_target_row->>'id')
                WHEN 'JUMP_CODE' THEN 'JUMP:' || (v_target_row->>'jump_code')
                ELSE NULL
            END;

            v_edges := v_edges || jsonb_build_array(
                jsonb_build_object(
                    'id', 'EDGE:JUMP:' || (v_row->>'id'),
                    'type', 'JUMP_TARGET',
                    'source', 'JUMP:' || (v_row->>'jump_code'),
                    'target', v_target_node_id,
                    'label', 'JUMP'
                )
            );

            IF (v_target_row->>'order')::integer <= (v_row->>'order')::integer THEN
                v_warnings := v_warnings || jsonb_build_array(
                    jsonb_build_object(
                        'code', 'BACKWARD_JUMP_POSSIBLE_LOOP',
                        'message', format(
                            'Jump Code "%s" targets order %s from order %s. This may create a loop and requires a runtime execution safeguard.',
                            v_row->>'jump_code',
                            v_target_row->>'order',
                            v_row->>'order'
                        ),
                        'source_id', v_row->>'id'
                    )
                );
            END IF;
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM jsonb_array_elements(v_rows) AS decision(value)
            WHERE value->>'element_type' = 'DECISION_POINT'
              AND value->>'true_jump_code' = v_row->>'jump_code'
        ) THEN
            v_warnings := v_warnings || jsonb_build_array(
                jsonb_build_object(
                    'code', 'UNREFERENCED_JUMP_CODE',
                    'message', format(
                        'Jump Code "%s" is not referenced by a Decision Point.',
                        v_row->>'jump_code'
                    ),
                    'source_id', v_row->>'id'
                )
            );
        END IF;
    END LOOP;

    /*
     * Each DATA_FLOW row creates exactly one directional Object Flow edge.
     * INBOUND means endpoint -> Object Action; OUTBOUND means Object Action -> endpoint.
     */
    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'DATA_FLOW'
    LOOP
        v_action_node_id := 'ACTION:' || (v_row->>'object_action_code');
        v_endpoint_node_id := 'ENDPOINT:' || (v_row->>'id');

        IF v_row->>'data_direction' = 'INBOUND' THEN
            v_edges := v_edges || jsonb_build_array(
                jsonb_build_object(
                    'id', 'EDGE:DATA:' || (v_row->>'id'),
                    'type', 'DATA_INBOUND',
                    'source', v_endpoint_node_id,
                    'target', v_action_node_id,
                    'label', 'INBOUND',
                    'source_record_id', v_row->>'id'
                )
            );
        ELSE
            v_edges := v_edges || jsonb_build_array(
                jsonb_build_object(
                    'id', 'EDGE:DATA:' || (v_row->>'id'),
                    'type', 'DATA_OUTBOUND',
                    'source', v_action_node_id,
                    'target', v_endpoint_node_id,
                    'label', 'OUTBOUND',
                    'source_record_id', v_row->>'id'
                )
            );
        END IF;
    END LOOP;

    /*
     * Detect recursive Include/Extend cycles across the reachable Use Cases.
     * The function reports cycles but never recursively renders child diagrams.
     */
    WITH RECURSIVE reference_path(origin_id, current_id, path, has_cycle) AS (
        SELECT
            p_c_usecase_id,
            d.c_inc_ext_usecase_id,
            ARRAY[p_c_usecase_id, d.c_inc_ext_usecase_id],
            d.c_inc_ext_usecase_id = p_c_usecase_id
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'USECASE_REFERENCE'
          AND d.c_inc_ext_usecase_id IS NOT NULL

        UNION ALL

        SELECT
            path.origin_id,
            d.c_inc_ext_usecase_id,
            path.path || d.c_inc_ext_usecase_id,
            d.c_inc_ext_usecase_id = ANY(path.path)
        FROM reference_path AS path
        INNER JOIN pulsar.t_cln_activiy_diagram AS d
            ON d.c_usecase_id = path.current_id
           AND d.c_element_type = 'USECASE_REFERENCE'
        WHERE path.has_cycle IS FALSE
          AND cardinality(path.path) < 100
          AND d.c_inc_ext_usecase_id IS NOT NULL
    )
    SELECT COALESCE(bool_or(has_cycle), false)
    INTO v_has_reference_cycle
    FROM reference_path;

    IF v_has_reference_cycle THEN
        v_warnings := v_warnings || jsonb_build_array(
            jsonb_build_object(
                'code', 'USECASE_REFERENCE_CYCLE',
                'message', 'The reachable INCLUDE/EXTEND graph contains a cycle. Nested Use Case expansion must prevent recursive re-entry.'
            )
        );
    END IF;

    /*
     * A Decision Point must have a FALSE successor.
     * The successor is the next persisted element in c_order, including a
     * Jump Code row when that row is next in the declared sequence.
     */
    FOR v_index IN 0..GREATEST(v_execution_count - 1, 0)
    LOOP
        EXIT WHEN v_index >= v_execution_count;
        v_node := v_execution_nodes->v_index;

        IF v_node->>'type' = 'DECISION_POINT'
           AND v_index = v_execution_count - 1
        THEN
            v_errors := v_errors || jsonb_build_array(
                jsonb_build_object(
                    'code', 'DECISION_FALSE_PATH_MISSING',
                    'message', format(
                        'Decision Point at order %s has no following executable element for its FALSE path.',
                        v_node->>'order'
                    ),
                    'source_id', v_node->>'source_id'
                )
            );
        END IF;
    END LOOP;

    /*
     * Deterministic top-to-bottom layout for the main execution sequence.
     * Jump connectors use a separate right-hand rail; data endpoints are
     * placed on the left for INBOUND and on the right for OUTBOUND.
     */
    v_index := 0;
    FOR v_node IN
        SELECT value
        FROM jsonb_array_elements(v_execution_nodes)
    LOOP
        v_index := v_index + 1;
        v_node_id := v_node->>'id';
        v_y := 70 + ((v_index - 1) * 145);

        v_positions := jsonb_set(
            v_positions,
            ARRAY[v_node_id],
            jsonb_build_object('x', 430, 'y', v_y, 'width', 360),
            true
        );
    END LOOP;

    FOR v_node IN
        SELECT value
        FROM jsonb_array_elements(v_nodes)
        WHERE value->>'type' = 'JUMP_CONNECTOR'
        ORDER BY (value->>'order')::integer, value->>'id'
    LOOP
        v_jump_index := v_jump_index + 1;
        v_node_id := v_node->>'id';
        v_position := v_positions->v_node_id;
        v_y := (v_position->>'y')::integer;

        v_positions := jsonb_set(
            v_positions,
            ARRAY[v_node_id],
            jsonb_build_object('x', 1330, 'y', v_y, 'width', 100),
            true
        );
    END LOOP;

    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'DATA_FLOW'
        ORDER BY (value->>'order')::integer
    LOOP
        v_action_node_id := 'ACTION:' || (v_row->>'object_action_code');
        v_position := v_positions->v_action_node_id;

        IF v_position IS NOT NULL THEN
            v_y := (v_position->>'y')::integer;
            v_flow_count := COALESCE((v_flow_counts->>v_action_node_id)::integer, 0) + 1;
            v_flow_counts := jsonb_set(
                v_flow_counts,
                ARRAY[v_action_node_id],
                to_jsonb(v_flow_count),
                true
            );

            v_endpoint_node_id := 'ENDPOINT:' || (v_row->>'id');

            IF v_row->>'data_direction' = 'INBOUND' THEN
                v_x := 35;
            ELSE
                v_x := 925;
            END IF;

            v_positions := jsonb_set(
                v_positions,
                ARRAY[v_endpoint_node_id],
                jsonb_build_object(
                    'x', v_x,
                    'y', v_y + 18 + ((v_flow_count - 1) * 34),
                    'width', 250
                ),
                true
            );
        END IF;
    END LOOP;

    SELECT COALESCE(MAX(flow_count), 0)::integer
    INTO v_max_flow_count
    FROM (
        SELECT COUNT(*) AS flow_count
        FROM pulsar.t_cln_activiy_diagram AS d
        WHERE d.c_usecase_id = p_c_usecase_id
          AND d.c_element_type = 'DATA_FLOW'
        GROUP BY d.c_object_action_code
    ) AS action_flow_counts;

    v_svg_height := GREATEST(
        220,
        150 + (v_execution_count * 145) + (v_max_flow_count * 34),
        150 + (v_jump_index * 105)
    );

    v_svg := format(
        '<svg xmlns="http://www.w3.org/2000/svg" width="1500" height="%s" viewBox="0 0 1500 %s" role="img" aria-label="Colony Activity Diagram" style="width:100%%;height:auto;max-height:900px">',
        v_svg_height,
        v_svg_height
    );
    v_svg := v_svg || '<title>Colony Activity Diagram</title><desc>Sequential Use Case behaviour with decisions, jumps, Include/Extend calls, and directional Object Flows.</desc>';
    v_svg := v_svg || '<defs><marker id="colony-arrow" markerWidth="10" markerHeight="10" refX="8" refY="3" orient="auto" markerUnits="strokeWidth"><path d="M0,0 L0,6 L9,3 z" fill="#64748b"/></marker></defs>';
    v_svg := v_svg || '<rect x="0" y="0" width="1500" height="' || v_svg_height::text || '" rx="12" fill="#ffffff"/>';

    /* Draw ordinary sequential and FALSE edges behind the nodes. */
    IF v_execution_count > 1 THEN
        FOR v_index IN 0..(v_execution_count - 2)
        LOOP
            v_from_node := v_execution_nodes->v_index;
            v_to_node := v_execution_nodes->(v_index + 1);

            IF v_from_node->>'type' IN ('JUMP_CONNECTOR', 'FINAL')
               OR v_to_node->>'type' = 'INITIAL' THEN
                CONTINUE;
            END IF;

            v_position := v_positions->(v_from_node->>'id');
            v_y := (v_position->>'y')::integer;
            v_position := v_positions->(v_to_node->>'id');
            v_target_y := (v_position->>'y')::integer;

            v_source_bottom := v_y + CASE
                WHEN v_from_node->>'type' = 'DECISION_POINT' THEN 90
                WHEN v_from_node->>'type' IN ('INITIAL', 'FINAL') THEN 36
                ELSE 70
            END;

            v_target_top := v_target_y + CASE
                WHEN v_to_node->>'type' IN ('INITIAL', 'FINAL') THEN 18
                WHEN v_to_node->>'type' = 'DECISION_POINT' THEN 0
                WHEN v_to_node->>'type' = 'JUMP_CONNECTOR' THEN 22
                ELSE 0
            END;

            IF v_to_node->>'type' = 'JUMP_CONNECTOR' THEN
                v_source_x := CASE
                    WHEN v_from_node->>'type' = 'DECISION_POINT' THEN 710
                    WHEN v_from_node->>'type' IN ('INITIAL', 'FINAL') THEN 628
                    ELSE 790
                END;

                v_svg := v_svg || format(
                    '<path d="M%s %s C1000 %s 1200 %s 1358 %s" fill="none" stroke="#64748b" stroke-width="2" marker-end="url(#colony-arrow)"/>',
                    v_source_x,
                    CASE
                        WHEN v_from_node->>'type' = 'DECISION_POINT' THEN v_y + 45
                        WHEN v_from_node->>'type' IN ('INITIAL', 'FINAL') THEN v_y + 18
                        ELSE v_y + 35
                    END,
                    v_source_bottom,
                    v_target_top,
                    v_target_top
                );
            ELSE
                v_svg := v_svg || format(
                    '<path d="M610 %s L610 %s" fill="none" stroke="#64748b" stroke-width="2" marker-end="url(#colony-arrow)"/>',
                    v_source_bottom,
                    v_target_top
                );
            END IF;

            IF v_from_node->>'type' = 'DECISION_POINT' THEN
                v_svg := v_svg || format(
                    '<text x="625" y="%s" font-family="Arial,sans-serif" font-size="12" fill="#b45309">FALSE</text>',
                    v_source_bottom + 25
                );
            END IF;
        END LOOP;
    END IF;

    /* Draw Decision TRUE edges to their Jump Code connectors. */
    FOR v_edge_type IN
        SELECT value->>'id'
        FROM jsonb_array_elements(v_edges)
        WHERE value->>'type' = 'DECISION_TRUE'
    LOOP
        SELECT value
        INTO v_from_node
        FROM jsonb_array_elements(v_edges)
        WHERE value->>'id' = v_edge_type;

        v_position := v_positions->(v_from_node->>'source');
        IF v_position IS NOT NULL THEN
            v_y := (v_position->>'y')::integer + 45;
            v_position := v_positions->(v_from_node->>'target');
            v_target_y := (v_position->>'y')::integer + 22;

            v_svg := v_svg || format(
                '<path d="M710 %s C1000 %s 1200 %s 1358 %s" fill="none" stroke="#d97706" stroke-width="2" marker-end="url(#colony-arrow)"/>',
                v_y, v_y, v_target_y, v_target_y
            );
            v_svg := v_svg || format(
                '<text x="820" y="%s" font-family="Arial,sans-serif" font-size="12" font-weight="700" fill="#b45309">TRUE</text>',
                LEAST(v_y, v_target_y) - 7
            );
        END IF;
    END LOOP;

    /* Draw Jump Code target edges. */
    FOR v_edge_type IN
        SELECT value->>'id'
        FROM jsonb_array_elements(v_edges)
        WHERE value->>'type' = 'JUMP_TARGET'
    LOOP
        SELECT value
        INTO v_from_node
        FROM jsonb_array_elements(v_edges)
        WHERE value->>'id' = v_edge_type;

        v_position := v_positions->(v_from_node->>'source');
        IF v_position IS NOT NULL THEN
            v_y := (v_position->>'y')::integer + 22;
            v_position := v_positions->(v_from_node->>'target');

            SELECT value
            INTO v_to_node
            FROM jsonb_array_elements(v_nodes)
            WHERE value->>'id' = v_from_node->>'target'
            LIMIT 1;

            IF v_position IS NOT NULL AND v_to_node IS NOT NULL THEN
                CASE v_to_node->>'type'
                    WHEN 'JUMP_CONNECTOR' THEN
                        v_target_y := (v_position->>'y')::integer + 22;
                        v_svg := v_svg || format(
                            '<path d="M1402 %s C1460 %s 1460 %s 1358 %s" fill="none" stroke="#7c3aed" stroke-width="2" stroke-dasharray="6 4" marker-end="url(#colony-arrow)"/>',
                            v_y, v_y, v_target_y, v_target_y
                        );
                    WHEN 'INITIAL' THEN
                        v_target_y := (v_position->>'y')::integer + 18;
                        v_svg := v_svg || format(
                            '<path d="M1358 %s C1150 %s 1000 %s 628 %s" fill="none" stroke="#7c3aed" stroke-width="2" stroke-dasharray="6 4" marker-end="url(#colony-arrow)"/>',
                            v_y, v_y, v_target_y, v_target_y
                        );
                    WHEN 'FINAL' THEN
                        v_target_y := (v_position->>'y')::integer + 18;
                        v_svg := v_svg || format(
                            '<path d="M960 %s C850 %s 800 %s 628 %s" fill="none" stroke="#7c3aed" stroke-width="2" stroke-dasharray="6 4" marker-end="url(#colony-arrow)"/>',
                            v_y, v_y, v_target_y, v_target_y
                        );
                    WHEN 'DECISION_POINT' THEN
                        v_target_y := (v_position->>'y')::integer + 45;
                        v_svg := v_svg || format(
                            '<path d="M1358 %s C1150 %s 1050 %s 710 %s" fill="none" stroke="#7c3aed" stroke-width="2" stroke-dasharray="6 4" marker-end="url(#colony-arrow)"/>',
                            v_y, v_y, v_target_y, v_target_y
                        );
                    ELSE
                        v_target_y := (v_position->>'y')::integer + 35;
                        v_svg := v_svg || format(
                            '<path d="M1358 %s C1150 %s 1000 %s 790 %s" fill="none" stroke="#7c3aed" stroke-width="2" stroke-dasharray="6 4" marker-end="url(#colony-arrow)"/>',
                            v_y, v_y, v_target_y, v_target_y
                        );
                END CASE;
            END IF;
        END IF;
    END LOOP;

    /* Draw Object Flow edges. */
    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'DATA_FLOW'
        ORDER BY (value->>'order')::integer
    LOOP
        v_action_node_id := 'ACTION:' || (v_row->>'object_action_code');
        v_endpoint_node_id := 'ENDPOINT:' || (v_row->>'id');
        v_position := v_positions->v_action_node_id;

        IF v_position IS NOT NULL THEN
            v_y := (v_position->>'y')::integer + 35;
            v_position := v_positions->v_endpoint_node_id;
            v_target_y := (v_position->>'y')::integer + 14;

            IF v_row->>'data_direction' = 'INBOUND' THEN
                v_svg := v_svg || format(
                    '<path d="M285 %s L430 %s" fill="none" stroke="#0891b2" stroke-width="2" marker-end="url(#colony-arrow)"/>',
                    v_target_y, v_y
                );
            ELSE
                v_svg := v_svg || format(
                    '<path d="M790 %s L925 %s" fill="none" stroke="#0f766e" stroke-width="2" marker-end="url(#colony-arrow)"/>',
                    v_y, v_target_y
                );
            END IF;
        END IF;
    END LOOP;

    /* Render the main behavioural nodes. */
    FOR v_node IN
        SELECT value
        FROM jsonb_array_elements(v_execution_nodes)
    LOOP
        v_node_id := v_node->>'id';
        v_position := v_positions->v_node_id;
        v_y := (v_position->>'y')::integer;
        v_label := left(COALESCE(v_node->>'label', ''), 66);
        v_xml_label := replace(v_label, '&', '&amp;');
        v_xml_label := replace(v_xml_label, '<', '&lt;');
        v_xml_label := replace(v_xml_label, '>', '&gt;');
        v_xml_label := replace(v_xml_label, '"', '&quot;');
        v_xml_label := replace(v_xml_label, '''', '&apos;');

        CASE v_node->>'type'
            WHEN 'INITIAL' THEN
                v_svg := v_svg || format(
                    '<circle cx="610" cy="%s" r="18" fill="#1f2937"/>',
                    v_y + 18
                );

            WHEN 'FINAL' THEN
                v_svg := v_svg || format(
                    '<circle cx="610" cy="%s" r="18" fill="#ffffff" stroke="#1f2937" stroke-width="3"/><circle cx="610" cy="%s" r="11" fill="#1f2937"/>',
                    v_y + 18,
                    v_y + 18
                );

            WHEN 'DECISION_POINT' THEN
                v_label := left(COALESCE(v_node->>'label', ''), 48);
                v_xml_label := replace(v_label, '&', '&amp;');
                v_xml_label := replace(v_xml_label, '<', '&lt;');
                v_xml_label := replace(v_xml_label, '>', '&gt;');
                v_xml_label := replace(v_xml_label, '"', '&quot;');
                v_xml_label := replace(v_xml_label, '''', '&apos;');
                v_svg := v_svg || format(
                    '<polygon points="610,%s 710,%s 610,%s 510,%s" fill="#fff7ed" stroke="#c2410c" stroke-width="2"/>',
                    v_y,
                    v_y + 45,
                    v_y + 90,
                    v_y + 45
                );
                v_svg := v_svg || format(
                    '<text x="610" y="%s" text-anchor="middle" font-family="Arial,sans-serif" font-size="12" font-weight="700" fill="#9a3412">%s</text>',
                    v_y + 50,
                    v_xml_label
                );

            WHEN 'USECASE_REFERENCE' THEN
                v_label := left(COALESCE(v_node->>'reference_type', 'USECASE') || ': ' || COALESCE(v_node->>'label', ''), 62);
                v_xml_label := replace(v_label, '&', '&amp;');
                v_xml_label := replace(v_xml_label, '<', '&lt;');
                v_xml_label := replace(v_xml_label, '>', '&gt;');
                v_xml_label := replace(v_xml_label, '"', '&quot;');
                v_xml_label := replace(v_xml_label, '''', '&apos;');
                v_svg := v_svg || format(
                    '<rect x="430" y="%s" width="360" height="70" rx="12" fill="#f5f3ff" stroke="#7c3aed" stroke-width="2"/><text x="610" y="%s" text-anchor="middle" font-family="Arial,sans-serif" font-size="14" font-weight="700" fill="#5b21b6">%s</text>',
                    v_y,
                    v_y + 39,
                    v_xml_label
                );

            WHEN 'ACTION' THEN
                v_svg := v_svg || format(
                    '<rect x="430" y="%s" width="360" height="70" rx="12" fill="#eff6ff" stroke="#2563eb" stroke-width="2"/><text x="610" y="%s" text-anchor="middle" font-family="Arial,sans-serif" font-size="14" font-weight="700" fill="#1e3a8a">%s</text>',
                    v_y,
                    v_y + 39,
                    v_xml_label
                );

            WHEN 'JUMP_CONNECTOR' THEN
                NULL;

            ELSE
                NULL;
        END CASE;

        IF v_node->>'type' IN ('INITIAL', 'FINAL') THEN
            v_svg := v_svg || format(
                '<text x="640" y="%s" font-family="Arial,sans-serif" font-size="12" fill="#334155">%s</text>',
                v_y + 22,
                v_xml_label
            );
        END IF;
    END LOOP;

    /* Render Actor/Class endpoint boxes. */
    FOR v_row IN
        SELECT value
        FROM jsonb_array_elements(v_rows)
        WHERE value->>'element_type' = 'DATA_FLOW'
        ORDER BY (value->>'order')::integer
    LOOP
        v_endpoint_node_id := 'ENDPOINT:' || (v_row->>'id');
        v_position := v_positions->v_endpoint_node_id;

        IF v_position IS NOT NULL THEN
            v_x := (v_position->>'x')::integer;
            v_y := (v_position->>'y')::integer;

            v_label := CASE
                WHEN v_row->>'endpoint_type' = 'ACTOR'
                    THEN 'Actor: ' || COALESCE(v_row->>'actor_code', '')
                ELSE 'Class: ' || COALESCE(v_row->>'class_code', '')
            END;

            v_xml_label := replace(v_label, '&', '&amp;');
            v_xml_label := replace(v_xml_label, '<', '&lt;');
            v_xml_label := replace(v_xml_label, '>', '&gt;');
            v_xml_label := replace(v_xml_label, '"', '&quot;');
            v_xml_label := replace(v_xml_label, '''', '&apos;');

            v_svg := v_svg || format(
                '<rect x="%s" y="%s" width="250" height="28" rx="6" fill="#ecfeff" stroke="#0891b2" stroke-width="1.5"/><text x="%s" y="%s" text-anchor="middle" font-family="Arial,sans-serif" font-size="11" fill="#164e63">%s</text>',
                v_x,
                v_y,
                v_x + 125,
                v_y + 18,
                v_xml_label
            );
        END IF;
    END LOOP;

    /* Render Jump Code connector nodes on the right-hand rail. */
    FOR v_node IN
        SELECT value
        FROM jsonb_array_elements(v_nodes)
        WHERE value->>'type' = 'JUMP_CONNECTOR'
        ORDER BY (value->>'order')::integer, value->>'id'
    LOOP
        v_node_id := v_node->>'id';
        v_position := v_positions->v_node_id;

        IF v_position IS NOT NULL THEN
            v_y := (v_position->>'y')::integer;
            v_label := left(COALESCE(v_node->>'label', ''), 12);
            v_xml_label := replace(v_label, '&', '&amp;');
            v_xml_label := replace(v_xml_label, '<', '&lt;');
            v_xml_label := replace(v_xml_label, '>', '&gt;');
            v_xml_label := replace(v_xml_label, '"', '&quot;');
            v_xml_label := replace(v_xml_label, '''', '&apos;');

            v_svg := v_svg || format(
                '<circle cx="1380" cy="%s" r="22" fill="#f5f3ff" stroke="#7c3aed" stroke-width="2"/><text x="1380" y="%s" text-anchor="middle" font-family="Arial,sans-serif" font-size="10" font-weight="700" fill="#5b21b6">%s</text>',
                v_y + 22,
                v_y + 26,
                v_xml_label
            );
        END IF;
    END LOOP;

    v_svg := v_svg || '<g font-family="Arial,sans-serif" font-size="11" fill="#475569"><text x="35" y="28">INBOUND Object Flow</text><text x="925" y="28">OUTBOUND Object Flow</text><text x="1320" y="28">Jump Codes</text></g>';
    v_svg := v_svg || '</svg>';

    v_error_count := jsonb_array_length(v_errors);
    v_warning_count := jsonb_array_length(v_warnings);

    RETURN jsonb_build_object(
        'report_type', 'COLONY_ACTIVITY_DIAGRAM',
        'status', CASE
            WHEN v_error_count > 0 THEN 'INVALID'
            WHEN v_warning_count > 0 THEN 'VALID_WITH_WARNINGS'
            ELSE 'VALID'
        END,
        'title', 'Colony Activity Diagram',
        'mutation_performed', false,
        'usecase', v_usecase,
        'diagram', jsonb_build_object(
            'orientation', 'TOP_TO_BOTTOM',
            'element_count', v_element_count,
            'node_count', jsonb_array_length(v_nodes),
            'edge_count', jsonb_array_length(v_edges),
            'nodes', v_nodes,
            'edges', v_edges,
            'layout', jsonb_build_object(
                'width', 1500,
                'height', v_svg_height,
                'orientation', 'TOP_TO_BOTTOM',
                'positions', v_positions
            ),
            'svg_markup', v_svg
        ),
        'diagnostics', jsonb_build_object(
            'status', CASE
                WHEN v_error_count > 0 THEN 'INVALID'
                WHEN v_warning_count > 0 THEN 'VALID_WITH_WARNINGS'
                ELSE 'VALID'
            END,
            'initial_count', v_initial_count,
            'final_count', v_final_count,
            'errors', v_errors,
            'warnings', v_warnings,
            'error_count', v_error_count,
            'warning_count', v_warning_count
        )
    );
END;
$function$;

ALTER FUNCTION pulsar.fn_colony_activity_diagram(uuid)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_activity_diagram(uuid)
IS 'Returns a read-only Colony Activity Diagram report for one Use Case, including semantic Nodes/Edges, deterministic SVG markup, and structural diagnostics. It does not evaluate conditions or execute workflow transitions.';

COMMIT;
