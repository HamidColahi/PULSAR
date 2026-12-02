-- FUNCTION: pulsar.fn_colony_guidance(bigint, bigint)

CREATE OR REPLACE FUNCTION pulsar.fn_colony_guidance(
	p_c_project_id bigint,
	p_c_pb_id bigint DEFAULT NULL::bigint)
    RETURNS jsonb
    LANGUAGE 'plpgsql'
    COST 100
    STABLE PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_project pulsar.t_cln_project%ROWTYPE;
    v_item pulsar.t_cln_product_backlog%ROWTYPE;
    v_rule_one pulsar.table_1%ROWTYPE;
    v_rule_two pulsar.table_1%ROWTYPE;
    v_selected_rule pulsar.table_1%ROWTYPE;

    v_rule_one_found boolean := false;
    v_rule_two_found boolean := false;
    v_rule_two_supported boolean := false;
    v_selected_rule_found boolean := false;
    v_mapping_complete boolean := false;
    v_inception_exists boolean := false;

    v_pb_count bigint := 0;
    v_primary_usecase_count bigint := 0;

    v_status_counts jsonb := '[]'::jsonb;
    v_items jsonb := '[]'::jsonb;
    v_methodology_rows jsonb := '[]'::jsonb;
    v_rule_one_json jsonb;
    v_rule_two_json jsonb;
    v_selected_rule_json jsonb;
    v_guidance_document jsonb;
    v_guidance jsonb := '[]'::jsonb;
    v_recommended_actions jsonb := '[]'::jsonb;
    v_warnings jsonb := '[]'::jsonb;
BEGIN
    ---------------------------------------------------------
    -- Validate the project input.
    ---------------------------------------------------------
    IF p_c_project_id IS NULL THEN
        RETURN jsonb_build_object(
            'status', 'VALIDATION_ERROR',
            'message', 'Project ID is required.',
            'mutation_performed', false
        );
    END IF;

    ---------------------------------------------------------
    -- Load the project.
    ---------------------------------------------------------
    SELECT p.*
    INTO v_project
    FROM pulsar.t_cln_project AS p
    WHERE p.c_project_id = p_c_project_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'status', 'PROJECT_NOT_FOUND',
            'message', 'The requested project was not found.',
            'c_project_id', p_c_project_id,
            'mutation_performed', false
        );
    END IF;

    ---------------------------------------------------------
    -- Load the two initial Colony rules.
    ---------------------------------------------------------
    SELECT t.*
    INTO v_rule_one
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 1;

    v_rule_one_found := FOUND;

    SELECT t.*
    INTO v_rule_two
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 2;

    v_rule_two_found := FOUND;

    IF v_rule_two_found THEN
        v_rule_two_supported :=
            upper(btrim(COALESCE(v_rule_two.backlog, ''))) = 'PB'
            AND upper(btrim(COALESCE(v_rule_two.action, ''))) = 'INSERT'
            AND upper(btrim(COALESCE(v_rule_two.inquiry, ''))) = 'USECASE'
            AND upper(btrim(COALESCE(v_rule_two.event, ''))) = 'DERIVING USECASE'
            AND upper(btrim(COALESCE(v_rule_two.reaction, ''))) = 'REQUEST'
            AND upper(btrim(COALESCE(v_rule_two.pbi_sbi, ''))) = 'PRIMARY USECASE'
            AND upper(btrim(COALESCE(v_rule_two.start_state, ''))) = 'NULL'
            AND upper(btrim(COALESCE(v_rule_two.final_state, ''))) = 'CREATE';
    END IF;

    IF v_rule_one_found THEN
        v_rule_one_json := jsonb_build_object(
            'row_no', v_rule_one.row_no,
            'pbi_sbi', v_rule_one.pbi_sbi,
            'rp', v_rule_one.rp,
            'backlog', v_rule_one.backlog,
            'inquiry', v_rule_one.inquiry,
            'event', v_rule_one.event,
            'reaction', v_rule_one.reaction,
            'action', v_rule_one.action,
            'start_state', v_rule_one.start_state,
            'final_state', v_rule_one.final_state
        );
    ELSE
        v_warnings := v_warnings || jsonb_build_array(
            'Colony Table 1 row 1 is missing.'
        );
    END IF;

    IF v_rule_two_found THEN
        v_rule_two_json := jsonb_build_object(
            'row_no', v_rule_two.row_no,
            'pbi_sbi', v_rule_two.pbi_sbi,
            'rp', v_rule_two.rp,
            'backlog', v_rule_two.backlog,
            'inquiry', v_rule_two.inquiry,
            'event', v_rule_two.event,
            'reaction', v_rule_two.reaction,
            'action', v_rule_two.action,
            'start_state', v_rule_two.start_state,
            'final_state', v_rule_two.final_state
        );
    ELSE
        v_warnings := v_warnings || jsonb_build_array(
            'Colony Table 1 row 2 is missing.'
        );
    END IF;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'row_no', t.row_no,
                'pbi_sbi', t.pbi_sbi,
                'rp', t.rp,
                'backlog', t.backlog,
                'inquiry', t.inquiry,
                'event', t.event,
                'reaction', t.reaction,
                'action', t.action,
                'start_state', t.start_state,
                'final_state', t.final_state
            )
            ORDER BY t.row_no
        ),
        '[]'::jsonb
    )
    INTO v_methodology_rows
    FROM pulsar.table_1 AS t
    WHERE t.row_no IN (1, 2);

    ---------------------------------------------------------
    -- Count Product Backlog items for the project.
    ---------------------------------------------------------
    SELECT COUNT(*)
    INTO v_pb_count
    FROM pulsar.t_cln_product_backlog AS b
    WHERE b.c_project_id = p_c_project_id;

    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'status', s.c_pb_status,
                'count', s.item_count
            )
            ORDER BY s.c_pb_status
        ),
        '[]'::jsonb
    )
    INTO v_status_counts
    FROM (
        SELECT
            b.c_pb_status,
            COUNT(*) AS item_count
        FROM pulsar.t_cln_product_backlog AS b
        WHERE b.c_project_id = p_c_project_id
        GROUP BY b.c_pb_status
    ) AS s;

    ---------------------------------------------------------
    -- Check whether the initial Colony rule is represented
    -- by a PB item using all four rule reference fields.
    ---------------------------------------------------------
    IF v_rule_one_found THEN
        SELECT EXISTS (
            SELECT 1
            FROM pulsar.t_cln_product_backlog AS b
            WHERE b.c_project_id = p_c_project_id
              AND b.c_pb_colony_backlog =
                    v_rule_one.backlog
              AND b.c_pb_colony_inquiry =
                    v_rule_one.inquiry
              AND b.c_pb_colony_event =
                    v_rule_one.event
              AND b.c_pb_colony_reaction =
                    v_rule_one.reaction
        )
        INTO v_inception_exists;
    END IF;

    ---------------------------------------------------------
    -- Count PB items explicitly mapped to Deriving Usecase.
    ---------------------------------------------------------
    IF v_rule_two_found THEN
        SELECT COUNT(*)
        INTO v_primary_usecase_count
        FROM pulsar.t_cln_product_backlog AS b
        WHERE b.c_project_id = p_c_project_id
          AND b.c_pb_colony_backlog =
                v_rule_two.backlog
          AND b.c_pb_colony_inquiry =
                v_rule_two.inquiry
          AND b.c_pb_colony_event =
                v_rule_two.event
          AND b.c_pb_colony_reaction =
                v_rule_two.reaction;
    END IF;

    ---------------------------------------------------------
    -- Case 1: The project has no Product Backlog records.
    ---------------------------------------------------------
    IF p_c_pb_id IS NULL AND v_pb_count = 0 THEN
        IF v_rule_one_found THEN
            v_guidance := jsonb_build_array(
                'The project has no Product Backlog records.',
                'Colony Table 1 row 1 defines the initial Product Backlog creation.',
                'Run fn_colony_inception to create the initial PB record.',
                'This guidance function does not create or modify records.'
            );

            v_recommended_actions := jsonb_build_array(
                jsonb_build_object(
                    'action_code', 'RUN_COLONY_INCEPTION',
                    'action_type', 'DATABASE_FUNCTION',
                    'function_name', 'fn_colony_inception',
                    'target_backlog', 'PB',
                    'rule_row_no', 1,
                    'label', 'Initialize the Product Backlog',
                    'requires_developer_selection', true,
                    'mutation_performed', false
                )
            );
        ELSE
            v_guidance := jsonb_build_array(
                'The Product Backlog is empty.',
                'The initial Colony rule is unavailable; verify Table 1 before proceeding.'
            );
        END IF;

        RETURN jsonb_build_object(
            'status', 'SUCCESS',
            'mode', 'PROJECT_BACKLOG_EMPTY',
            'title', 'Colony Inception Guidance',
            'project', jsonb_build_object(
                'c_project_id', v_project.c_project_id,
                'c_project_code', v_project.c_project_code,
                'c_project_name', v_project.c_project_name,
                'c_project_status', v_project.c_project_status
            ),
            'backlog_summary', jsonb_build_object(
                'item_count', v_pb_count,
                'status_counts', v_status_counts,
                'inception_record_exists', false,
                'primary_usecase_count', 0
            ),
            'guidance', v_guidance,
            'recommended_actions', v_recommended_actions,
            'methodology_reference', v_methodology_rows,
            'warnings', v_warnings,
            'mutation_performed', false
        );
    END IF;

    ---------------------------------------------------------
    -- Case 2: Backlog items exist, but none was selected.
    ---------------------------------------------------------
    IF p_c_pb_id IS NULL THEN
        SELECT COALESCE(
            jsonb_agg(
                x.item_data
                ORDER BY x.c_pb_ordering NULLS LAST, x.c_pb_id
            ),
            '[]'::jsonb
        )
        INTO v_items
        FROM (
            SELECT
                b.c_pb_id,
                b.c_pb_ordering,
                jsonb_build_object(
                    'c_pb_id', b.c_pb_id,
                    'c_pb_code', b.c_pb_code,
                    'c_pb_title', b.c_pb_title,
                    'c_pb_type', b.c_pb_type,
                    'c_pb_priority', b.c_pb_priority,
                    'c_pb_status', b.c_pb_status,
                    'c_pb_colony_backlog',
                        b.c_pb_colony_backlog,
                    'c_pb_colony_inquiry',
                        b.c_pb_colony_inquiry,
                    'c_pb_colony_event',
                        b.c_pb_colony_event,
                    'c_pb_colony_reaction',
                        b.c_pb_colony_reaction
                ) AS item_data
            FROM pulsar.t_cln_product_backlog AS b
            WHERE b.c_project_id = p_c_project_id
            ORDER BY b.c_pb_ordering NULLS LAST, b.c_pb_id
            LIMIT 20
        ) AS x;

        RETURN jsonb_build_object(
            'status', 'SUCCESS',
            'mode', 'SELECT_BACKLOG_ITEM',
            'title', 'Colony Project Guidance',
            'project', jsonb_build_object(
                'c_project_id', v_project.c_project_id,
                'c_project_code', v_project.c_project_code,
                'c_project_name', v_project.c_project_name,
                'c_project_status', v_project.c_project_status
            ),
            'backlog_summary', jsonb_build_object(
                'item_count', v_pb_count,
                'status_counts', v_status_counts,
                'inception_record_exists', v_inception_exists,
                'primary_usecase_count', v_primary_usecase_count
            ),
            'guidance', jsonb_build_array(
                'The project has Product Backlog items.',
                'Select an item to review its explicit Colony rule mapping.',
                'The four Colony reference fields, rather than the item title or type, determine the rule mapping.'
            ),
            'backlog_items', v_items,
            'methodology_reference', v_methodology_rows,
            'warnings', v_warnings,
            'mutation_performed', false
        );
    END IF;

    ---------------------------------------------------------
    -- Case 3: Verify the selected item belongs to the project.
    ---------------------------------------------------------
    SELECT b.*
    INTO v_item
    FROM pulsar.t_cln_product_backlog AS b
    WHERE b.c_pb_id = p_c_pb_id
      AND b.c_project_id = p_c_project_id;

    IF NOT FOUND THEN
        RETURN jsonb_build_object(
            'status', 'ITEM_NOT_FOUND_OR_WRONG_PROJECT',
            'message',
                'The selected backlog item was not found in the specified project.',
            'c_project_id', p_c_project_id,
            'c_pb_id', p_c_pb_id,
            'mutation_performed', false
        );
    END IF;

    ---------------------------------------------------------
    -- Check the selected item's four Colony reference fields.
    ---------------------------------------------------------
    v_mapping_complete :=
        NULLIF(btrim(v_item.c_pb_colony_backlog), '') IS NOT NULL
        AND NULLIF(btrim(v_item.c_pb_colony_inquiry), '') IS NOT NULL
        AND NULLIF(btrim(v_item.c_pb_colony_event), '') IS NOT NULL
        AND NULLIF(btrim(v_item.c_pb_colony_reaction), '') IS NOT NULL;

    ---------------------------------------------------------
    -- Find the exact rule using the four-part Colony key.
    -- Do not infer a rule from title, type, or PB status.
    ---------------------------------------------------------
    IF v_mapping_complete THEN
        SELECT t.*
        INTO v_selected_rule
        FROM pulsar.table_1 AS t
        WHERE btrim(COALESCE(t.backlog, '')) =
                  btrim(v_item.c_pb_colony_backlog)
          AND btrim(COALESCE(t.inquiry, '')) =
                  btrim(v_item.c_pb_colony_inquiry)
          AND btrim(COALESCE(t.event, '')) =
                  btrim(v_item.c_pb_colony_event)
          AND btrim(COALESCE(t.reaction, '')) =
                  btrim(v_item.c_pb_colony_reaction)
        LIMIT 1;

        v_selected_rule_found := FOUND;
    END IF;

    ---------------------------------------------------------
    -- Build the selected rule and its optional PDF guidance.
    ---------------------------------------------------------
    IF v_selected_rule_found THEN
        v_guidance_document := jsonb_build_object(
            'available',
                v_selected_rule.guidance_pdf IS NOT NULL
                AND octet_length(v_selected_rule.guidance_pdf) > 0,
            'mime_type', 'application/pdf',
            'content_encoding', 'base64',
            'file_size_bytes',
                CASE
                    WHEN v_selected_rule.guidance_pdf IS NOT NULL
                    THEN octet_length(v_selected_rule.guidance_pdf)
                    ELSE 0
                END,
            'content',
                CASE
                    WHEN v_selected_rule.guidance_pdf IS NOT NULL
                     AND octet_length(v_selected_rule.guidance_pdf) > 0
                    THEN replace(
                        encode(v_selected_rule.guidance_pdf, 'base64'),
                        E'\n',
                        ''
                    )
                    ELSE NULL
                END
        );

        v_selected_rule_json := jsonb_build_object(
            'row_no', v_selected_rule.row_no,
            'pbi_sbi', v_selected_rule.pbi_sbi,
            'rp', v_selected_rule.rp,
            'backlog', v_selected_rule.backlog,
            'inquiry', v_selected_rule.inquiry,
            'event', v_selected_rule.event,
            'reaction', v_selected_rule.reaction,
            'action', v_selected_rule.action,
            'start_state', v_selected_rule.start_state,
            'final_state', v_selected_rule.final_state,
            'guidance_document', v_guidance_document
        );
    END IF;

    ---------------------------------------------------------
    -- Prepare guidance based on the exact mapping result.
    ---------------------------------------------------------
    IF NOT v_mapping_complete THEN
        v_warnings := v_warnings || jsonb_build_array(
            'The selected item has incomplete Colony reference fields. No rule was inferred from its title or type.'
        );

        v_guidance := jsonb_build_array(
            'The selected PB item is not fully mapped to a Colony rule.',
            'Verify Backlog, Inquiry, Event, and Reaction against Table 1.',
            'The PB status is not treated as a Colony lifecycle state.'
        );

    ELSIF NOT v_selected_rule_found THEN
        v_warnings := v_warnings || jsonb_build_array(
            'No Table 1 rule matches all four Colony reference fields on the selected item.'
        );

        v_guidance := jsonb_build_array(
            'The selected item has Colony reference values that do not match a Table 1 rule.',
            'Verify the stored references and the corresponding methodology record.',
            'No next transition has been inferred.'
        );

    ELSIF v_selected_rule.row_no = 1 THEN
        IF v_rule_two_supported AND v_primary_usecase_count = 0 THEN
            v_guidance := jsonb_build_array(
                'The selected PB item is explicitly mapped to Colony Inception (Table 1 row 1).',
                'The initial Product Backlog record exists.',
                'Table 1 row 2 defines an Insert action for the Primary Usecase in PB.',
                'The developer may explicitly select this option to create the next PB record.',
                'The PB status is not interpreted as a Colony Start State.'
            );

            v_recommended_actions := jsonb_build_array(
                jsonb_build_object(
                    'action_code', 'CREATE_PRIMARY_USECASE',
                    'action_type', 'CREATE_BACKLOG_ITEM',
                    'function_name', 'fn_colony_create_primary_usecase',
                    'target_backlog', 'PB',
                    'rule_row_no', 2,
                    'label', 'Create Primary Usecase',
                    'work_product', v_rule_two.pbi_sbi,
                    'requires_developer_selection', true,
                    'mutation_performed', false
                )
            );
        ELSIF NOT v_rule_two_found THEN
            v_warnings := v_warnings || jsonb_build_array(
                'Table 1 row 2 is unavailable; the next rule cannot be identified.'
            );

            v_guidance := jsonb_build_array(
                'The initial Product Backlog record is mapped to Colony Inception.',
                'Verify Table 1 row 2 before proceeding to Primary Usecase derivation.'
            );
        ELSIF NOT v_rule_two_supported THEN
            v_warnings := v_warnings || jsonb_build_array(
                'Table 1 row 2 does not satisfy the supported Primary Usecase insert contract.'
            );

            v_guidance := jsonb_build_array(
                'The initial Product Backlog record is mapped to Colony Inception.',
                'Table 1 row 2 requires review because its current values do not match the supported Primary Usecase creation contract.',
                'No creation option is offered.'
            );
        ELSE
            v_guidance := jsonb_build_array(
                'The selected PB item is mapped to Colony Inception.',
                'At least one PB item is already mapped to Deriving Usecase.',
                'Review that item before deciding what Colony should do next.'
            );

            v_recommended_actions := jsonb_build_array(
                jsonb_build_object(
                    'action_code', 'REVIEW_EXISTING_PRIMARY_USECASE',
                    'rule_row_no', 2,
                    'label', 'Review the existing Deriving Usecase item'
                )
            );
        END IF;

    ELSIF v_selected_rule.row_no = 2 THEN
        v_guidance := jsonb_build_array(
            'The selected item is explicitly mapped to Deriving Usecase (Table 1 row 2).',
            'Review the Primary Usecase and the evidence established for it.',
            'Do not infer subsequent rules from the PB status or item title.',
            'This guidance function does not create or modify records.'
        );

    ELSE
        v_guidance := jsonb_build_array(
            'The selected item has an exact Colony rule mapping.',
            'Review the mapped rule and the work product it represents.',
            'The PB status is reported separately and is not compared directly with Colony Start State.',
            'This function does not execute the rule Action or infer an unverified next transition.'
        );
    END IF;

    ---------------------------------------------------------
    -- Return an explicit Colony report.
    ---------------------------------------------------------
    RETURN jsonb_build_object(
        'status', 'SUCCESS',
        'mode', 'SELECTED_BACKLOG_ITEM',
        'title', 'Colony Item Guidance',

        'project', jsonb_build_object(
            'c_project_id', v_project.c_project_id,
            'c_project_code', v_project.c_project_code,
            'c_project_name', v_project.c_project_name,
            'c_project_status', v_project.c_project_status
        ),

        'backlog_summary', jsonb_build_object(
            'item_count', v_pb_count,
            'status_counts', v_status_counts,
            'inception_record_exists', v_inception_exists,
            'primary_usecase_count', v_primary_usecase_count
        ),

        'selected_item', jsonb_build_object(
            'c_pb_id', v_item.c_pb_id,
            'c_pb_code', v_item.c_pb_code,
            'c_pb_title', v_item.c_pb_title,
            'c_pb_description', v_item.c_pb_description,
            'c_pb_type', v_item.c_pb_type,
            'c_pb_priority', v_item.c_pb_priority,
            'c_pb_status', v_item.c_pb_status,
            'c_pb_parent_id', v_item.c_pb_parent_id,
            'c_pb_owner_id', v_item.c_pb_owner_id,
            'c_pb_assignee_id', v_item.c_pb_assignee_id,
            'c_pb_colony_backlog', v_item.c_pb_colony_backlog,
            'c_pb_colony_inquiry', v_item.c_pb_colony_inquiry,
            'c_pb_colony_event', v_item.c_pb_colony_event,
            'c_pb_colony_reaction', v_item.c_pb_colony_reaction
        ),

        'mapping_status', CASE
            WHEN NOT v_mapping_complete THEN 'INCOMPLETE'
            WHEN NOT v_selected_rule_found THEN 'UNRESOLVED'
            ELSE 'MATCHED'
        END,

        'matched_rule', v_selected_rule_json,

        'next_rule', CASE
            WHEN v_selected_rule_found
             AND v_selected_rule.row_no = 1
            THEN v_rule_two_json
            ELSE NULL
        END,

        'guidance', v_guidance,
        'recommended_actions', v_recommended_actions,
        'methodology_reference', v_methodology_rows,
        'warnings', v_warnings,
        'mutation_performed', false
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_colony_guidance(bigint, bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_guidance(bigint, bigint)
    IS 'Provides read-only Colony guidance using the exact four-field methodology mapping; does not infer transitions from PB titles, types, or statuses.';
