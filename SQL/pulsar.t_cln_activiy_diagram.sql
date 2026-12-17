-- Table: pulsar.t_cln_activiy_diagram
-- Colony Activity Diagram persistence model.
-- The spelling "activiy" is intentional and retained by project decision.

CREATE TABLE IF NOT EXISTS pulsar.t_cln_activiy_diagram
(
    c_activity_diagram_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_usecase_id uuid NOT NULL,
    c_order integer NOT NULL,
    c_element_type character varying(30) NOT NULL,

    -- DATA_FLOW payload
    c_data_direction character varying(10),
    c_object_action_code text,
    c_source_destination_type character varying(10),
    c_actor_code text,
    c_class_code text,

    -- INCLUDE / EXTEND payload
    c_inc_ext character varying(10),
    c_inc_ext_usecase_id uuid,

    -- DECISION_POINT payload
    c_condition_type character varying(20),
    c_condition text,
    c_true_jump_code character varying(100),

    -- JUMP_CODE payload
    c_jump_code character varying(100),
    c_jump_target_id uuid,

    c_created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_t_cln_activiy_diagram PRIMARY KEY (c_activity_diagram_id),
    CONSTRAINT uq_t_cln_activiy_diagram_usecase_order UNIQUE (c_usecase_id, c_order),
    CONSTRAINT uq_t_cln_activiy_diagram_usecase_id UNIQUE (c_usecase_id, c_activity_diagram_id),
    CONSTRAINT uq_t_cln_activiy_diagram_jump_code UNIQUE (c_usecase_id, c_jump_code),

    CONSTRAINT fk_t_cln_activiy_diagram_usecase
        FOREIGN KEY (c_usecase_id)
        REFERENCES pulsar.t_cln_usecase (c_usecase_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION,

    CONSTRAINT fk_t_cln_activiy_diagram_include_usecase
        FOREIGN KEY (c_inc_ext_usecase_id)
        REFERENCES pulsar.t_cln_usecase (c_usecase_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION,

    CONSTRAINT fk_t_cln_activiy_diagram_true_jump
        FOREIGN KEY (c_usecase_id, c_true_jump_code)
        REFERENCES pulsar.t_cln_activiy_diagram (c_usecase_id, c_jump_code)
        ON UPDATE NO ACTION ON DELETE NO ACTION
        DEFERRABLE INITIALLY DEFERRED,

    CONSTRAINT fk_t_cln_activiy_diagram_jump_target
        FOREIGN KEY (c_usecase_id, c_jump_target_id)
        REFERENCES pulsar.t_cln_activiy_diagram (c_usecase_id, c_activity_diagram_id)
        ON UPDATE NO ACTION ON DELETE NO ACTION
        DEFERRABLE INITIALLY DEFERRED,

    CONSTRAINT ck_t_cln_activiy_diagram_order CHECK (c_order > 0),

    CONSTRAINT ck_t_cln_activiy_diagram_element_type
        CHECK (c_element_type IN
            ('INITIAL', 'FINAL', 'DATA_FLOW', 'USECASE_REFERENCE',
             'DECISION_POINT', 'JUMP_CODE')),

    CONSTRAINT ck_t_cln_activiy_diagram_payload CHECK
    (
        (
            c_element_type IN ('INITIAL', 'FINAL')
            AND c_data_direction IS NULL AND c_object_action_code IS NULL
            AND c_source_destination_type IS NULL AND c_actor_code IS NULL
            AND c_class_code IS NULL AND c_inc_ext IS NULL
            AND c_inc_ext_usecase_id IS NULL AND c_condition_type IS NULL
            AND c_condition IS NULL AND c_true_jump_code IS NULL
            AND c_jump_code IS NULL AND c_jump_target_id IS NULL
        )
        OR
        (
            c_element_type = 'DATA_FLOW'
            AND c_data_direction IN ('INBOUND', 'OUTBOUND')
            AND NULLIF(BTRIM(c_object_action_code), '') IS NOT NULL
            AND c_source_destination_type IN ('ACTOR', 'CLASS')
            AND (
                (c_source_destination_type = 'ACTOR'
                 AND NULLIF(BTRIM(c_actor_code), '') IS NOT NULL
                 AND c_class_code IS NULL)
                OR
                (c_source_destination_type = 'CLASS'
                 AND NULLIF(BTRIM(c_class_code), '') IS NOT NULL
                 AND c_actor_code IS NULL)
            )
            AND c_inc_ext IS NULL AND c_inc_ext_usecase_id IS NULL
            AND c_condition_type IS NULL AND c_condition IS NULL
            AND c_true_jump_code IS NULL AND c_jump_code IS NULL
            AND c_jump_target_id IS NULL
        )
        OR
        (
            c_element_type = 'USECASE_REFERENCE'
            AND c_inc_ext IN ('INCLUDE', 'EXTEND')
            AND c_inc_ext_usecase_id IS NOT NULL
            AND c_inc_ext_usecase_id <> c_usecase_id
            AND c_data_direction IS NULL AND c_object_action_code IS NULL
            AND c_source_destination_type IS NULL AND c_actor_code IS NULL
            AND c_class_code IS NULL AND c_condition_type IS NULL
            AND c_condition IS NULL AND c_true_jump_code IS NULL
            AND c_jump_code IS NULL AND c_jump_target_id IS NULL
        )
        OR
        (
            c_element_type = 'DECISION_POINT'
            AND c_condition_type IN ('SQL', 'EXPRESSION')
            AND NULLIF(BTRIM(c_condition), '') IS NOT NULL
            AND NULLIF(BTRIM(c_true_jump_code), '') IS NOT NULL
            AND c_data_direction IS NULL AND c_object_action_code IS NULL
            AND c_source_destination_type IS NULL AND c_actor_code IS NULL
            AND c_class_code IS NULL AND c_inc_ext IS NULL
            AND c_inc_ext_usecase_id IS NULL AND c_jump_code IS NULL
            AND c_jump_target_id IS NULL
        )
        OR
        (
            c_element_type = 'JUMP_CODE'
            AND NULLIF(BTRIM(c_jump_code), '') IS NOT NULL
            AND c_jump_target_id IS NOT NULL
            AND c_data_direction IS NULL AND c_object_action_code IS NULL
            AND c_source_destination_type IS NULL AND c_actor_code IS NULL
            AND c_class_code IS NULL AND c_inc_ext IS NULL
            AND c_inc_ext_usecase_id IS NULL AND c_condition_type IS NULL
            AND c_condition IS NULL AND c_true_jump_code IS NULL
        )
    )
);

ALTER TABLE IF EXISTS pulsar.t_cln_activiy_diagram OWNER TO postgres;

COMMENT ON TABLE pulsar.t_cln_activiy_diagram IS
    'Colony Activity Diagram elements and sequential execution metadata for a Use Case / عناصر نمودار فعالیت Colony و Metadata اجرای ترتیبی در محدوده Use Case';

COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_activity_diagram_id IS
    'Unique Activity Diagram element identifier / شناسه یکتای عنصر نمودار فعالیت';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_usecase_id IS
    'Owning Use Case; all rows in one diagram share this identifier / Use Case مالک؛ تمام رکوردهای یک نمودار این شناسه را دارند';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_order IS
    'Developer-defined unique positive execution order within the parent Use Case; required for every row including JUMP_CODE / ترتیب اجرای مثبت و یکتای تعیین‌شده توسط توسعه‌دهنده در Use Case والد؛ برای تمام رکوردها از جمله JUMP_CODE اجباری است';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_element_type IS
    'Element discriminator: INITIAL, FINAL, DATA_FLOW, USECASE_REFERENCE, DECISION_POINT, or JUMP_CODE / نوع عنصر نمودار';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_data_direction IS
    'DATA_FLOW direction: INBOUND or OUTBOUND / جهت جریان داده';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_object_action_code IS
    'Referenced Colony Object Action code / کد Object Action مرتبط';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_source_destination_type IS
    'DATA_FLOW endpoint kind: ACTOR or CLASS / نوع انتهای جریان داده';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_actor_code IS
    'Actor endpoint code; populated only when endpoint kind is ACTOR / کد Actor؛ فقط برای انتهای از نوع ACTOR';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_class_code IS
    'Class endpoint code; populated only when endpoint kind is CLASS / کد Class؛ فقط برای انتهای از نوع CLASS';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_inc_ext IS
    'USECASE_REFERENCE subtype: INCLUDE (mandatory) or EXTEND (optional user-selected) / زیرنوع ارجاع Use Case: INCLUDE اجباری یا EXTEND اختیاری با انتخاب کاربر';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_inc_ext_usecase_id IS
    'Referenced Use Case for INCLUDE or EXTEND / شناسه Use Case مقصد برای INCLUDE یا EXTEND';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_condition_type IS
    'DECISION_POINT condition interpreter: SQL or EXPRESSION / نوع مفسر شرط Decision Point';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_condition IS
    'Boolean condition source interpreted by the Colony runtime using the selected condition type / متن شرط Boolean که Runtime روش Colony بر اساس نوع مفسر اجرا می‌کند';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_true_jump_code IS
    'Use-Case-local JUMP_CODE invoked when the Decision Point condition evaluates to TRUE; FALSE continues to the next c_order / کد پرش در همان Use Case که در صورت TRUE اجرا می‌شود؛ در حالت FALSE اجرای c_order بعدی ادامه می‌یابد';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_jump_code IS
    'Unique jump identifier within the parent Use Case / شناسه یکتای Jump در محدوده Use Case والد';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_jump_target_id IS
    'Target Activity Diagram row in the same Use Case; any row type may be targeted, including FINAL / شناسه رکورد مقصد در همان Use Case؛ مقصد می‌تواند هر نوع رکورد از جمله FINAL باشد';
COMMENT ON COLUMN pulsar.t_cln_activiy_diagram.c_created_at IS
    'Record creation timestamp / زمان ایجاد رکورد';

-- Partial unique indexes enforce at most one INITIAL and one FINAL while editing.
-- Completion validation must enforce the existence of exactly one of each.
CREATE UNIQUE INDEX IF NOT EXISTS uq_t_cln_activiy_diagram_initial
    ON pulsar.t_cln_activiy_diagram (c_usecase_id)
    WHERE c_element_type = 'INITIAL';

CREATE UNIQUE INDEX IF NOT EXISTS uq_t_cln_activiy_diagram_final
    ON pulsar.t_cln_activiy_diagram (c_usecase_id)
    WHERE c_element_type = 'FINAL';

CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_type
    ON pulsar.t_cln_activiy_diagram (c_usecase_id, c_element_type);
CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_object_action
    ON pulsar.t_cln_activiy_diagram (c_object_action_code)
    WHERE c_object_action_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_actor
    ON pulsar.t_cln_activiy_diagram (c_actor_code)
    WHERE c_actor_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_class
    ON pulsar.t_cln_activiy_diagram (c_class_code)
    WHERE c_class_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_include_usecase
    ON pulsar.t_cln_activiy_diagram (c_inc_ext_usecase_id)
    WHERE c_inc_ext_usecase_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_jump_target
    ON pulsar.t_cln_activiy_diagram (c_usecase_id, c_jump_target_id)
    WHERE c_jump_target_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_t_cln_activiy_diagram_true_jump
    ON pulsar.t_cln_activiy_diagram (c_usecase_id, c_true_jump_code)
    WHERE c_true_jump_code IS NOT NULL;

-- External code references intentionally remain TEXT until the authoritative
-- t_cln_object_action, t_cln_actor, and t_cln_class key definitions are present
-- in the PULSAR SQL repository. Add foreign keys only after verifying the exact
-- referenced table/column names and data types; do not infer them.
