-- Colony score lifecycle integration.
-- Version: 1.3 | Date: 2026-12-11
-- Requires PB/SB score columns, score-definition IDs, Table_1, score definitions,
-- and the append-only score ledger.
--
-- Database triggers are used so metadata-driven CRUD and every other database
-- write path share the same transaction boundary.

BEGIN;

ALTER TABLE pulsar.t_cln_product_backlog
    ADD COLUMN IF NOT EXISTS c_pb_score_definition_id bigint;
ALTER TABLE pulsar.t_cln_sprint_backlog
    ADD COLUMN IF NOT EXISTS c_sb_score_definition_id bigint;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_cln_pb_score_definition'
          AND conrelid = 'pulsar.t_cln_product_backlog'::regclass
    ) THEN
        ALTER TABLE pulsar.t_cln_product_backlog
            ADD CONSTRAINT fk_cln_pb_score_definition
            FOREIGN KEY (c_pb_score_definition_id)
            REFERENCES pulsar.t_cln_score_definition (c_score_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_cln_sb_score_definition'
          AND conrelid = 'pulsar.t_cln_sprint_backlog'::regclass
    ) THEN
        ALTER TABLE pulsar.t_cln_sprint_backlog
            ADD CONSTRAINT fk_cln_sb_score_definition
            FOREIGN KEY (c_sb_score_definition_id)
            REFERENCES pulsar.t_cln_score_definition (c_score_id);
    END IF;
END;
$$;

COMMENT ON COLUMN pulsar.t_cln_product_backlog.c_pb_score_definition_id
    IS 'Versioned score definition applied to this PB record';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_score_definition_id
    IS 'Versioned score definition applied to this SB record';

DROP FUNCTION IF EXISTS pulsar.fn_cln_score_resolve_table1(text,text,text,text);

CREATE FUNCTION pulsar.fn_cln_score_resolve_table1
(
    p_backlog text,
    p_inquiry text,
    p_event text,
    p_reaction text
)
RETURNS TABLE
(
    c_score_id bigint,
    c_score_code varchar(80),
    c_score_value numeric(12,2),
    c_score_action text
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_record_type text;
    v_inquiry text;
    v_action text;
    v_expected_score_code varchar(80);
    v_score_id bigint;
    v_score_code varchar(80);
    v_score_value numeric(12,2);
BEGIN
    SELECT
        btrim(t.pbi_sbi),
        btrim(t.inquiry),
        btrim(t.action)
    INTO
        v_record_type,
        v_inquiry,
        v_action
    FROM pulsar.table_1 AS t
    WHERE lower(btrim(t.backlog)) = lower(btrim(p_backlog))
      AND lower(btrim(t.inquiry)) = lower(btrim(p_inquiry))
      AND lower(btrim(t.event)) = lower(btrim(p_event))
      AND lower(btrim(t.reaction)) = lower(btrim(p_reaction))
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No exact Table_1 score rule found for backlog %, inquiry %, event %, reaction %',
            p_backlog, p_inquiry, p_event, p_reaction
            USING ERRCODE = 'P0001';
    END IF;

    v_expected_score_code := CASE
        WHEN lower(v_record_type) = '(product backlog)'
            THEN 'PB_ITEM'
        WHEN lower(v_record_type) = 'actor'
             AND lower(v_inquiry) = 'actor (requirements)'
            THEN 'ACTOR_REQUIREMENTS'
        WHEN lower(v_record_type) = 'actor'
             AND lower(v_inquiry) = 'actor (products)'
            THEN 'ACTOR_PRODUCTS'
        WHEN lower(v_record_type) = 'class'
             AND lower(v_inquiry) LIKE 'class (required object%'
            THEN 'CLASS_REQUIRED_OBJECT'
        WHEN lower(v_record_type) = 'class'
             AND lower(v_inquiry) = 'class (produced object)'
            THEN 'CLASS_PRODUCED_OBJECT'
        ELSE trim(both '_' FROM regexp_replace(
            upper(v_record_type),
            '[^A-Z0-9]+',
            '_',
            'g'
        ))
    END;

    IF lower(btrim(v_action)) NOT IN ('insert', '(create)') THEN
        c_score_id := NULL;
        c_score_code := v_expected_score_code;
        c_score_value := 0;
        c_score_action := v_action;
        RETURN NEXT;
        RETURN;
    END IF;

    SELECT
        sd.c_score_id,
        sd.c_score_code,
        sd.c_score_value
    INTO
        v_score_id,
        v_score_code,
        v_score_value
    FROM pulsar.t_cln_score_definition AS sd
    WHERE sd.c_score_code = v_expected_score_code
      AND sd.c_score_is_active = true
      AND sd.c_score_backlog IN (upper(btrim(p_backlog)), 'BOTH')
    LIMIT 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'No active score definition % exists for backlog % (Table_1 type %)',
            v_expected_score_code, p_backlog, v_record_type
            USING ERRCODE = 'P0001';
    END IF;

    IF v_score_value <= 0 THEN
        RAISE EXCEPTION
            'Score definition % must have a positive value for contribution posting',
            v_expected_score_code
            USING ERRCODE = 'P0001';
    END IF;

    c_score_id := v_score_id;
    c_score_code := v_score_code;
    c_score_value := v_score_value;
    c_score_action := v_action;
    RETURN NEXT;
END;
$$;

COMMENT ON FUNCTION pulsar.fn_cln_score_resolve_table1(text,text,text,text)
IS 'Resolve exact Table_1 scoring mappings; Insert/Create rules require an active score definition, while Update rules return a zero-score planning classification without requiring a score definition';

CREATE OR REPLACE FUNCTION pulsar.fn_cln_score_assign_pb_base()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_score record;
BEGIN
    SELECT *
    INTO STRICT v_score
    FROM pulsar.fn_cln_score_resolve_table1(
        NEW.c_pb_colony_backlog,
        NEW.c_pb_colony_inquiry,
        NEW.c_pb_colony_event,
        NEW.c_pb_colony_reaction
    );

    IF lower(btrim(v_score.c_score_action)) IN ('insert', '(create)') THEN
        NEW.c_pb_score := v_score.c_score_value;
        NEW.c_pb_score_definition_id := v_score.c_score_id;
    ELSE
        -- Update work products are planning records, not score-earning Insert products.
        NEW.c_pb_score := 0;
        NEW.c_pb_score_definition_id := NULL;
    END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION pulsar.fn_cln_score_assign_sb_base()
RETURNS trigger
LANGUAGE plpgsql
AS $
DECLARE
    v_score record;
BEGIN
    -- Activity Designer elements are technical SB records, not independent
    -- Table_1 work products; persist them without a score definition.
    IF NEW.c_sb_source = 'COLONY_ACTIVITY_DESIGNER'
       AND NEW.c_sb_type = 'ACTIVITY_DIAGRAM_ELEMENT' THEN
        NEW.c_sb_score := 0;
        NEW.c_sb_score_definition_id := NULL;
        RETURN NEW;
    END IF;

    SELECT *
    INTO STRICT v_score
    FROM pulsar.fn_cln_score_resolve_table1(
        NEW.c_sb_colony_backlog,
        NEW.c_sb_colony_inquiry,
        NEW.c_sb_colony_event,
        NEW.c_sb_colony_reaction
    );

    IF lower(btrim(v_score.c_score_action)) IN ('insert', '(create)') THEN
        NEW.c_sb_score := v_score.c_score_value;
        NEW.c_sb_score_definition_id := v_score.c_score_id;
    ELSE
        -- Update work products are planning records, not score-earning Insert products.
        NEW.c_sb_score := 0;
        NEW.c_sb_score_definition_id := NULL;
    END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION pulsar.fn_cln_score_post_pb_ownership()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_rule record;
    v_definition record;
    v_sb record;
    v_total numeric(12,2);
    v_pb_definition_id bigint;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NEW.c_pb_owner_id IS NOT DISTINCT FROM OLD.c_pb_owner_id THEN
            RETURN NEW;
        END IF;

        IF OLD.c_pb_owner_id IS NOT NULL THEN
            RAISE EXCEPTION
                'PB ownership transfer/release requires a dedicated score reversal workflow (PB ID %)',
                NEW.c_pb_id
                USING ERRCODE = 'P0001';
        END IF;
    END IF;

    IF NEW.c_pb_owner_id IS NULL THEN
        RETURN NEW;
    END IF;

    SELECT *
    INTO STRICT v_rule
    FROM pulsar.fn_cln_score_resolve_table1(
        NEW.c_pb_colony_backlog,
        NEW.c_pb_colony_inquiry,
        NEW.c_pb_colony_event,
        NEW.c_pb_colony_reaction
    );

    v_total := 0;
    v_pb_definition_id := NULL;

    IF lower(btrim(v_rule.c_score_action)) IN ('insert', '(create)') THEN
        v_pb_definition_id := NEW.c_pb_score_definition_id;

        IF v_pb_definition_id IS NULL THEN
            v_pb_definition_id := v_rule.c_score_id;
            v_definition := v_rule;
            UPDATE pulsar.t_cln_product_backlog
            SET c_pb_score_definition_id = v_pb_definition_id
            WHERE c_pb_id = NEW.c_pb_id;
        ELSE
            SELECT sd.c_score_id, sd.c_score_code, sd.c_score_value
            INTO STRICT v_definition
            FROM pulsar.t_cln_score_definition AS sd
            WHERE sd.c_score_id = v_pb_definition_id;

            IF v_definition.c_score_code <> v_rule.c_score_code THEN
                RAISE EXCEPTION
                    'Stored PB score definition does not match its Table_1 record type (PB ID %)',
                    NEW.c_pb_id
                    USING ERRCODE = 'P0001';
            END IF;
        END IF;

        v_total := v_definition.c_score_value;

        INSERT INTO pulsar.t_cln_score_ledger
        (
            c_project_id, c_pb_id, c_sb_id, c_score_id, c_score_owner_id,
            c_score_delta, c_score_event_type, c_score_source_backlog,
            c_score_source_type, c_score_source_id, c_score_event_key,
            c_score_reason
        )
        VALUES
        (
            NEW.c_project_id, NEW.c_pb_id, NULL, v_definition.c_score_id,
            NEW.c_pb_owner_id, v_definition.c_score_value,
            'OWNERSHIP_CLAIM', 'PB', v_definition.c_score_code, NEW.c_pb_id,
            'COLONY_SCORE_V1:PB_CLAIM:' || NEW.c_pb_id::text,
            'Initial PB record contribution credited when ownership is claimed'
        )
        ON CONFLICT (c_score_event_key)
            WHERE c_score_event_key IS NOT NULL
            DO NOTHING;
    END IF;

    -- Attribute already-created Insert work products when their PB item is claimed.
    FOR v_sb IN
        SELECT
            sb.c_sb_id,
            sb.c_sb_score,
            sb.c_sb_score_definition_id,
            sb.c_sb_colony_backlog,
            sb.c_sb_colony_inquiry,
            sb.c_sb_colony_event,
            sb.c_sb_colony_reaction
        FROM pulsar.t_cln_sprint_backlog AS sb
        WHERE sb.c_pb_id = NEW.c_pb_id
        ORDER BY sb.c_sb_id
        FOR UPDATE
    LOOP
        IF NOT EXISTS (
            SELECT 1
            FROM pulsar.table_1 AS t
            WHERE lower(btrim(t.backlog)) = lower(btrim(v_sb.c_sb_colony_backlog))
              AND lower(btrim(t.inquiry)) = lower(btrim(v_sb.c_sb_colony_inquiry))
              AND lower(btrim(t.event)) = lower(btrim(v_sb.c_sb_colony_event))
              AND lower(btrim(t.reaction)) = lower(btrim(v_sb.c_sb_colony_reaction))
        ) THEN
            CONTINUE;
        END IF;

        SELECT *
        INTO STRICT v_rule
        FROM pulsar.fn_cln_score_resolve_table1(
            v_sb.c_sb_colony_backlog,
            v_sb.c_sb_colony_inquiry,
            v_sb.c_sb_colony_event,
            v_sb.c_sb_colony_reaction
        );

        IF lower(btrim(v_rule.c_score_action)) <> 'insert' THEN
            CONTINUE;
        END IF;

        IF v_sb.c_sb_score_definition_id IS NULL THEN
            v_definition := v_rule;
            UPDATE pulsar.t_cln_sprint_backlog
            SET c_sb_score = v_definition.c_score_value,
                c_sb_score_definition_id = v_definition.c_score_id
            WHERE c_sb_id = v_sb.c_sb_id;
        ELSE
            SELECT sd.c_score_id, sd.c_score_code, sd.c_score_value
            INTO STRICT v_definition
            FROM pulsar.t_cln_score_definition AS sd
            WHERE sd.c_score_id = v_sb.c_sb_score_definition_id;

            IF v_definition.c_score_code <> v_rule.c_score_code THEN
                RAISE EXCEPTION
                    'Stored SB score definition does not match its Table_1 record type (SB ID %)',
                    v_sb.c_sb_id
                    USING ERRCODE = 'P0001';
            END IF;
        END IF;

        v_total := v_total + v_definition.c_score_value;

        INSERT INTO pulsar.t_cln_score_ledger
        (
            c_project_id, c_pb_id, c_sb_id, c_score_id, c_score_owner_id,
            c_score_delta, c_score_event_type, c_score_source_backlog,
            c_score_source_type, c_score_source_id, c_score_event_key,
            c_score_reason
        )
        VALUES
        (
            NEW.c_project_id, NEW.c_pb_id, v_sb.c_sb_id,
            v_definition.c_score_id, NEW.c_pb_owner_id,
            v_definition.c_score_value, 'OWNERSHIP_CLAIM', 'SB',
            v_definition.c_score_code, v_sb.c_sb_id,
            'COLONY_SCORE_V1:PB_CLAIM:SB:' || v_sb.c_sb_id::text,
            'Existing SB contribution attributed to its parent PB owner at ownership claim'
        )
        ON CONFLICT (c_score_event_key)
            WHERE c_score_event_key IS NOT NULL
            DO NOTHING;
    END LOOP;

    UPDATE pulsar.t_cln_product_backlog
    SET c_pb_score = v_total,
        c_pb_score_definition_id = v_pb_definition_id
    WHERE c_pb_id = NEW.c_pb_id;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION pulsar.fn_cln_score_post_sb_creation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_pb record;
    v_pb_rule record;
    v_pb_definition record;
    v_sb_definition record;
    v_pb_definition_id bigint;
    v_pb_base_score numeric(12,2) := 0;
    v_sb_total numeric(12,2);
BEGIN
    -- Lock the parent so PB claim and SB creation serialize consistently.
    SELECT
        pb.c_project_id,
        pb.c_pb_owner_id,
        pb.c_pb_score_definition_id,
        pb.c_pb_colony_backlog,
        pb.c_pb_colony_inquiry,
        pb.c_pb_colony_event,
        pb.c_pb_colony_reaction
    INTO STRICT v_pb
    FROM pulsar.t_cln_product_backlog AS pb
    WHERE pb.c_pb_id = NEW.c_pb_id
    FOR UPDATE;

    SELECT *
    INTO STRICT v_pb_rule
    FROM pulsar.fn_cln_score_resolve_table1(
        v_pb.c_pb_colony_backlog,
        v_pb.c_pb_colony_inquiry,
        v_pb.c_pb_colony_event,
        v_pb.c_pb_colony_reaction
    );

    v_pb_definition_id := v_pb.c_pb_score_definition_id;

    IF v_pb_definition_id IS NULL THEN
        IF lower(btrim(v_pb_rule.c_score_action)) IN ('insert', '(create)') THEN
            v_pb_definition := v_pb_rule;
            v_pb_definition_id := v_pb_definition.c_score_id;
            v_pb_base_score := v_pb_definition.c_score_value;
        END IF;
    ELSE
        SELECT sd.c_score_id, sd.c_score_code, sd.c_score_value
        INTO STRICT v_pb_definition
        FROM pulsar.t_cln_score_definition AS sd
        WHERE sd.c_score_id = v_pb_definition_id;

        IF v_pb_definition.c_score_code <> v_pb_rule.c_score_code THEN
            RAISE EXCEPTION
                'Stored PB score definition does not match its Table_1 record type (PB ID %)',
                NEW.c_pb_id
                USING ERRCODE = 'P0001';
        END IF;

        v_pb_base_score := v_pb_definition.c_score_value;
    END IF;

    SELECT COALESCE(SUM(sb.c_sb_score), 0)
    INTO v_sb_total
    FROM pulsar.t_cln_sprint_backlog AS sb
    WHERE sb.c_pb_id = NEW.c_pb_id;

    UPDATE pulsar.t_cln_product_backlog
    SET c_pb_score = v_pb_base_score + v_sb_total,
        c_pb_score_definition_id = v_pb_definition_id
    WHERE c_pb_id = NEW.c_pb_id;

    IF v_pb.c_pb_owner_id IS NOT NULL
       AND NEW.c_sb_score_definition_id IS NOT NULL THEN
        SELECT sd.c_score_id, sd.c_score_code, sd.c_score_value
        INTO STRICT v_sb_definition
        FROM pulsar.t_cln_score_definition AS sd
        WHERE sd.c_score_id = NEW.c_sb_score_definition_id;

        INSERT INTO pulsar.t_cln_score_ledger
        (
            c_project_id, c_pb_id, c_sb_id, c_score_id, c_score_owner_id,
            c_score_delta, c_score_event_type, c_score_source_backlog,
            c_score_source_type, c_score_source_id, c_score_event_key,
            c_score_reason
        )
        VALUES
        (
            v_pb.c_project_id, NEW.c_pb_id, NEW.c_sb_id,
            v_sb_definition.c_score_id, v_pb.c_pb_owner_id,
            v_sb_definition.c_score_value, 'SB_ITEM_CREATED', 'SB',
            v_sb_definition.c_score_code, NEW.c_sb_id,
            'COLONY_SCORE_V1:SB_CREATE:' || NEW.c_sb_id::text,
            'New SB item contribution credited to the owner of its parent PB item'
        )
        ON CONFLICT (c_score_event_key)
            WHERE c_score_event_key IS NOT NULL
            DO NOTHING;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_cln_score_assign_pb_base
    ON pulsar.t_cln_product_backlog;
CREATE TRIGGER trg_cln_score_assign_pb_base
    BEFORE INSERT ON pulsar.t_cln_product_backlog
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.fn_cln_score_assign_pb_base();

DROP TRIGGER IF EXISTS trg_cln_score_post_pb_ownership
    ON pulsar.t_cln_product_backlog;
CREATE TRIGGER trg_cln_score_post_pb_ownership
    AFTER INSERT OR UPDATE OF c_pb_owner_id ON pulsar.t_cln_product_backlog
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.fn_cln_score_post_pb_ownership();

DROP TRIGGER IF EXISTS trg_cln_score_assign_sb_base
    ON pulsar.t_cln_sprint_backlog;
CREATE TRIGGER trg_cln_score_assign_sb_base
    BEFORE INSERT ON pulsar.t_cln_sprint_backlog
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.fn_cln_score_assign_sb_base();

DROP TRIGGER IF EXISTS trg_cln_score_post_sb_creation
    ON pulsar.t_cln_sprint_backlog;
CREATE TRIGGER trg_cln_score_post_sb_creation
    AFTER INSERT ON pulsar.t_cln_sprint_backlog
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.fn_cln_score_post_sb_creation();

COMMENT ON FUNCTION pulsar.fn_cln_score_assign_pb_base()
IS 'Assign a Table_1 score definition to Insert PB products; initialize Update planning records with zero score and no score definition';
COMMENT ON FUNCTION pulsar.fn_cln_score_assign_sb_base()
IS 'Assign a Table_1 score definition to Insert SB products; initialize Update planning records with zero score and no score definition';
COMMENT ON FUNCTION pulsar.fn_cln_score_post_pb_ownership()
IS 'Post eligible Insert PB and child SB contributions atomically on first PB ownership claim; Update-only PB planning records receive no creation score';
COMMENT ON FUNCTION pulsar.fn_cln_score_post_sb_creation()
IS 'Update the parent PB score and post an SB creation contribution only when the Table_1 rule is an Insert scoring rule';

COMMIT;

-- Verification: inspect installed score lifecycle triggers.
SELECT
    event_object_table AS table_name,
    trigger_name,
    event_manipulation,
    action_timing
FROM information_schema.triggers
WHERE trigger_schema = 'pulsar'
  AND trigger_name LIKE 'trg_cln_score_%'
ORDER BY event_object_table, trigger_name, event_manipulation;

-- Verification: inspect score definition versions currently in use.
SELECT c_score_code, c_score_backlog, c_score_value, c_score_version, c_score_is_active
FROM pulsar.t_cln_score_definition
ORDER BY c_score_backlog, c_score_code, c_score_version;

-- Verify that every Table_1 row has an active score definition.
-- Update-only rows are included in this mapping check, even though their
-- completion scoring is implemented separately.
SELECT
    t.row_no,
    t.backlog,
    t.pbi_sbi AS target_record,
    t.action,
    score.c_score_code,
    score.c_score_value,
    score.c_score_action
FROM pulsar.table_1 AS t
CROSS JOIN LATERAL pulsar.fn_cln_score_resolve_table1(
    t.backlog,
    t.inquiry,
    t.event,
    t.reaction
) AS score
ORDER BY t.row_no;


-- Verify that persisted PB aggregate scores equal PB base plus child SB snapshots.
-- An empty result means all scored PB aggregates are consistent.
SELECT
    pb.c_pb_id,
    pb.c_pb_score AS stored_pb_score,
    sd.c_score_value + COALESCE(SUM(sb.c_sb_score), 0) AS expected_pb_score
FROM pulsar.t_cln_product_backlog AS pb
JOIN pulsar.t_cln_score_definition AS sd
  ON sd.c_score_id = pb.c_pb_score_definition_id
LEFT JOIN pulsar.t_cln_sprint_backlog AS sb
  ON sb.c_pb_id = pb.c_pb_id
GROUP BY pb.c_pb_id, pb.c_pb_score, sd.c_score_value
HAVING pb.c_pb_score IS DISTINCT FROM
       sd.c_score_value + COALESCE(SUM(sb.c_sb_score), 0)
ORDER BY pb.c_pb_id;

-- Developer contribution totals are derived from the ledger, not score snapshots.
SELECT
    c_score_owner_id,
    SUM(c_score_delta) AS contribution_score,
    COUNT(*) AS ledger_entry_count
FROM pulsar.t_cln_score_ledger
WHERE c_score_owner_id IS NOT NULL
GROUP BY c_score_owner_id
ORDER BY contribution_score DESC, c_score_owner_id;
