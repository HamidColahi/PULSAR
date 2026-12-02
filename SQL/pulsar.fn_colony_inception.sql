-- FUNCTION: pulsar.fn_colony_inception(bigint)

CREATE OR REPLACE FUNCTION pulsar.fn_colony_inception(
	p_c_project_id bigint)
    RETURNS jsonb
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_project pulsar.t_cln_project%ROWTYPE;
    v_rule pulsar.table_1%ROWTYPE;
    v_existing pulsar.t_cln_product_backlog%ROWTYPE;

    v_pb_id bigint;
    v_pb_code varchar(50);
    v_pb_title varchar(500);
    v_description text;
BEGIN
    -- Lock the project to prevent concurrent initialization.
    SELECT p.*
    INTO v_project
    FROM pulsar.t_cln_project AS p
    WHERE p.c_project_id = p_c_project_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Project % does not exist.',
            p_c_project_id;
    END IF;

    -- Read the Inception rule from Table 1.
    SELECT t.*
    INTO v_rule
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Colony rule row 1 does not exist in pulsar.table_1.';
    END IF;

    -- Validate that row 1 represents PB Inception.
    IF upper(trim(v_rule.backlog)) <> 'PB'
       OR upper(trim(v_rule.event)) <> 'COLONY INCEPTION'
       OR upper(trim(v_rule.reaction)) <> 'START'
    THEN
        RAISE EXCEPTION
            'Table 1 row 1 is not a valid Colony Inception rule.';
    END IF;

    -- Return the existing Inception record if already initialized.
    SELECT b.*
    INTO v_existing
    FROM pulsar.t_cln_product_backlog AS b
    WHERE b.c_project_id = p_c_project_id
      AND b.c_pb_colony_backlog = v_rule.backlog
      AND b.c_pb_colony_inquiry = v_rule.inquiry
      AND b.c_pb_colony_event = v_rule.event
      AND b.c_pb_colony_reaction = v_rule.reaction
    LIMIT 1;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'status', 'ALREADY_INITIALIZED',
            'project_id', p_c_project_id,
            'c_pb_id', v_existing.c_pb_id,
            'c_pb_code', v_existing.c_pb_code,
            'message', 'The project Product Backlog is already initialized.'
        );
    END IF;

    -- Do not initialize over existing PB records without Inception.
    IF EXISTS (
        SELECT 1
        FROM pulsar.t_cln_product_backlog AS b
        WHERE b.c_project_id = p_c_project_id
    ) THEN
        RAISE EXCEPTION
            'Project % already has PB records but no Inception record. Initialization was cancelled.',
            p_c_project_id;
    END IF;

    -- Derive the initial record from the Inception rule.
    v_pb_code := 'PB-' || p_c_project_id::text || '-INIT';
    v_pb_title := COALESCE(
        NULLIF(trim(v_rule.pbi_sbi), ''),
        'Product Backlog'
    );

    v_description := format(
        'Colony Inception. Event: %s; Reaction: %s; Inquiry: %s; Action: %s; Start State: %s; Final State: %s.',
        v_rule.event,
        v_rule.reaction,
        v_rule.inquiry,
        COALESCE(v_rule.action, ''),
        COALESCE(v_rule.start_state, ''),
        COALESCE(v_rule.final_state, '')
    );

    -- Create the initial PB record. Transaction ownership remains with the caller.
    INSERT INTO pulsar.t_cln_product_backlog (
        c_pb_code,
        c_pb_title,
        c_pb_description,
        c_pb_type,
        c_pb_status,
        c_pb_source,
        c_project_id,
        c_pb_colony_backlog,
        c_pb_colony_inquiry,
        c_pb_colony_event,
        c_pb_colony_reaction
    )
    VALUES (
        v_pb_code,
        v_pb_title,
        v_description,
        'PRODUCT_BACKLOG',
        upper(trim(v_rule.final_state)),
        'COLONY',
        p_c_project_id,
        v_rule.backlog,
        v_rule.inquiry,
        v_rule.event,
        v_rule.reaction
    )
    RETURNING c_pb_id INTO v_pb_id;
    RETURN jsonb_build_object(
        'status', 'CREATED',
        'project_id', p_c_project_id,
        'c_pb_id', v_pb_id,
        'c_pb_code', v_pb_code,
        'c_pb_title', v_pb_title,
        'table_1_row_no', v_rule.row_no,
        'colony_event', v_rule.event,
        'message', 'Colony Inception completed. The initial PB record was created.'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_colony_inception(bigint)
    OWNER TO postgres;
