-- Colony Activity Designer: SB-backed persistence model.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- One diagram per c_pb_id. No c_sb_parent_id or parallel element table.

BEGIN;

ALTER TABLE pulsar.t_cln_sprint_backlog
 ADD COLUMN IF NOT EXISTS c_sb_element_type varchar(30),
 ADD COLUMN IF NOT EXISTS c_sb_data_direction varchar(10),
 ADD COLUMN IF NOT EXISTS c_sb_object_action_code text,
 ADD COLUMN IF NOT EXISTS c_sb_source_destination_type varchar(10),
 ADD COLUMN IF NOT EXISTS c_sb_actor_code text,
 ADD COLUMN IF NOT EXISTS c_sb_class_code text,
 ADD COLUMN IF NOT EXISTS c_sb_inc_ext varchar(10),
 ADD COLUMN IF NOT EXISTS c_sb_inc_ext_usecase_id uuid,
 ADD COLUMN IF NOT EXISTS c_sb_condition_type varchar(20),
 ADD COLUMN IF NOT EXISTS c_sb_condition text,
 ADD COLUMN IF NOT EXISTS c_sb_true_jump_code varchar(100),
 ADD COLUMN IF NOT EXISTS c_sb_jump_code varchar(100),
 ADD COLUMN IF NOT EXISTS c_sb_jump_target_id bigint;

COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_element_type IS
 'DIAGRAM root or INITIAL, FINAL, DATA_FLOW, USECASE_REFERENCE, DECISION_POINT, JUMP_CODE; NULL for ordinary SB items.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_ordering IS
 'Positive ordering value for SB records. For the DIAGRAM root the value is technical and does not participate in element execution ordering.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_inc_ext IS
 'Local INCLUDE/EXTEND reference kind; distinct from Colony Reaction Invitation/Request.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_inc_ext_usecase_id IS
 'Existing Use Case UUID referenced by INCLUDE/EXTEND; never creates a PB Use Case.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_true_jump_code IS
 'Decision TRUE target JUMP_CODE in the same c_pb_id; FALSE continues to the next c_sb_ordering.';
COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_jump_target_id IS
 'Target SB element in the same c_pb_id; any element, including an earlier element or FINAL.';

-- Rebuild this check when the migration is re-applied so earlier root semantics are corrected.
ALTER TABLE pulsar.t_cln_sprint_backlog
 DROP CONSTRAINT IF EXISTS ck_t_sprint_backlog_activity_payload;

DO $ddl$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='uq_t_sprint_backlog_pb_sb') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT uq_t_sprint_backlog_pb_sb UNIQUE(c_pb_id,c_sb_id);
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='fk_t_sprint_backlog_inc_ext_usecase') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT fk_t_sprint_backlog_inc_ext_usecase
   FOREIGN KEY(c_sb_inc_ext_usecase_id) REFERENCES pulsar.t_cln_usecase(c_usecase_id);
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='uq_t_sprint_backlog_pb_jump_code') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT uq_t_sprint_backlog_pb_jump_code UNIQUE(c_pb_id,c_sb_jump_code);
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='fk_t_sprint_backlog_true_jump') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT fk_t_sprint_backlog_true_jump
   FOREIGN KEY(c_pb_id,c_sb_true_jump_code)
   REFERENCES pulsar.t_cln_sprint_backlog(c_pb_id,c_sb_jump_code)
   DEFERRABLE INITIALLY DEFERRED;
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='fk_t_sprint_backlog_jump_target') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT fk_t_sprint_backlog_jump_target
   FOREIGN KEY(c_pb_id,c_sb_jump_target_id)
   REFERENCES pulsar.t_cln_sprint_backlog(c_pb_id,c_sb_id)
   DEFERRABLE INITIALLY DEFERRED;
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='ck_t_sprint_backlog_activity_type') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT ck_t_sprint_backlog_activity_type
   CHECK(c_sb_element_type IS NULL OR c_sb_element_type IN
    ('DIAGRAM','INITIAL','FINAL','DATA_FLOW','USECASE_REFERENCE','DECISION_POINT','JUMP_CODE'));
 END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='ck_t_sprint_backlog_activity_payload') THEN
  ALTER TABLE pulsar.t_cln_sprint_backlog ADD CONSTRAINT ck_t_sprint_backlog_activity_payload CHECK(
   c_sb_element_type IS NULL
   OR (c_sb_element_type='DIAGRAM' AND c_sb_ordering>0
       AND c_sb_data_direction IS NULL AND c_sb_object_action_code IS NULL
       AND c_sb_source_destination_type IS NULL AND c_sb_actor_code IS NULL
       AND c_sb_class_code IS NULL AND c_sb_inc_ext IS NULL AND c_sb_inc_ext_usecase_id IS NULL
       AND c_sb_condition_type IS NULL AND c_sb_condition IS NULL AND c_sb_true_jump_code IS NULL
       AND c_sb_jump_code IS NULL AND c_sb_jump_target_id IS NULL)
   OR (c_sb_element_type IN('INITIAL','FINAL') AND c_sb_ordering>0
       AND c_sb_data_direction IS NULL AND c_sb_object_action_code IS NULL
       AND c_sb_source_destination_type IS NULL AND c_sb_actor_code IS NULL AND c_sb_class_code IS NULL
       AND c_sb_inc_ext IS NULL AND c_sb_inc_ext_usecase_id IS NULL
       AND c_sb_condition_type IS NULL AND c_sb_condition IS NULL AND c_sb_true_jump_code IS NULL
       AND c_sb_jump_code IS NULL AND c_sb_jump_target_id IS NULL)
   OR (c_sb_element_type='DATA_FLOW' AND c_sb_ordering>0
       AND c_sb_data_direction IN('INBOUND','OUTBOUND')
       AND NULLIF(BTRIM(c_sb_object_action_code),'') IS NOT NULL
       AND c_sb_source_destination_type IN('ACTOR','CLASS')
       AND ((c_sb_source_destination_type='ACTOR' AND NULLIF(BTRIM(c_sb_actor_code),'') IS NOT NULL AND c_sb_class_code IS NULL)
         OR (c_sb_source_destination_type='CLASS' AND NULLIF(BTRIM(c_sb_class_code),'') IS NOT NULL AND c_sb_actor_code IS NULL))
       AND c_sb_inc_ext IS NULL AND c_sb_inc_ext_usecase_id IS NULL
       AND c_sb_condition_type IS NULL AND c_sb_condition IS NULL AND c_sb_true_jump_code IS NULL
       AND c_sb_jump_code IS NULL AND c_sb_jump_target_id IS NULL)
   OR (c_sb_element_type='USECASE_REFERENCE' AND c_sb_ordering>0
       AND c_sb_inc_ext IN('INCLUDE','EXTEND') AND c_sb_inc_ext_usecase_id IS NOT NULL
       AND c_sb_data_direction IS NULL AND c_sb_object_action_code IS NULL
       AND c_sb_source_destination_type IS NULL AND c_sb_actor_code IS NULL AND c_sb_class_code IS NULL
       AND c_sb_condition_type IS NULL AND c_sb_condition IS NULL AND c_sb_true_jump_code IS NULL
       AND c_sb_jump_code IS NULL AND c_sb_jump_target_id IS NULL)
   OR (c_sb_element_type='DECISION_POINT' AND c_sb_ordering>0
       AND c_sb_condition_type IN('SQL','EXPRESSION') AND NULLIF(BTRIM(c_sb_condition),'') IS NOT NULL
       AND NULLIF(BTRIM(c_sb_true_jump_code),'') IS NOT NULL
       AND c_sb_data_direction IS NULL AND c_sb_object_action_code IS NULL
       AND c_sb_source_destination_type IS NULL AND c_sb_actor_code IS NULL AND c_sb_class_code IS NULL
       AND c_sb_inc_ext IS NULL AND c_sb_inc_ext_usecase_id IS NULL
       AND c_sb_jump_code IS NULL AND c_sb_jump_target_id IS NULL)
   OR (c_sb_element_type='JUMP_CODE' AND c_sb_ordering>0
       AND NULLIF(BTRIM(c_sb_jump_code),'') IS NOT NULL AND c_sb_jump_target_id IS NOT NULL
       AND c_sb_data_direction IS NULL AND c_sb_object_action_code IS NULL
       AND c_sb_source_destination_type IS NULL AND c_sb_actor_code IS NULL AND c_sb_class_code IS NULL
       AND c_sb_inc_ext IS NULL AND c_sb_inc_ext_usecase_id IS NULL
       AND c_sb_condition_type IS NULL AND c_sb_condition IS NULL AND c_sb_true_jump_code IS NULL)
  );
 END IF;
END;
$ddl$;

CREATE UNIQUE INDEX IF NOT EXISTS uq_t_sprint_backlog_activity_root
 ON pulsar.t_cln_sprint_backlog(c_pb_id) WHERE c_sb_element_type='DIAGRAM';
CREATE UNIQUE INDEX IF NOT EXISTS uq_t_sprint_backlog_activity_order
 ON pulsar.t_cln_sprint_backlog(c_pb_id,c_sb_ordering)
 WHERE c_sb_element_type IN('INITIAL','FINAL','DATA_FLOW','USECASE_REFERENCE','DECISION_POINT','JUMP_CODE');
CREATE UNIQUE INDEX IF NOT EXISTS uq_t_sprint_backlog_activity_initial
 ON pulsar.t_cln_sprint_backlog(c_pb_id) WHERE c_sb_element_type='INITIAL';
CREATE UNIQUE INDEX IF NOT EXISTS uq_t_sprint_backlog_activity_final
 ON pulsar.t_cln_sprint_backlog(c_pb_id) WHERE c_sb_element_type='FINAL';
CREATE INDEX IF NOT EXISTS ix_t_sprint_backlog_activity_type
 ON pulsar.t_cln_sprint_backlog(c_pb_id,c_sb_element_type) WHERE c_sb_element_type IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_sprint_backlog_activity_object_action
 ON pulsar.t_cln_sprint_backlog(c_sb_object_action_code) WHERE c_sb_object_action_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_sprint_backlog_activity_actor
 ON pulsar.t_cln_sprint_backlog(c_sb_actor_code) WHERE c_sb_actor_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_sprint_backlog_activity_class
 ON pulsar.t_cln_sprint_backlog(c_sb_class_code) WHERE c_sb_class_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_sprint_backlog_activity_usecase_ref
 ON pulsar.t_cln_sprint_backlog(c_sb_inc_ext_usecase_id) WHERE c_sb_inc_ext_usecase_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_sprint_backlog_activity_jump_target
 ON pulsar.t_cln_sprint_backlog(c_pb_id,c_sb_jump_target_id) WHERE c_sb_jump_target_id IS NOT NULL;

-- Tag the Table 1 row-6 root by its exact Colony metadata tuple.
CREATE OR REPLACE FUNCTION pulsar.fn_colony_tag_activity_diagram_root()
RETURNS trigger LANGUAGE plpgsql AS $function$
BEGIN
 IF NEW.c_sb_colony_backlog='SB'
    AND NEW.c_sb_colony_inquiry='Activity Diagram'
    AND NEW.c_sb_colony_event='Sprint Backlog'
    AND NEW.c_sb_colony_reaction='Create' THEN
  NEW.c_sb_element_type:='DIAGRAM';
  -- Keep the mandatory SB ordering value; the root is excluded from element-order indexes.
  NEW.c_sb_ordering:=COALESCE(NEW.c_sb_ordering,nextval('pulsar.seq_pb_ordering'::regclass));
 END IF;
 RETURN NEW;
END;
$function$;
COMMENT ON FUNCTION pulsar.fn_colony_tag_activity_diagram_root() IS
 'Tags the Table 1 Activity Diagram root using its exact Colony metadata tuple; does not create elements or change guidance.';
DROP TRIGGER IF EXISTS trg_colony_tag_activity_diagram_root ON pulsar.t_cln_sprint_backlog;
CREATE TRIGGER trg_colony_tag_activity_diagram_root
 BEFORE INSERT OR UPDATE OF c_sb_colony_backlog,c_sb_colony_inquiry,c_sb_colony_event,c_sb_colony_reaction
 ON pulsar.t_cln_sprint_backlog FOR EACH ROW
 EXECUTE FUNCTION pulsar.fn_colony_tag_activity_diagram_root();

UPDATE pulsar.t_cln_sprint_backlog
 SET c_sb_element_type='DIAGRAM',
     c_sb_ordering=COALESCE(c_sb_ordering,nextval('pulsar.seq_pb_ordering'::regclass))
 WHERE c_sb_colony_backlog='SB' AND c_sb_colony_inquiry='Activity Diagram'
   AND c_sb_colony_event='Sprint Backlog' AND c_sb_colony_reaction='Create'
   AND c_sb_element_type IS DISTINCT FROM 'DIAGRAM';

COMMIT;

-- Completion validation: each diagram must contain exactly one INITIAL and one FINAL.
-- The unique partial indexes enforce at-most-one during editing.
