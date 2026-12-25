-- Colony Activity Designer: UML 2 layout and explicit flow metadata.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Extends the existing SB-backed model; no separate diagram/node/edge table.

BEGIN;

ALTER TABLE pulsar.t_cln_sprint_backlog
    ADD COLUMN IF NOT EXISTS c_sb_layout_x integer,
    ADD COLUMN IF NOT EXISTS c_sb_layout_y integer,
    ADD COLUMN IF NOT EXISTS c_sb_flow_edges jsonb NOT NULL DEFAULT '[]'::jsonb;

COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_layout_x IS
    'UML Activity Diagram node horizontal canvas coordinate, scoped by c_pb_id.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_layout_y IS
    'UML Activity Diagram node vertical canvas coordinate, scoped by c_pb_id.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_flow_edges IS
    'JSON array of explicit CONTROL_FLOW and OBJECT_FLOW connections from this node to target SB node IDs in the same c_pb_id. Stored on the source SB row; no edge table is used.';

ALTER TABLE pulsar.t_cln_sprint_backlog
    DROP CONSTRAINT IF EXISTS ck_t_sprint_backlog_activity_layout,
    ADD CONSTRAINT ck_t_sprint_backlog_activity_layout
        CHECK (
            (c_sb_layout_x IS NULL OR c_sb_layout_x BETWEEN 0 AND 10000)
            AND (c_sb_layout_y IS NULL OR c_sb_layout_y BETWEEN 0 AND 10000)
            AND jsonb_typeof(c_sb_flow_edges) = 'array'
        );

COMMIT;

-- Verification
SELECT
    column_name,
    data_type,
    is_nullable,
    column_default
FROM information_schema.columns
WHERE table_schema = 'pulsar'
  AND table_name = 't_cln_sprint_backlog'
  AND column_name IN ('c_sb_layout_x', 'c_sb_layout_y', 'c_sb_flow_edges')
ORDER BY ordinal_position;
