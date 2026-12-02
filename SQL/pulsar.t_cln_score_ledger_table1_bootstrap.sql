-- Historical Table_1 score bootstrap for existing PB/SB records.
-- Version: 2.0 | Date: 2026-12-02
-- Run after:
--   pulsar.t_cln_score_definition.sql
--   pulsar.t_cln_score_ledger.sql
--   pulsar.fn_cln_score_lifecycle.sql
--
-- This script initializes score snapshots and posts historical contributions.
-- It does not fabricate records or treat Update transitions as new creations.

BEGIN;

-- Initialize PB score snapshots from their exact Table_1 creation rules.
WITH resolved AS
(
    SELECT
        pb.c_pb_id,
        score.c_score_id,
        score.c_score_value
    FROM pulsar.t_cln_product_backlog AS pb
    JOIN pulsar.table_1 AS t
      ON lower(btrim(t.backlog)) = lower(btrim(pb.c_pb_colony_backlog))
     AND lower(btrim(t.inquiry)) = lower(btrim(pb.c_pb_colony_inquiry))
     AND lower(btrim(t.event)) = lower(btrim(pb.c_pb_colony_event))
     AND lower(btrim(t.reaction)) = lower(btrim(pb.c_pb_colony_reaction))
    CROSS JOIN LATERAL pulsar.fn_cln_score_resolve_table1(
        pb.c_pb_colony_backlog,
        pb.c_pb_colony_inquiry,
        pb.c_pb_colony_event,
        pb.c_pb_colony_reaction
    ) AS score
    WHERE pb.c_pb_score_definition_id IS NULL
      AND lower(btrim(score.c_score_action)) IN ('insert', '(create)')
)
UPDATE pulsar.t_cln_product_backlog AS pb
SET c_pb_score_definition_id = resolved.c_score_id,
    c_pb_score = resolved.c_score_value
FROM resolved
WHERE pb.c_pb_id = resolved.c_pb_id;

-- Initialize SB score snapshots only for Table_1 Insert rules.
WITH resolved AS
(
    SELECT
        sb.c_sb_id,
        score.c_score_id,
        score.c_score_value
    FROM pulsar.t_cln_sprint_backlog AS sb
    JOIN pulsar.table_1 AS t
      ON lower(btrim(t.backlog)) = lower(btrim(sb.c_sb_colony_backlog))
     AND lower(btrim(t.inquiry)) = lower(btrim(sb.c_sb_colony_inquiry))
     AND lower(btrim(t.event)) = lower(btrim(sb.c_sb_colony_event))
     AND lower(btrim(t.reaction)) = lower(btrim(sb.c_sb_colony_reaction))
    CROSS JOIN LATERAL pulsar.fn_cln_score_resolve_table1(
        sb.c_sb_colony_backlog,
        sb.c_sb_colony_inquiry,
        sb.c_sb_colony_event,
        sb.c_sb_colony_reaction
    ) AS score
    WHERE sb.c_sb_score_definition_id IS NULL
      AND lower(btrim(score.c_score_action)) = 'insert'
)
UPDATE pulsar.t_cln_sprint_backlog AS sb
SET c_sb_score_definition_id = resolved.c_score_id,
    c_sb_score = resolved.c_score_value
FROM resolved
WHERE sb.c_sb_id = resolved.c_sb_id;

-- Rebuild the PB aggregate from the persisted PB/SB definition versions.
UPDATE pulsar.t_cln_product_backlog AS pb
SET c_pb_score =
    COALESCE(pb_definition.c_score_value, 0)
    +
    COALESCE(
        (
            SELECT SUM(sb.c_sb_score)
            FROM pulsar.t_cln_sprint_backlog AS sb
            WHERE sb.c_pb_id = pb.c_pb_id
        ),
        0
    )
FROM pulsar.t_cln_score_definition AS pb_definition
WHERE pb_definition.c_score_id = pb.c_pb_score_definition_id;

-- Keep unresolved/update-only PB records at the sum of eligible child SB scores;
-- do not leave the generic PB default score looking like an earned contribution.
UPDATE pulsar.t_cln_product_backlog AS pb
SET c_pb_score = COALESCE(
    (
        SELECT SUM(sb.c_sb_score)
        FROM pulsar.t_cln_sprint_backlog AS sb
        WHERE sb.c_pb_id = pb.c_pb_id
    ),
    0
)
WHERE pb.c_pb_score_definition_id IS NULL;

-- Credit the initial PB record score to its current owner.
INSERT INTO pulsar.t_cln_score_ledger
(
    c_project_id, c_pb_id, c_sb_id, c_score_id, c_score_owner_id,
    c_score_delta, c_score_event_type, c_score_source_backlog,
    c_score_source_type, c_score_source_id, c_score_event_key,
    c_score_reason
)
SELECT
    pb.c_project_id, pb.c_pb_id, NULL, sd.c_score_id, pb.c_pb_owner_id,
    sd.c_score_value, 'SCORE_ADJUSTMENT', 'PB', sd.c_score_code, pb.c_pb_id,
    'TABLE1_INIT_V1:PB:' || pb.c_pb_id::text,
    'Historical Table_1 PB contribution initialization; provisional score definition'
FROM pulsar.t_cln_product_backlog AS pb
JOIN pulsar.t_cln_score_definition AS sd
  ON sd.c_score_id = pb.c_pb_score_definition_id
WHERE pb.c_pb_owner_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM pulsar.t_cln_score_ledger AS existing
      WHERE existing.c_score_event_key =
          'COLONY_SCORE_V1:PB_CLAIM:' || pb.c_pb_id::text
  )
ON CONFLICT (c_score_event_key)
    WHERE c_score_event_key IS NOT NULL
    DO NOTHING;

-- Credit each inserted SB work item to its parent PB owner.
INSERT INTO pulsar.t_cln_score_ledger
(
    c_project_id, c_pb_id, c_sb_id, c_score_id, c_score_owner_id,
    c_score_delta, c_score_event_type, c_score_source_backlog,
    c_score_source_type, c_score_source_id, c_score_event_key,
    c_score_reason
)
SELECT
    pb.c_project_id, sb.c_pb_id, sb.c_sb_id, sd.c_score_id, pb.c_pb_owner_id,
    sd.c_score_value, 'SCORE_ADJUSTMENT', 'SB', sd.c_score_code, sb.c_sb_id,
    'TABLE1_INIT_V1:SB:' || sb.c_sb_id::text,
    'Historical Table_1 SB contribution initialization credited to parent PB owner'
FROM pulsar.t_cln_sprint_backlog AS sb
JOIN pulsar.t_cln_product_backlog AS pb
  ON pb.c_pb_id = sb.c_pb_id
JOIN pulsar.t_cln_score_definition AS sd
  ON sd.c_score_id = sb.c_sb_score_definition_id
WHERE pb.c_pb_owner_id IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM pulsar.t_cln_score_ledger AS existing
      WHERE existing.c_score_event_key IN (
          'COLONY_SCORE_V1:SB_CREATE:' || sb.c_sb_id::text,
          'COLONY_SCORE_V1:PB_CLAIM:SB:' || sb.c_sb_id::text
      )
  )
ON CONFLICT (c_score_event_key)
    WHERE c_score_event_key IS NOT NULL
    DO NOTHING;

-- Records not scored by this bootstrap, grouped by their Table_1 action.
SELECT
    'PB' AS backlog,
    pb.c_pb_id AS record_id,
    pb.c_pb_type AS record_type,
    t.action AS table_1_action,
    CASE
        WHEN t.row_no IS NULL THEN 'NO_EXACT_TABLE_1_RULE'
        WHEN lower(btrim(t.action)) NOT IN ('insert', '(create)')
            THEN 'UPDATE_TRANSITION_REQUIRES_COMPLETION_SCORING'
        ELSE 'SCORE_DEFINITION_OR_MAPPING_REVIEW_REQUIRED'
    END AS reason
FROM pulsar.t_cln_product_backlog AS pb
LEFT JOIN pulsar.table_1 AS t
  ON lower(btrim(t.backlog)) = lower(btrim(pb.c_pb_colony_backlog))
 AND lower(btrim(t.inquiry)) = lower(btrim(pb.c_pb_colony_inquiry))
 AND lower(btrim(t.event)) = lower(btrim(pb.c_pb_colony_event))
 AND lower(btrim(t.reaction)) = lower(btrim(pb.c_pb_colony_reaction))
WHERE pb.c_pb_score_definition_id IS NULL

UNION ALL

SELECT
    'SB',
    sb.c_sb_id,
    sb.c_sb_type,
    t.action,
    CASE
        WHEN t.row_no IS NULL THEN 'NO_EXACT_TABLE_1_RULE'
        WHEN lower(btrim(t.action)) <> 'insert'
            THEN 'UPDATE_TRANSITION_REQUIRES_COMPLETION_SCORING'
        ELSE 'SCORE_DEFINITION_OR_MAPPING_REVIEW_REQUIRED'
    END
FROM pulsar.t_cln_sprint_backlog AS sb
LEFT JOIN pulsar.table_1 AS t
  ON lower(btrim(t.backlog)) = lower(btrim(sb.c_sb_colony_backlog))
 AND lower(btrim(t.inquiry)) = lower(btrim(sb.c_sb_colony_inquiry))
 AND lower(btrim(t.event)) = lower(btrim(sb.c_sb_colony_event))
 AND lower(btrim(t.reaction)) = lower(btrim(sb.c_sb_colony_reaction))
WHERE sb.c_sb_score_definition_id IS NULL
ORDER BY 1,2;

-- Verify historical bootstrap totals.
SELECT
    c_score_event_type,
    c_score_source_backlog,
    COUNT(*) AS ledger_rows,
    SUM(c_score_delta) AS total_score
FROM pulsar.t_cln_score_ledger
WHERE c_score_event_key LIKE 'TABLE1_INIT_V1:%'
GROUP BY c_score_event_type, c_score_source_backlog
ORDER BY 1,2;

COMMIT;
