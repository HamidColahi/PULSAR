-- File: SQL/pulsar.fn_colony_guidance.sql
-- Description: Install Colony guidance evaluation and controlled PB/SB Insert creation.
-- Modified: 2026-12-11 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram

BEGIN;

-- Extend Table 1 with explicit Owner and Markdown guidance metadata.
ALTER TABLE pulsar.table_1
    ADD COLUMN IF NOT EXISTS owner_row_no integer;

ALTER TABLE pulsar.table_1
    ADD COLUMN IF NOT EXISTS guidance_md text;

ALTER TABLE pulsar.table_1
    ADD COLUMN IF NOT EXISTS guidance_md_fa text;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_catalog.pg_constraint
        WHERE conrelid = 'pulsar.table_1'::regclass
          AND conname = 'fk_table_1_ref_table_1'
    ) THEN
        ALTER TABLE pulsar.table_1
            ADD CONSTRAINT fk_table_1_ref_table_1
            FOREIGN KEY (owner_row_no)
            REFERENCES pulsar.table_1 (row_no)
            MATCH SIMPLE
            ON UPDATE NO ACTION
            ON DELETE NO ACTION
            NOT VALID;
    END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS ix_table_1_owner_row_no
    ON pulsar.table_1 (owner_row_no);

COMMENT ON COLUMN pulsar.table_1.owner_row_no
IS 'References the methodological Owner rule in pulsar.table_1; it is not a developer ownership field';

COMMENT ON COLUMN pulsar.table_1.guidance_md
IS 'English Markdown guidance for the Colony Table 1 rule';

COMMENT ON COLUMN pulsar.table_1.guidance_md_fa
IS 'Persian Markdown guidance for the Colony Table 1 rule';

-- FUNCTION: pulsar.fn_colony_guidance(bigint, bigint)
-- Modified: 2026-12-11 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram

CREATE OR REPLACE FUNCTION pulsar.fn_colony_guidance_legacy(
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
    v_guidance_markdown jsonb;
    v_selected_guidance_md text;
    v_selected_guidance_md_fa text;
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
                'Use the dedicated Inception workflow to initialize the project root; it is not a Table 1 INSERT decision option.',
                'This evaluation is read-only. Selected PB/SB planning options are created only after explicit developer approval and server-side validation.'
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
    -- Build the selected rule and its bilingual Markdown guidance.
    ---------------------------------------------------------
    IF v_selected_rule_found THEN
        v_selected_guidance_md := NULLIF(to_jsonb(v_selected_rule)->>'guidance_md', '');
        v_selected_guidance_md_fa := NULLIF(to_jsonb(v_selected_rule)->>'guidance_md_fa', '');
        v_guidance_markdown := jsonb_build_object(
            'available',
                v_selected_guidance_md IS NOT NULL
                OR v_selected_guidance_md_fa IS NOT NULL,
            'content_en', v_selected_guidance_md,
            'content_fa', v_selected_guidance_md_fa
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
            'guidance_markdown', v_guidance_markdown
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
            'This evaluation is read-only. Selected PB/SB planning options are created only after explicit developer approval and server-side validation.'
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

ALTER FUNCTION pulsar.fn_colony_guidance_legacy(bigint, bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_guidance_legacy(bigint, bigint)
    IS 'Provides read-only Colony guidance using the exact four-field methodology mapping; does not infer transitions from PB titles, types, or statuses.';



-- Create one explicitly selected Table 1 Insert work product in PB or SB.
CREATE OR REPLACE FUNCTION pulsar.fn_colony_create_table1_backlog_item(
    p_c_project_id bigint,
    p_table1_row_no integer,
    p_c_pb_id bigint DEFAULT NULL::bigint
)
RETURNS jsonb
LANGUAGE plpgsql
VOLATILE
PARALLEL UNSAFE
AS $colony_create$
DECLARE
    v_project pulsar.t_cln_project%ROWTYPE;
    v_rule pulsar.table_1%ROWTYPE;
    v_owner_rule pulsar.table_1%ROWTYPE;
    v_owner_pb pulsar.t_cln_product_backlog%ROWTYPE;
    v_owner_sb pulsar.t_cln_sprint_backlog%ROWTYPE;
    v_parent_pb_id bigint;
    v_owner_record_id bigint;
    v_owner_status text;
    v_owner_match_count bigint;
    v_start_state text;
    v_record_id bigint;
    v_record_code varchar(50);
    v_title varchar(500);
    v_type varchar(30);
    v_description text;
    v_backlog text;
BEGIN
    IF p_c_project_id IS NULL OR p_table1_row_no IS NULL THEN
        RAISE EXCEPTION 'Project ID and Table 1 row number are required.';
    END IF;

    SELECT *
    INTO v_project
    FROM pulsar.t_cln_project
    WHERE c_project_id = p_c_project_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Project % does not exist.', p_c_project_id;
    END IF;

    SELECT *
    INTO v_rule
    FROM pulsar.table_1
    WHERE row_no = p_table1_row_no
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Table 1 row % does not exist.', p_table1_row_no;
    END IF;

    v_backlog := upper(btrim(COALESCE(v_rule.backlog, '')));
    IF upper(btrim(COALESCE(v_rule.action, ''))) <> 'INSERT'
       OR v_backlog NOT IN ('PB', 'SB')
       OR v_rule.owner_row_no IS NULL
       OR NULLIF(btrim(COALESCE(v_rule.pbi_sbi, '')), '') IS NULL
       OR NULLIF(btrim(COALESCE(v_rule.inquiry, '')), '') IS NULL
       OR NULLIF(btrim(COALESCE(v_rule.event, '')), '') IS NULL
       OR NULLIF(btrim(COALESCE(v_rule.reaction, '')), '') IS NULL
    THEN
        RAISE EXCEPTION 'Table 1 row % is not a valid, owner-dependent PB/SB Insert rule.', p_table1_row_no;
    END IF;

    SELECT *
    INTO v_owner_rule
    FROM pulsar.table_1
    WHERE row_no = v_rule.owner_row_no
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Owner Table 1 row % does not exist.', v_rule.owner_row_no;
    END IF;

    IF upper(btrim(COALESCE(v_owner_rule.backlog, ''))) = 'PB' THEN
        SELECT COUNT(*)
        INTO v_owner_match_count
        FROM pulsar.t_cln_product_backlog AS owner_pb
        WHERE owner_pb.c_project_id = p_c_project_id
          AND owner_pb.c_pb_is_active IS TRUE
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_backlog, ''))) = upper(btrim(COALESCE(v_owner_rule.backlog, '')))
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_owner_rule.inquiry, '')))
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_event, ''))) = upper(btrim(COALESCE(v_owner_rule.event, '')))
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_reaction, ''))) = upper(btrim(COALESCE(v_owner_rule.reaction, '')));

        IF v_owner_match_count <> 1 THEN
            RAISE EXCEPTION 'Owner row % resolves to % active PB records; exactly one is required.',
                v_rule.owner_row_no, v_owner_match_count;
        END IF;

        SELECT owner_pb.*
        INTO v_owner_pb
        FROM pulsar.t_cln_product_backlog AS owner_pb
        WHERE owner_pb.c_project_id = p_c_project_id
          AND owner_pb.c_pb_is_active IS TRUE
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_backlog, ''))) = upper(btrim(COALESCE(v_owner_rule.backlog, '')))
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_owner_rule.inquiry, '')))
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_event, ''))) = upper(btrim(COALESCE(v_owner_rule.event, '')))
          AND upper(btrim(COALESCE(owner_pb.c_pb_colony_reaction, ''))) = upper(btrim(COALESCE(v_owner_rule.reaction, '')))
        ORDER BY owner_pb.c_pb_id
        LIMIT 1
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'The active PB record for Owner row % is missing.', v_rule.owner_row_no;
        END IF;
        v_parent_pb_id := v_owner_pb.c_pb_id;
        v_owner_record_id := v_owner_pb.c_pb_id;
        v_owner_status := v_owner_pb.c_pb_status;

    ELSIF upper(btrim(COALESCE(v_owner_rule.backlog, ''))) = 'SB' THEN
        SELECT COUNT(*)
        INTO v_owner_match_count
        FROM pulsar.t_cln_sprint_backlog AS owner_sb
        INNER JOIN pulsar.t_cln_product_backlog AS owner_parent
            ON owner_parent.c_pb_id = owner_sb.c_pb_id
        WHERE owner_parent.c_project_id = p_c_project_id
          AND owner_sb.c_sb_is_active IS TRUE
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_backlog, ''))) = upper(btrim(COALESCE(v_owner_rule.backlog, '')))
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_owner_rule.inquiry, '')))
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_event, ''))) = upper(btrim(COALESCE(v_owner_rule.event, '')))
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_reaction, ''))) = upper(btrim(COALESCE(v_owner_rule.reaction, '')));

        IF v_owner_match_count <> 1 THEN
            RAISE EXCEPTION 'Owner row % resolves to % active SB records; exactly one is required.',
                v_rule.owner_row_no, v_owner_match_count;
        END IF;

        SELECT owner_sb.*
        INTO v_owner_sb
        FROM pulsar.t_cln_sprint_backlog AS owner_sb
        INNER JOIN pulsar.t_cln_product_backlog AS owner_parent
            ON owner_parent.c_pb_id = owner_sb.c_pb_id
        WHERE owner_parent.c_project_id = p_c_project_id
          AND owner_sb.c_sb_is_active IS TRUE
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_backlog, ''))) = upper(btrim(COALESCE(v_owner_rule.backlog, '')))
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_owner_rule.inquiry, '')))
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_event, ''))) = upper(btrim(COALESCE(v_owner_rule.event, '')))
          AND upper(btrim(COALESCE(owner_sb.c_sb_colony_reaction, ''))) = upper(btrim(COALESCE(v_owner_rule.reaction, '')))
        ORDER BY owner_sb.c_sb_id
        LIMIT 1
        FOR UPDATE OF owner_sb;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'The active SB record for Owner row % is missing.', v_rule.owner_row_no;
        END IF;
        v_parent_pb_id := v_owner_sb.c_pb_id;
        v_owner_record_id := v_owner_sb.c_sb_id;
        v_owner_status := v_owner_sb.c_sb_status;
    ELSE
        RAISE EXCEPTION 'Owner row % has an unsupported backlog type.', v_rule.owner_row_no;
    END IF;

    IF p_c_pb_id IS NOT NULL AND p_c_pb_id <> v_parent_pb_id THEN
        RAISE EXCEPTION 'The selected PB context does not match the Owner record for Table 1 row %.', p_table1_row_no;
    END IF;

    v_start_state := upper(btrim(COALESCE(v_rule.start_state, '')));
    IF v_start_state <> ''
       AND v_start_state NOT IN (
            'NULL',
            'IF IT DOES NOT EXIST',
            'IF IT DOESN''T EXIST',
            'IF IT DOESN’T EXIST'
       )
       AND upper(btrim(COALESCE(v_owner_status, ''))) <> v_start_state
    THEN
        RAISE EXCEPTION
            'The Owner work item status % does not satisfy Table 1 row % Start State %.',
            COALESCE(v_owner_status, '<NULL>'),
            p_table1_row_no,
            v_rule.start_state;
    END IF;

    IF v_backlog = 'PB' THEN
        SELECT c_pb_id, c_pb_code
        INTO v_record_id, v_record_code
        FROM pulsar.t_cln_product_backlog
        WHERE c_project_id = p_c_project_id
          AND upper(btrim(COALESCE(c_pb_colony_backlog, ''))) = v_backlog
          AND upper(btrim(COALESCE(c_pb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_rule.inquiry, '')))
          AND upper(btrim(COALESCE(c_pb_colony_event, ''))) = upper(btrim(COALESCE(v_rule.event, '')))
          AND upper(btrim(COALESCE(c_pb_colony_reaction, ''))) = upper(btrim(COALESCE(v_rule.reaction, '')))
          AND (
            c_pb_parent_id = v_parent_pb_id
            OR (
                c_pb_parent_id IS NULL
                AND EXISTS (
                    SELECT 1
                    FROM pulsar.table_1 AS owner_root
                    WHERE owner_root.row_no = v_rule.owner_row_no
                      AND owner_root.owner_row_no IS NULL
                      AND upper(btrim(COALESCE(owner_root.backlog, ''))) = 'PB'
                      AND upper(btrim(COALESCE(owner_root.event, ''))) = 'COLONY INCEPTION'
                      AND upper(btrim(COALESCE(owner_root.reaction, ''))) = 'START'
                )
            )
          )
        ORDER BY c_pb_id
        LIMIT 1;

        IF FOUND THEN
            RETURN jsonb_build_object(
                'status', CASE
                    WHEN EXISTS (
                        SELECT 1 FROM pulsar.t_cln_product_backlog
                        WHERE c_pb_id = v_record_id AND c_pb_is_active IS TRUE
                    ) THEN 'ALREADY_EXISTS'
                    ELSE 'INACTIVE_MATCH_EXISTS'
                END,
                'project_id', p_c_project_id,
                'table_1_row_no', p_table1_row_no,
                'backlog', 'PB',
                'record_id', v_record_id,
                'record_code', v_record_code
            );
        END IF;
    ELSE
        SELECT c_sb_id, c_sb_code
        INTO v_record_id, v_record_code
        FROM pulsar.t_cln_sprint_backlog
        WHERE c_pb_id = v_parent_pb_id
          AND upper(btrim(COALESCE(c_sb_colony_backlog, ''))) = v_backlog
          AND upper(btrim(COALESCE(c_sb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_rule.inquiry, '')))
          AND upper(btrim(COALESCE(c_sb_colony_event, ''))) = upper(btrim(COALESCE(v_rule.event, '')))
          AND upper(btrim(COALESCE(c_sb_colony_reaction, ''))) = upper(btrim(COALESCE(v_rule.reaction, '')))
        ORDER BY c_sb_id
        LIMIT 1;

        IF FOUND THEN
            RETURN jsonb_build_object(
                'status', CASE
                    WHEN EXISTS (
                        SELECT 1 FROM pulsar.t_cln_sprint_backlog
                        WHERE c_sb_id = v_record_id AND c_sb_is_active IS TRUE
                    ) THEN 'ALREADY_EXISTS'
                    ELSE 'INACTIVE_MATCH_EXISTS'
                END,
                'project_id', p_c_project_id,
                'table_1_row_no', p_table1_row_no,
                'backlog', 'SB',
                'record_id', v_record_id,
                'record_code', v_record_code,
                'parent_pb_id', v_parent_pb_id
            );
        END IF;
    END IF;

    v_title := left(COALESCE(NULLIF(btrim(v_rule.pbi_sbi), ''), v_rule.inquiry), 500);
    v_type := left(
        upper(trim(both '_' from regexp_replace(
            COALESCE(NULLIF(v_rule.pbi_sbi, ''), v_rule.inquiry),
            '[^A-Za-z0-9]+',
            '_',
            'g'
        ))),
        30
    );
    v_description := format(
        'Created from Colony Table 1 row %s after explicit developer selection. RP: %s; Event: %s; Reaction: %s; Inquiry: %s; Action: %s; Start State: %s; Final State: %s. Owner Table 1 row: %s; Owner work record ID: %s; Parent PB ID: %s.',
        v_rule.row_no,
        COALESCE(v_rule.rp, ''),
        v_rule.event,
        v_rule.reaction,
        v_rule.inquiry,
        v_rule.action,
        COALESCE(v_rule.start_state, ''),
        COALESCE(v_rule.final_state, ''),
        v_rule.owner_row_no,
        v_owner_record_id,
        v_parent_pb_id
    );

    IF v_backlog = 'PB' THEN
        v_record_code := 'PB-' || p_c_project_id::text || '-T1-' || p_table1_row_no::text || '-' || substr(md5(p_c_project_id::text || ':' || p_table1_row_no::text || ':' || v_parent_pb_id::text), 1, 8);
        INSERT INTO pulsar.t_cln_product_backlog (
            c_pb_code, c_pb_title, c_pb_description, c_pb_type, c_pb_source,
            c_project_id, c_pb_parent_id,
            c_pb_colony_backlog, c_pb_colony_inquiry, c_pb_colony_event, c_pb_colony_reaction
        )
        VALUES (
            v_record_code, v_title, v_description,
            COALESCE(NULLIF(v_type, ''), 'COLONY_ITEM'), 'COLONY',
            p_c_project_id, v_parent_pb_id,
            v_rule.backlog, v_rule.inquiry, v_rule.event, v_rule.reaction
        )
        RETURNING c_pb_id INTO v_record_id;
    ELSE
        v_record_code := 'SB-' || p_c_project_id::text || '-T1-' || p_table1_row_no::text || '-' || substr(md5(p_c_project_id::text || ':' || p_table1_row_no::text || ':' || v_parent_pb_id::text), 1, 8);
        INSERT INTO pulsar.t_cln_sprint_backlog (
            c_sb_code, c_sb_title, c_sb_description, c_pb_id, c_sb_type, c_sb_source,
            c_sb_colony_backlog, c_sb_colony_inquiry, c_sb_colony_event, c_sb_colony_reaction
        )
        VALUES (
            v_record_code, v_title, v_description, v_parent_pb_id,
            COALESCE(NULLIF(v_type, ''), 'COLONY_ITEM'), 'COLONY',
            v_rule.backlog, v_rule.inquiry, v_rule.event, v_rule.reaction
        )
        RETURNING c_sb_id INTO v_record_id;
    END IF;

    RETURN jsonb_build_object(
        'status', 'CREATED',
        'project_id', p_c_project_id,
        'table_1_row_no', p_table1_row_no,
        'backlog', v_backlog,
        'record_id', v_record_id,
        'record_code', v_record_code,
        'title', v_title,
        'parent_pb_id', v_parent_pb_id,
        'message', format('%s work product created from Colony Table 1 row %s.', v_backlog, p_table1_row_no)
    );
END;
$colony_create$;

ALTER FUNCTION pulsar.fn_colony_create_table1_backlog_item(bigint, integer, bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_create_table1_backlog_item(bigint, integer, bigint)
IS 'Creates one developer-selected Colony Table 1 PB/SB planning work item after revalidating its exact rule, Owner record, Start State, and project context; idempotent and transaction-owned by the caller.';

-- Deterministic, read-only Table 1 matrix. Unknown semantics remain explicit.
CREATE OR REPLACE FUNCTION pulsar.fn_colony_table1_state_matrix(
    p_c_project_id bigint,
    p_c_pb_id bigint,
    p_legacy_result jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
PARALLEL UNSAFE
AS $$
DECLARE
    v_rule record;
    v_owner_row_no integer;
    v_owner_column_available boolean;
    v_guidance_md_column_available boolean;
    v_guidance_md_fa_column_available boolean;
    v_guidance_md text;
    v_guidance_md_fa text;
    v_owner_record jsonb;
    v_owner_parent_pb_id bigint;
    v_start_state text;
    v_start_state_matches boolean := false;
    v_owner_record_count bigint;
    v_existing_count bigint;
    v_active_existing_count bigint;
    v_existing_records jsonb;
    v_candidate jsonb;
    v_option jsonb;
    v_rule_entry jsonb;
    v_rule_matrix jsonb := '[]'::jsonb;
    v_options jsonb := '[]'::jsonb;
    v_compatibility jsonb := '[]'::jsonb;
    v_has_compatible_option boolean;
    v_status text;
    v_reason text;
    v_dependency_status text;
    v_rule_action text;
    v_backlog text;
    v_option_count integer := 0;
    v_table1_rule_count bigint := 0;
    v_i integer;
    v_j integer;
    v_summary jsonb;
    v_warnings jsonb := '[]'::jsonb;
    v_unresolved_count bigint := 0;
    v_owner_unassigned_count bigint := 0;
    v_owner_root_count bigint := 0;
    v_owner_cycle_rows integer[] := ARRAY[]::integer[];
BEGIN
    IF p_c_project_id IS NULL OR NOT EXISTS (
        SELECT 1
        FROM pulsar.t_cln_project AS p
        WHERE p.c_project_id = p_c_project_id
    ) THEN
        RETURN jsonb_build_object(
            'engine_version', '1.0',
            'status', 'PROJECT_CONTEXT_UNAVAILABLE',
            'rule_evaluation_matrix', '[]'::jsonb,
            'development_decision', jsonb_build_object(
                'options', '[]'::jsonb,
                'compatibility_matrix', '[]'::jsonb,
                'selection_mode', 'DISABLED'
            ),
            'warnings', jsonb_build_array(
                'A valid project context is required for Table 1 evaluation.'
            )
        );
    END IF;

    SELECT COUNT(*) INTO v_table1_rule_count
    FROM pulsar.table_1;

    SELECT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'pulsar'
          AND table_name = 'table_1'
          AND column_name = 'owner_row_no'
    )
    INTO v_owner_column_available;

    SELECT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'pulsar'
          AND table_name = 'table_1'
          AND column_name = 'guidance_md'
    )
    INTO v_guidance_md_column_available;

    SELECT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'pulsar'
          AND table_name = 'table_1'
          AND column_name = 'guidance_md_fa'
    )
    INTO v_guidance_md_fa_column_available;

    IF v_owner_column_available THEN
        WITH RECURSIVE owner_walk(
            start_row_no,
            current_row_no,
            owner_path,
            cycle_detected
        ) AS (
            SELECT
                t.row_no,
                t.row_no,
                ARRAY[t.row_no]::integer[],
                false
            FROM pulsar.table_1 AS t

            UNION ALL

            SELECT
                walk.start_row_no,
                current_rule.owner_row_no,
                walk.owner_path || current_rule.owner_row_no,
                current_rule.owner_row_no = ANY(walk.owner_path)
            FROM owner_walk AS walk
            INNER JOIN pulsar.table_1 AS current_rule
                ON current_rule.row_no = walk.current_row_no
            WHERE current_rule.owner_row_no IS NOT NULL
              AND NOT walk.cycle_detected
        )
        SELECT COALESCE(
            array_agg(DISTINCT start_row_no)
                FILTER (WHERE cycle_detected),
            ARRAY[]::integer[]
        )
        INTO v_owner_cycle_rows
        FROM owner_walk;
    END IF;

    FOR v_rule IN
        SELECT t.*
        FROM pulsar.table_1 AS t
        ORDER BY t.row_no
    LOOP
        v_owner_row_no := NULL;
        v_guidance_md := NULL;
        v_guidance_md_fa := NULL;
        v_owner_record := NULL;
        v_owner_parent_pb_id := NULL;
        v_start_state := upper(btrim(COALESCE(v_rule.start_state, '')));
        v_start_state_matches := false;
        v_owner_record_count := 0;
        v_existing_count := 0;
        v_active_existing_count := 0;
        v_existing_records := '[]'::jsonb;
        v_candidate := NULL;
        v_status := 'UNRESOLVED';
        v_reason := 'The rule is inventoried, but its complete event and lifecycle-state semantics are not yet proven by the current project evidence.';
        v_dependency_status := 'UNRESOLVED';
        v_rule_action := upper(btrim(COALESCE(v_rule.action, '')));
        v_backlog := upper(btrim(COALESCE(v_rule.backlog, '')));

        IF v_owner_column_available THEN
            v_owner_row_no := v_rule.owner_row_no;
        END IF;

        IF v_guidance_md_column_available THEN
            v_guidance_md := NULLIF(v_rule.guidance_md, '');
        END IF;

        IF v_guidance_md_fa_column_available THEN
            EXECUTE 'SELECT NULLIF(guidance_md_fa, '''') FROM pulsar.table_1 WHERE row_no = $1'
            INTO v_guidance_md_fa
            USING v_rule.row_no;
        END IF;

        IF v_backlog = 'PB' THEN
            SELECT
                COUNT(*),
                COUNT(*) FILTER (WHERE b.c_pb_is_active IS TRUE),
                COALESCE(
                    jsonb_agg(
                        jsonb_build_object(
                            'record_id', b.c_pb_id,
                            'record_code', b.c_pb_code,
                            'title', b.c_pb_title,
                            'management_status', b.c_pb_status,
                            'is_active', b.c_pb_is_active,
                            'owner_id', b.c_pb_owner_id,
                            'assignee_id', b.c_pb_assignee_id,
                            'parent_id', b.c_pb_parent_id
                        )
                        ORDER BY b.c_pb_id
                    ),
                    '[]'::jsonb
                )
            INTO v_existing_count, v_active_existing_count, v_existing_records
            FROM pulsar.t_cln_product_backlog AS b
            WHERE b.c_project_id = p_c_project_id
              AND upper(btrim(COALESCE(b.c_pb_colony_backlog, ''))) = v_backlog
              AND upper(btrim(COALESCE(b.c_pb_colony_inquiry, ''))) =
                    upper(btrim(COALESCE(v_rule.inquiry, '')))
              AND upper(btrim(COALESCE(b.c_pb_colony_event, ''))) =
                    upper(btrim(COALESCE(v_rule.event, '')))
              AND upper(btrim(COALESCE(b.c_pb_colony_reaction, ''))) =
                    upper(btrim(COALESCE(v_rule.reaction, '')));
        ELSIF v_backlog = 'SB' THEN
            SELECT
                COUNT(*),
                COUNT(*) FILTER (WHERE sb.c_sb_is_active IS TRUE),
                COALESCE(
                    jsonb_agg(
                        jsonb_build_object(
                            'record_id', sb.c_sb_id,
                            'record_code', sb.c_sb_code,
                            'title', sb.c_sb_title,
                            'management_status', sb.c_sb_status,
                            'lifecycle_state_id', sb.c61_state,
                            'is_active', sb.c_sb_is_active,
                            'owner_id', sb.c_sb_owner_id,
                            'assignee_id', sb.c_sb_assignee_id,
                            'parent_pb_id', sb.c_pb_id
                        )
                        ORDER BY sb.c_sb_id
                    ),
                    '[]'::jsonb
                )
            INTO v_existing_count, v_active_existing_count, v_existing_records
            FROM pulsar.t_cln_sprint_backlog AS sb
            INNER JOIN pulsar.t_cln_product_backlog AS pb
                ON pb.c_pb_id = sb.c_pb_id
            WHERE pb.c_project_id = p_c_project_id
              AND (p_c_pb_id IS NULL OR sb.c_pb_id = p_c_pb_id)
              AND upper(btrim(COALESCE(sb.c_sb_colony_backlog, ''))) = v_backlog
              AND upper(btrim(COALESCE(sb.c_sb_colony_inquiry, ''))) =
                    upper(btrim(COALESCE(v_rule.inquiry, '')))
              AND upper(btrim(COALESCE(sb.c_sb_colony_event, ''))) =
                    upper(btrim(COALESCE(v_rule.event, '')))
              AND upper(btrim(COALESCE(sb.c_sb_colony_reaction, ''))) =
                    upper(btrim(COALESCE(v_rule.reaction, '')));
        ELSE
            v_status := 'NOT_APPLICABLE';
            v_reason := 'The Table 1 backlog value is not a supported PB or SB destination.';
        END IF;

        IF v_owner_column_available AND v_rule.row_no = ANY(v_owner_cycle_rows) THEN
            v_dependency_status := 'OWNER_CYCLE_DETECTED';
        ELSIF v_owner_column_available AND v_owner_row_no IS NOT NULL THEN
            IF NOT EXISTS (
                SELECT 1
                FROM pulsar.table_1 AS owner_rule
                WHERE owner_rule.row_no = v_owner_row_no
            ) THEN
                v_dependency_status := 'INVALID_OWNER_REFERENCE';
            ELSIF v_owner_row_no = v_rule.row_no THEN
                v_dependency_status := 'SELF_REFERENCE';
            ELSE
                SELECT COUNT(*)
                INTO v_owner_record_count
                FROM (
                    SELECT owner_pb.c_pb_id AS owner_record_id
                    FROM pulsar.table_1 AS owner_rule
                    INNER JOIN pulsar.t_cln_product_backlog AS owner_pb
                        ON owner_pb.c_project_id = p_c_project_id
                       AND owner_pb.c_pb_is_active IS TRUE
                       AND upper(btrim(COALESCE(owner_pb.c_pb_colony_backlog, ''))) =
                            upper(btrim(COALESCE(owner_rule.backlog, '')))
                       AND upper(btrim(COALESCE(owner_pb.c_pb_colony_inquiry, ''))) =
                            upper(btrim(COALESCE(owner_rule.inquiry, '')))
                       AND upper(btrim(COALESCE(owner_pb.c_pb_colony_event, ''))) =
                            upper(btrim(COALESCE(owner_rule.event, '')))
                       AND upper(btrim(COALESCE(owner_pb.c_pb_colony_reaction, ''))) =
                            upper(btrim(COALESCE(owner_rule.reaction, '')))
                    WHERE owner_rule.row_no = v_owner_row_no
                      AND upper(btrim(COALESCE(owner_rule.backlog, ''))) = 'PB'

                    UNION ALL

                    SELECT owner_sb.c_sb_id AS owner_record_id
                    FROM pulsar.table_1 AS owner_rule
                    INNER JOIN pulsar.t_cln_sprint_backlog AS owner_sb
                        ON owner_sb.c_sb_is_active IS TRUE
                       AND upper(btrim(COALESCE(owner_sb.c_sb_colony_backlog, ''))) =
                            upper(btrim(COALESCE(owner_rule.backlog, '')))
                       AND upper(btrim(COALESCE(owner_sb.c_sb_colony_inquiry, ''))) =
                            upper(btrim(COALESCE(owner_rule.inquiry, '')))
                       AND upper(btrim(COALESCE(owner_sb.c_sb_colony_event, ''))) =
                            upper(btrim(COALESCE(owner_rule.event, '')))
                       AND upper(btrim(COALESCE(owner_sb.c_sb_colony_reaction, ''))) =
                            upper(btrim(COALESCE(owner_rule.reaction, '')))
                    INNER JOIN pulsar.t_cln_product_backlog AS owner_parent
                        ON owner_parent.c_pb_id = owner_sb.c_pb_id
                       AND owner_parent.c_project_id = p_c_project_id
                    WHERE owner_rule.row_no = v_owner_row_no
                      AND upper(btrim(COALESCE(owner_rule.backlog, ''))) = 'SB'
                ) AS owner_matches;

                v_dependency_status := CASE
                    WHEN v_owner_record_count = 1 THEN 'OWNER_RECORD_PRESENT'
                    WHEN v_owner_record_count > 1 THEN 'OWNER_RECORD_AMBIGUOUS'
                    ELSE 'OWNER_RECORD_MISSING'
                END;
            END IF;
        ELSIF NOT v_owner_column_available THEN
            v_dependency_status := 'OWNER_COLUMN_MISSING';
        ELSE
            IF upper(btrim(COALESCE(v_rule.backlog, ''))) = 'PB'
               AND upper(btrim(COALESCE(v_rule.event, ''))) = 'COLONY INCEPTION'
               AND upper(btrim(COALESCE(v_rule.reaction, ''))) = 'START'
            THEN
                v_dependency_status := 'ROOT_RULE';
                v_owner_root_count := v_owner_root_count + 1;
            ELSE
                v_dependency_status := 'OWNER_NOT_ASSIGNED';
                v_owner_unassigned_count := v_owner_unassigned_count + 1;
            END IF;
        END IF;

        IF v_dependency_status = 'OWNER_RECORD_PRESENT' AND v_owner_row_no IS NOT NULL THEN
            SELECT
                jsonb_build_object(
                    'record_id', owner_pb.c_pb_id,
                    'record_code', owner_pb.c_pb_code,
                    'title', owner_pb.c_pb_title,
                    'backlog', 'PB',
                    'status', owner_pb.c_pb_status,
                    'parent_pb_id', owner_pb.c_pb_id
                ),
                owner_pb.c_pb_id
            INTO v_owner_record, v_owner_parent_pb_id
            FROM pulsar.table_1 AS owner_rule
            INNER JOIN pulsar.t_cln_product_backlog AS owner_pb
                ON owner_pb.c_project_id = p_c_project_id
               AND owner_pb.c_pb_is_active IS TRUE
               AND upper(btrim(COALESCE(owner_pb.c_pb_colony_backlog, ''))) = upper(btrim(COALESCE(owner_rule.backlog, '')))
               AND upper(btrim(COALESCE(owner_pb.c_pb_colony_inquiry, ''))) = upper(btrim(COALESCE(owner_rule.inquiry, '')))
               AND upper(btrim(COALESCE(owner_pb.c_pb_colony_event, ''))) = upper(btrim(COALESCE(owner_rule.event, '')))
               AND upper(btrim(COALESCE(owner_pb.c_pb_colony_reaction, ''))) = upper(btrim(COALESCE(owner_rule.reaction, '')))
            WHERE owner_rule.row_no = v_owner_row_no
              AND upper(btrim(COALESCE(owner_rule.backlog, ''))) = 'PB'
            ORDER BY owner_pb.c_pb_id
            LIMIT 1;

            IF v_owner_record IS NULL THEN
                SELECT
                    jsonb_build_object(
                        'record_id', owner_sb.c_sb_id,
                        'record_code', owner_sb.c_sb_code,
                        'title', owner_sb.c_sb_title,
                        'backlog', 'SB',
                        'status', owner_sb.c_sb_status,
                        'parent_pb_id', owner_sb.c_pb_id
                    ),
                    owner_sb.c_pb_id
                INTO v_owner_record, v_owner_parent_pb_id
                FROM pulsar.table_1 AS owner_rule
                INNER JOIN pulsar.t_cln_sprint_backlog AS owner_sb
                    ON owner_sb.c_sb_is_active IS TRUE
                   AND upper(btrim(COALESCE(owner_sb.c_sb_colony_backlog, ''))) = upper(btrim(COALESCE(owner_rule.backlog, '')))
                   AND upper(btrim(COALESCE(owner_sb.c_sb_colony_inquiry, ''))) = upper(btrim(COALESCE(owner_rule.inquiry, '')))
                   AND upper(btrim(COALESCE(owner_sb.c_sb_colony_event, ''))) = upper(btrim(COALESCE(owner_rule.event, '')))
                   AND upper(btrim(COALESCE(owner_sb.c_sb_colony_reaction, ''))) = upper(btrim(COALESCE(owner_rule.reaction, '')))
                INNER JOIN pulsar.t_cln_product_backlog AS owner_parent
                    ON owner_parent.c_pb_id = owner_sb.c_pb_id
                   AND owner_parent.c_project_id = p_c_project_id
                WHERE owner_rule.row_no = v_owner_row_no
                  AND upper(btrim(COALESCE(owner_rule.backlog, ''))) = 'SB'
                ORDER BY owner_sb.c_sb_id
                LIMIT 1;
            END IF;
        END IF;

        IF v_owner_record IS NOT NULL AND v_owner_parent_pb_id IS NOT NULL THEN
            IF v_backlog = 'PB' THEN
                SELECT COUNT(*), COUNT(*) FILTER (WHERE item.c_pb_is_active IS TRUE)
                INTO v_existing_count, v_active_existing_count
                FROM pulsar.t_cln_product_backlog AS item
                WHERE item.c_project_id = p_c_project_id
                  AND (
                    item.c_pb_parent_id = v_owner_parent_pb_id
                    OR (
                        item.c_pb_parent_id IS NULL
                        AND EXISTS (
                            SELECT 1
                            FROM pulsar.table_1 AS owner_root
                            WHERE owner_root.row_no = v_owner_row_no
                              AND owner_root.owner_row_no IS NULL
                              AND upper(btrim(COALESCE(owner_root.backlog, ''))) = 'PB'
                              AND upper(btrim(COALESCE(owner_root.event, ''))) = 'COLONY INCEPTION'
                              AND upper(btrim(COALESCE(owner_root.reaction, ''))) = 'START'
                        )
                    )
                  )
                  AND upper(btrim(COALESCE(item.c_pb_colony_backlog, ''))) = v_backlog
                  AND upper(btrim(COALESCE(item.c_pb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_rule.inquiry, '')))
                  AND upper(btrim(COALESCE(item.c_pb_colony_event, ''))) = upper(btrim(COALESCE(v_rule.event, '')))
                  AND upper(btrim(COALESCE(item.c_pb_colony_reaction, ''))) = upper(btrim(COALESCE(v_rule.reaction, '')));
            ELSIF v_backlog = 'SB' THEN
                SELECT COUNT(*), COUNT(*) FILTER (WHERE item.c_sb_is_active IS TRUE)
                INTO v_existing_count, v_active_existing_count
                FROM pulsar.t_cln_sprint_backlog AS item
                WHERE item.c_pb_id = v_owner_parent_pb_id
                  AND upper(btrim(COALESCE(item.c_sb_colony_backlog, ''))) = v_backlog
                  AND upper(btrim(COALESCE(item.c_sb_colony_inquiry, ''))) = upper(btrim(COALESCE(v_rule.inquiry, '')))
                  AND upper(btrim(COALESCE(item.c_sb_colony_event, ''))) = upper(btrim(COALESCE(v_rule.event, '')))
                  AND upper(btrim(COALESCE(item.c_sb_colony_reaction, ''))) = upper(btrim(COALESCE(v_rule.reaction, '')));
            END IF;
        END IF;

        IF v_owner_record IS NOT NULL THEN
            IF v_start_state = ''
               OR v_start_state IN (
                    'NULL',
                    'IF IT DOES NOT EXIST',
                    'IF IT DOESN''T EXIST',
                    'IF IT DOESN’T EXIST'
               )
            THEN
                v_start_state_matches := v_existing_count = 0;
            ELSE
                v_start_state_matches :=
                    upper(btrim(COALESCE(v_owner_record->>'status', ''))) = v_start_state;
            END IF;
        END IF;

        SELECT action_item
        INTO v_candidate
        FROM jsonb_array_elements(
            CASE
                WHEN jsonb_typeof(p_legacy_result->'recommended_actions') = 'array'
                THEN p_legacy_result->'recommended_actions'
                ELSE '[]'::jsonb
            END
        ) AS action_item
        WHERE v_rule_action = 'INSERT'
          AND NULLIF(action_item->>'rule_row_no', '')::integer = v_rule.row_no
          AND action_item->>'action_code' IN (
              'RUN_COLONY_INCEPTION',
              'CREATE_PRIMARY_USECASE'
          )
        LIMIT 1;

        IF v_candidate IS NULL
           AND v_rule_action = 'INSERT'
           AND v_backlog IN ('PB', 'SB')
           AND v_owner_row_no IS NOT NULL
           AND v_dependency_status = 'OWNER_RECORD_PRESENT'
           AND v_owner_record IS NOT NULL
           AND v_start_state_matches IS TRUE
           AND v_existing_count = 0
           AND NULLIF(btrim(COALESCE(v_rule.pbi_sbi, '')), '') IS NOT NULL
           AND NULLIF(btrim(COALESCE(v_rule.inquiry, '')), '') IS NOT NULL
           AND NULLIF(btrim(COALESCE(v_rule.event, '')), '') IS NOT NULL
           AND NULLIF(btrim(COALESCE(v_rule.reaction, '')), '') IS NOT NULL
           AND (p_c_pb_id IS NULL OR v_owner_parent_pb_id = p_c_pb_id)
        THEN
            v_candidate := jsonb_build_object(
                'action_code', 'CREATE_TABLE1_ROW_' || v_rule.row_no::text,
                'rule_row_no', v_rule.row_no,
                'label', COALESCE(NULLIF(v_rule.pbi_sbi, ''), v_rule.inquiry),
                'action_type', 'CREATE_BACKLOG_ITEM',
                'requires_developer_selection', true
            );
            v_status := 'ELIGIBLE';
            v_reason := 'The verified Owner work item matches this rule’s Start State, and no matching PB/SB planning item exists. The developer may create a work item to perform the declared Table 1 action.';
        END IF;

        IF v_candidate IS NOT NULL AND v_rule_action = 'INSERT' THEN
            v_status := 'ELIGIBLE';
            IF v_candidate->>'action_code' NOT LIKE 'CREATE_TABLE1_ROW_%' THEN
                v_reason := 'The existing authoritative guidance path has explicitly offered this Table 1 rule for the current project context.';
            END IF;
        ELSIF v_status <> 'NOT_APPLICABLE' THEN
            IF v_rule_action IN ('INSERT', '(CREATE)')
               AND v_active_existing_count > 0 THEN
                v_status := 'DUPLICATE';
                v_reason := 'An active planning record with the exact Table 1 backlog, inquiry, event, and reaction mapping already exists in this project context. This means planned, not necessarily completed.';
            ELSIF v_rule_action IN ('INSERT', '(CREATE)')
               AND v_existing_count > 0
               AND v_active_existing_count = 0 THEN
                v_status := 'UNRESOLVED';
                v_reason := 'Only inactive matching planning records exist. The Colony reactivation or supersession policy must be defined before another record can be proposed.';
            ELSIF v_dependency_status = 'INVALID_OWNER_REFERENCE'
               OR v_dependency_status = 'SELF_REFERENCE'
               OR v_dependency_status = 'OWNER_CYCLE_DETECTED'
               OR v_dependency_status = 'OWNER_RECORD_MISSING' THEN
                v_status := 'BLOCKED';
                v_reason := 'The declared Owner rule is invalid or its corresponding project work record is not present.';
            ELSIF v_dependency_status = 'OWNER_RECORD_PRESENT' THEN
                v_status := 'CONDITIONAL';
                v_reason := 'The Owner work record exists, but event evidence and Colony lifecycle-state semantics must still be validated before this rule can be offered.';
            ELSIF v_rule_action = 'UPDATE' AND v_existing_count > 0 THEN
                v_status := 'UNRESOLVED';
                v_reason := 'A matching PB/SB record exists, but the current schema does not yet provide an authoritative mapping from its management/lifecycle state to this Table 1 Start State and Final State.';
            ELSE
                v_status := 'UNRESOLVED';
                v_reason := 'The current project evidence does not prove the triggering event and required Colony state for this rule.';
            END IF;
        END IF;

        IF v_status = 'UNRESOLVED' THEN
            v_unresolved_count := v_unresolved_count + 1;
        END IF;

        v_rule_entry := jsonb_build_object(
            'row_no', v_rule.row_no,
            'pbi_sbi', v_rule.pbi_sbi,
            'rp', v_rule.rp,
            'backlog', v_rule.backlog,
            'start_state', v_rule.start_state,
            'final_state', v_rule.final_state,
            'action', v_rule.action,
            'inquiry', v_rule.inquiry,
            'reaction', v_rule.reaction,
            'event', v_rule.event,
            'owner_row_no', v_owner_row_no,
            'owner_status', v_dependency_status,
            'owner_record', v_owner_record,
            'existing_record_count', v_existing_count,
            'active_existing_record_count', v_active_existing_count,
            'existing_records', v_existing_records,
            'guidance_md_available', v_guidance_md IS NOT NULL,
            'guidance_md', v_guidance_md,
            'guidance_md_fa', v_guidance_md_fa,
            'guidance_markdown_available', v_guidance_md IS NOT NULL OR v_guidance_md_fa IS NOT NULL,
            'evaluation_status', v_status,
            'reason', v_reason
        );
        IF v_candidate IS NOT NULL THEN
            v_rule_matrix := v_rule_matrix || jsonb_build_array(v_rule_entry);
        END IF;

        IF v_candidate IS NOT NULL THEN
            v_option := jsonb_build_object(
                'option_id', 'TABLE1:' || v_rule.row_no::text,
                'action_code', v_candidate->>'action_code',
                'rule_row_no', v_rule.row_no,
                'label', COALESCE(
                    NULLIF(v_candidate->>'label', ''),
                    NULLIF(v_rule.pbi_sbi, ''),
                    v_rule.inquiry
                ),
                'description', v_reason,
                'target_backlog', v_rule.backlog,
                'work_product', v_rule.pbi_sbi,
                'event', v_rule.event,
                'reaction', v_rule.reaction,
                'inquiry', v_rule.inquiry,
                'action', v_rule.action,
                'rp', v_rule.rp,
                'owner_row_no', v_owner_row_no,
                'owner_record', v_owner_record,
                'owner_status', v_dependency_status,
                'guidance_md', v_guidance_md,
                'guidance_md_fa', v_guidance_md_fa,
                'selectable', true,
                'selection_compatible', false,
                'execution_contract', CASE
                    WHEN v_candidate->>'action_code' LIKE 'CREATE_TABLE1_ROW_%'
                    THEN 'TABLE1_WORK_ITEM_CREATE'
                    ELSE 'LEGACY_ALLOWLISTED_ACTION'
                END
            );
            v_options := v_options || jsonb_build_array(v_option);
        END IF;
    END LOOP;

    v_option_count := jsonb_array_length(v_options);

    IF v_option_count > 1 THEN
        FOR v_i IN 0..(v_option_count - 2) LOOP
            FOR v_j IN (v_i + 1)..(v_option_count - 1) LOOP
                v_compatibility := v_compatibility || jsonb_build_array(
                    jsonb_build_object(
                        'left_option_id', v_options->v_i->>'option_id',
                        'right_option_id', v_options->v_j->>'option_id',
                        'compatible',
                            (v_options->v_i->>'owner_row_no') = (v_options->v_j->>'owner_row_no'),
                        'status',
                            CASE WHEN (v_options->v_i->>'owner_row_no') = (v_options->v_j->>'owner_row_no')
                                THEN 'COMPATIBLE' ELSE 'SEPARATE_SELECTION' END,
                        'reason',
                            CASE WHEN (v_options->v_i->>'owner_row_no') = (v_options->v_j->>'owner_row_no')
                                THEN 'Both Insert actions create sibling PB/SB records under the same verified Owner record.'
                                ELSE 'Different Owner records must be handled in separate decisions.' END
                    )
                );
            END LOOP;
        END LOOP;

        FOR v_i IN 0..(v_option_count - 1) LOOP
            SELECT EXISTS (
                SELECT 1
                FROM jsonb_array_elements(v_compatibility) AS pair
                WHERE pair->>'compatible' = 'true'
                  AND (
                    pair->>'left_option_id' = v_options->v_i->>'option_id'
                    OR pair->>'right_option_id' = v_options->v_i->>'option_id'
                  )
            )
            INTO v_has_compatible_option;
            v_options := jsonb_set(
                v_options,
                ARRAY[v_i::text, 'selection_compatible'],
                to_jsonb(v_has_compatible_option),
                true
            );
        END LOOP;
    END IF;

    SELECT COALESCE(jsonb_object_agg(status_code, status_count), '{}'::jsonb)
    INTO v_summary
    FROM (
        SELECT
            item->>'evaluation_status' AS status_code,
            COUNT(*) AS status_count
        FROM jsonb_array_elements(v_rule_matrix) AS item
        GROUP BY item->>'evaluation_status'
    ) AS status_summary;

    IF NOT v_owner_column_available THEN
        v_warnings := v_warnings || jsonb_build_array(
            'The Owner column is not available in the deployed Table 1 schema.'
        );
    ELSIF v_owner_unassigned_count > 0 THEN
        v_warnings := v_warnings || jsonb_build_array(
            format(
                '%s non-root Table 1 rows have no Owner reference; dependent rules remain unresolved until their Owner relationships are populated.',
                v_owner_unassigned_count
            )
        );
    END IF;

    IF cardinality(v_owner_cycle_rows) > 0 THEN
        v_warnings := v_warnings || jsonb_build_array(
            format(
                'The Owner graph contains a cycle affecting %s Table 1 rows; those rules are blocked.',
                cardinality(v_owner_cycle_rows)
            )
        );
    END IF;

    IF v_unresolved_count > 0 THEN
        v_warnings := v_warnings || jsonb_build_array(
            'Some rules remain unresolved because the current PB/SB schema does not yet provide a complete authoritative mapping to Table 1 Start State and Final State semantics.'
        );
    END IF;

    v_warnings := v_warnings || jsonb_build_array(
        'Only Table 1 rules with Action = INSERT, whose declared Start State matches a verified active Owner work item and that have no matching PB/SB planning item, are offered for developer selection.',
        'Only an INSERT rule may create a selectable PB/SB planning-record option. UPDATE rules describe work on an existing item and are never offered as new-record creation options.'
    );

    RETURN jsonb_build_object(
        'engine_version', '1.0',
        'status', CASE
            WHEN v_unresolved_count > 0
              OR v_owner_unassigned_count > 0
              OR cardinality(v_owner_cycle_rows) > 0
              OR NOT v_owner_column_available
                THEN 'PARTIAL_SEMANTICS'
            ELSE 'EVALUATED'
        END,
        'context', jsonb_build_object(
            'project_id', p_c_project_id,
            'pb_id', p_c_pb_id,
            'scope', CASE WHEN p_c_pb_id IS NULL THEN 'PROJECT' ELSE 'PB' END
        ),
        'source_schema', jsonb_build_object(
            'owner_column_available', v_owner_column_available,
            'guidance_md_column_available', v_guidance_md_column_available,
            'guidance_md_fa_column_available', v_guidance_md_fa_column_available,
            'table1_rule_count', v_table1_rule_count,
            'actionable_rule_count', jsonb_array_length(v_rule_matrix)
        ),
        'summary', jsonb_build_object(
            'rule_status_counts', v_summary,
            'eligible_option_count', v_option_count,
            'total_decision_option_count', v_option_count,
            'unresolved_rule_count', v_unresolved_count,
            'owner_root_rule_count', v_owner_root_count,
            'owner_unassigned_rule_count', v_owner_unassigned_count,
            'owner_cycle_rule_count', cardinality(v_owner_cycle_rows)
        ),
        'rule_evaluation_matrix', v_rule_matrix,
        'development_decision', jsonb_build_object(
            'options', v_options,
            'compatibility_matrix', v_compatibility,
            'selection_mode', CASE
                WHEN v_option_count = 0 THEN 'NO_OPTIONS_AVAILABLE'
                WHEN v_option_count = 1 THEN 'SINGLE_OPTION_REQUIRES_CONFIRMATION'
                WHEN EXISTS (
                    SELECT 1
                    FROM jsonb_array_elements(v_options) AS option_item
                    WHERE option_item->>'selection_compatible' = 'true'
                ) THEN 'MULTI_SELECT_COMPATIBLE_OPTIONS'
                ELSE 'SINGLE_SELECT_OPTIONS'
            END,
            'mutation_performed', false
        ),
        'warnings', v_warnings
    );
END;
$$;

ALTER FUNCTION pulsar.fn_colony_table1_state_matrix(bigint, bigint, jsonb)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_table1_state_matrix(bigint, bigint, jsonb)
IS 'Evaluates Table 1 rules against project PB/SB evidence and returns only currently actionable planning recommendations with verified Owner and Start State context; does not mutate project data';

-- Preserve the existing guidance behavior while adding the complete matrix contract.
CREATE OR REPLACE FUNCTION pulsar.fn_colony_guidance(
    p_c_project_id bigint,
    p_c_pb_id bigint DEFAULT NULL::bigint
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
PARALLEL UNSAFE
AS $
DECLARE
    v_legacy_result jsonb;
    v_decision_engine jsonb;
    v_colony_item_guidance jsonb := '[]'::jsonb;
    v_insert_recommendations jsonb := '[]'::jsonb;
BEGIN
    v_legacy_result := pulsar.fn_colony_guidance_legacy(
        p_c_project_id,
        p_c_pb_id
    );

    -- A record-creation recommendation is valid only for a Table 1 INSERT rule.
    SELECT COALESCE(jsonb_agg(action_item ORDER BY action_item->>'rule_row_no'), '[]'::jsonb)
    INTO v_insert_recommendations
    FROM jsonb_array_elements(
        CASE
            WHEN jsonb_typeof(v_legacy_result->'recommended_actions') = 'array'
            THEN v_legacy_result->'recommended_actions'
            ELSE '[]'::jsonb
        END
    ) AS action_item
    INNER JOIN pulsar.table_1 AS rule
        ON rule.row_no = NULLIF(action_item->>'rule_row_no', '')::integer
    WHERE upper(btrim(COALESCE(rule.action, ''))) = 'INSERT';

    IF v_legacy_result ? 'recommended_actions' THEN
        v_legacy_result := jsonb_set(
            v_legacy_result,
            '{recommended_actions}',
            v_insert_recommendations,
            true
        );
    END IF;

    v_decision_engine := pulsar.fn_colony_table1_state_matrix(
        p_c_project_id,
        p_c_pb_id,
        v_legacy_result
    );

    -- Story boundaries are explicit metadata derived from the blank separator
    -- rows in the canonical Table 1 source, never inferred from row numbers in UI.
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'story_code', story.story_code,
                'story_order', story.story_order,
                'title_en', story.title_en,
                'title_fa', story.title_fa,
                'summary_en', story.summary_en,
                'summary_fa', story.summary_fa,
                'details_en', story.details_en,
                'details_fa', story.details_fa,
                'source_page', story.source_page,
                'rules', COALESCE((
                    SELECT jsonb_agg(
                        jsonb_build_object(
                            'row_no', rule.row_no,
                            'event', rule.event,
                            'reaction', rule.reaction,
                            'inquiry', rule.inquiry,
                            'action', rule.action,
                            'start_state', rule.start_state,
                            'final_state', rule.final_state,
                            'backlog', rule.backlog,
                            'rp', rule.rp,
                            'pbi_sbi', rule.pbi_sbi,
                            'guidance_md', rule.guidance_md,
                            'guidance_md_fa', rule.guidance_md_fa
                        )
                        ORDER BY story_rule.rule_order
                    )
                    FROM pulsar.t_colony_table1_story_rule AS story_rule
                    INNER JOIN pulsar.table_1 AS rule
                        ON rule.row_no = story_rule.row_no
                    WHERE story_rule.story_code = story.story_code
                ), '[]'::jsonb)
            )
            ORDER BY story.story_order
        ),
        '[]'::jsonb
    )
    INTO v_colony_item_guidance
    FROM pulsar.t_colony_table1_story AS story
    WHERE story.is_active IS TRUE;

    RETURN v_legacy_result || jsonb_build_object(
        'decision_engine', v_decision_engine,
        'decision_engine_version', '1.1',
        'guidance_overview', jsonb_build_object(
            'en', 'Table 1 is a matrix of methodology rules, not a sequential workflow. Story groups are semantic clusters for explanation only; their order and the display order of rules do not prescribe execution. Rule activation is determined by the current project evidence, applicable Events, lifecycle state, and concrete Work Item/Owner instances. Analysis may move across Stories, revisit earlier branches, and activate the same rule repeatedly for distinct instances. INSERT rules may offer creation of new PB/SB items after validation and developer selection; UPDATE rules guide work on existing items and are not creation options.',
            'fa', 'Table 1 ماتریسی از قواعد متدولوژی است، نه یک گردش‌کار ترتیبی. Storyها خوشه‌های معنایی برای توضیح هستند و ترتیب Storyها یا ترتیب نمایشی Ruleها، ترتیب اجرا را تعیین نمی‌کند. فعال‌سازی Rule بر اساس شواهد جاری پروژه، Eventهای مرتبط، وضعیت چرخه عمر و نمونه واقعی Work Item و Owner انجام می‌شود. تحلیل می‌تواند میان Storyهای مختلف حرکت کند، به شاخه‌های قبلی بازگردد و یک Rule را برای نمونه‌های مستقل چندبار فعال کند. Ruleهای INSERT پس از اعتبارسنجی و انتخاب توسعه‌دهنده می‌توانند پیشنهاد ایجاد رکورد جدید PB/SB بدهند؛ Ruleهای UPDATE راهنمای انجام کار روی رکوردهای موجود هستند و گزینه ایجاد رکورد جدید محسوب نمی‌شوند.'
        ),
        'colony_item_guidance', v_colony_item_guidance,
        'colony_item_guidance_count', jsonb_array_length(v_colony_item_guidance)
    );
END;
$;

ALTER FUNCTION pulsar.fn_colony_guidance(bigint, bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_guidance(bigint, bigint)
IS 'Returns actionable Colony development guidance and selectable PB/SB planning options; record creation is delegated to the explicit, server-revalidated fn_colony_create_table1_backlog_item handler';



COMMIT;
