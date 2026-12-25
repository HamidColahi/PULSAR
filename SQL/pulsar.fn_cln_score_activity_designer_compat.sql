-- Colony Activity Designer compatibility with the Table_1 score lifecycle.
-- Version: 1.0 | Date: 2026-12-25
--
-- Activity Designer elements are technical SB records stored in the shared
-- Sprint Backlog table. They are not independent Table_1 work products and
-- must not be resolved as scoring rules.
--
-- Run after pulsar.fn_cln_score_lifecycle.sql.

BEGIN;

CREATE OR REPLACE FUNCTION pulsar.fn_cln_score_assign_sb_base()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_score record;
BEGIN
    -- Designer elements are persisted in SB for a single source of truth,
    -- but they are not Colony Table_1 backlog items and earn no score.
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

COMMENT ON FUNCTION pulsar.fn_cln_score_assign_sb_base() IS
'Assign Table_1 score definitions to ordinary SB products; Activity Designer technical elements are explicitly unscored because they are not independent Table_1 rules.';

-- Keep the NewFunc registry source synchronized with the installed trigger function.
UPDATE pulsar.t_function_definition
SET source_code = pg_get_functiondef(
        'pulsar.fn_cln_score_assign_sb_base()'::regprocedure
    ),
    version = CASE
        WHEN source_code IS DISTINCT FROM pg_get_functiondef(
            'pulsar.fn_cln_score_assign_sb_base()'::regprocedure
        ) THEN version + 1
        ELSE version
    END,
    updated_by = 'PULSAR',
    updated_at = CURRENT_TIMESTAMP
WHERE function_name = 'fn_cln_score_assign_sb_base'
  AND schema_name = 'pulsar';

COMMIT;

-- Verification: technical Designer elements must be zero-scored and unclassified.
SELECT
    c_sb_id,
    c_sb_type,
    c_sb_source,
    c_sb_score,
    c_sb_score_definition_id
FROM pulsar.t_cln_sprint_backlog
WHERE c_sb_source = 'COLONY_ACTIVITY_DESIGNER'
  AND c_sb_type = 'ACTIVITY_DIAGRAM_ELEMENT'
ORDER BY c_sb_id;
