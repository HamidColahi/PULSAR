-- FUNCTION: pulsar.fn_colony_create_primary_usecase(bigint)
-- Purpose: Create the Table_1 row 2 PB work product after explicit developer selection.
-- Version: 1.0 | Date: 2026-12-02
-- Transaction ownership remains with the caller.

CREATE OR REPLACE FUNCTION pulsar.fn_colony_create_primary_usecase(
    p_c_project_id bigint
)
RETURNS jsonb
LANGUAGE plpgsql
VOLATILE
PARALLEL UNSAFE
AS $$
DECLARE
    v_project pulsar.t_cln_project%ROWTYPE;
    v_inception_rule pulsar.table_1%ROWTYPE;
    v_rule pulsar.table_1%ROWTYPE;
    v_existing pulsar.t_cln_product_backlog%ROWTYPE;
    v_pb_id bigint;
    v_pb_code varchar(50);
    v_pb_title varchar(500);
    v_description text;
BEGIN
    IF p_c_project_id IS NULL THEN
        RAISE EXCEPTION 'Project ID is required.';
    END IF;

    SELECT p.*
    INTO v_project
    FROM pulsar.t_cln_project AS p
    WHERE p.c_project_id = p_c_project_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Project % does not exist.', p_c_project_id;
    END IF;

    SELECT t.*
    INTO v_inception_rule
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Colony Table_1 row 1 is missing.';
    END IF;

    IF upper(btrim(COALESCE(v_inception_rule.backlog, ''))) <> 'PB'
       OR upper(btrim(COALESCE(v_inception_rule.event, ''))) <> 'COLONY INCEPTION'
       OR upper(btrim(COALESCE(v_inception_rule.reaction, ''))) <> 'START'
    THEN
        RAISE EXCEPTION 'Colony Table_1 row 1 is not a valid Inception rule.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.t_cln_product_backlog AS pb
        WHERE pb.c_project_id = p_c_project_id
          AND pb.c_pb_colony_backlog = v_inception_rule.backlog
          AND pb.c_pb_colony_inquiry = v_inception_rule.inquiry
          AND pb.c_pb_colony_event = v_inception_rule.event
          AND pb.c_pb_colony_reaction = v_inception_rule.reaction
    ) THEN
        RAISE EXCEPTION 'Colony Inception must exist before Primary Usecase creation.';
    END IF;

    SELECT t.*
    INTO v_rule
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 2;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Colony Table_1 row 2 is missing.';
    END IF;

    IF upper(btrim(COALESCE(v_rule.backlog, ''))) <> 'PB'
       OR upper(btrim(COALESCE(v_rule.action, ''))) <> 'INSERT'
       OR upper(btrim(COALESCE(v_rule.inquiry, ''))) <> 'USECASE'
       OR upper(btrim(COALESCE(v_rule.event, ''))) <> 'DERIVING USECASE'
       OR upper(btrim(COALESCE(v_rule.reaction, ''))) <> 'REQUEST'
       OR upper(btrim(COALESCE(v_rule.pbi_sbi, ''))) <> 'PRIMARY USECASE'
       OR upper(btrim(COALESCE(v_rule.start_state, ''))) <> 'NULL'
       OR upper(btrim(COALESCE(v_rule.final_state, ''))) <> 'CREATE'
    THEN
        RAISE EXCEPTION 'Colony Table_1 row 2 does not define the expected Primary Usecase insert.';
    END IF;

    SELECT pb.*
    INTO v_existing
    FROM pulsar.t_cln_product_backlog AS pb
    WHERE pb.c_project_id = p_c_project_id
      AND pb.c_pb_colony_backlog = v_rule.backlog
      AND pb.c_pb_colony_inquiry = v_rule.inquiry
      AND pb.c_pb_colony_event = v_rule.event
      AND pb.c_pb_colony_reaction = v_rule.reaction
    ORDER BY pb.c_pb_id
    LIMIT 1;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'status', 'ALREADY_EXISTS',
            'project_id', p_c_project_id,
            'c_pb_id', v_existing.c_pb_id,
            'c_pb_code', v_existing.c_pb_code,
            'message', 'A Primary Usecase record already exists for this project.'
        );
    END IF;

    v_pb_code := 'PB-' || p_c_project_id::text || '-PUC';
    v_pb_title := COALESCE(NULLIF(btrim(v_rule.pbi_sbi), ''), 'Primary Usecase');
    v_description := format(
        'Created from Colony Table_1 row %s after explicit developer selection. Event: %s; Reaction: %s; Inquiry: %s; Action: %s; Start State: %s; Final State: %s.',
        v_rule.row_no,
        v_rule.event,
        v_rule.reaction,
        v_rule.inquiry,
        v_rule.action,
        COALESCE(v_rule.start_state, ''),
        COALESCE(v_rule.final_state, '')
    );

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
        'PRIMARY_USECASE',
        upper(btrim(v_rule.final_state)),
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
        'message', 'Primary Usecase record created from Colony Table_1 row 2.'
    );
END;
$$;

ALTER FUNCTION pulsar.fn_colony_create_primary_usecase(bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_create_primary_usecase(bigint)
IS 'Creates the PB Primary Usecase work product from exact Table_1 row 2 after explicit developer selection; idempotent under a project row lock.';
