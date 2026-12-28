-- Table: pulsar.t_cln_condition_table

CREATE TABLE IF NOT EXISTS pulsar.t_cln_condition_table
(
    c_condition_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_sequence integer NOT NULL,
    c_class_id uuid NOT NULL,
    c_start_state character varying(255) COLLATE pg_catalog."default" NOT NULL,
    c_final_state character varying(255) COLLATE pg_catalog."default" NOT NULL,
    c_trigger character varying(255) COLLATE pg_catalog."default",
    c_condition text COLLATE pg_catalog."default",
    c_validation_contract text COLLATE pg_catalog."default",
    c_title character varying(255) COLLATE pg_catalog."default",
    c_description text COLLATE pg_catalog."default",
    c_user_id uuid,
    c_started_at timestamp with time zone,
    c_ended_at timestamp with time zone,
    c_score numeric(12,4),
    c_status character varying(30) COLLATE pg_catalog."default" NOT NULL DEFAULT 'READY'::character varying,
    c_created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    log_time timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    log_state text COLLATE pg_catalog."default" DEFAULT 'inserted'::text,
    log_user text COLLATE pg_catalog."default",
    log_ip text COLLATE pg_catalog."default",
    c_pb_id bigint NOT NULL,
    CONSTRAINT pk_t_condition_table PRIMARY KEY (c_condition_id),
    CONSTRAINT fk_contab_ref_pb FOREIGN KEY (c_pb_id)
        REFERENCES pulsar.t_cln_product_backlog (c_pb_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT fk_contab_ref_class FOREIGN KEY (c_class_id)
        REFERENCES pulsar.t_data_model (c_data_model_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE RESTRICT
        NOT VALID,
    CONSTRAINT ck_t_condition_table_state CHECK (c_start_state::text <> c_final_state::text)
)
TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_cln_condition_table
    OWNER to postgres;

-- Add the Class registry relationship for existing installations.
DO $CLASS_FK$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_contab_ref_class'
          AND conrelid = 'pulsar.t_cln_condition_table'::regclass
    ) THEN
        ALTER TABLE pulsar.t_cln_condition_table
            ADD CONSTRAINT fk_contab_ref_class
            FOREIGN KEY (c_class_id)
            REFERENCES pulsar.t_data_model (c_data_model_id)
            ON UPDATE NO ACTION
            ON DELETE RESTRICT
            NOT VALID;
    END IF;
END;
$CLASS_FK$;

-- Upgrade existing installations without silently assigning an unknown Class.
ALTER TABLE pulsar.t_cln_condition_table
    ADD COLUMN IF NOT EXISTS c_validation_contract text COLLATE pg_catalog."default";

DO $MIGRATION$
DECLARE
    v_unassigned_class_count bigint;
BEGIN
    SELECT COUNT(*)
      INTO v_unassigned_class_count
      FROM pulsar.t_cln_condition_table
     WHERE c_class_id IS NULL;

    IF v_unassigned_class_count > 0 THEN
        RAISE EXCEPTION
            'Cannot enforce NOT NULL on pulsar.t_cln_condition_table.c_class_id: % existing row(s) have no Class identity. Resolve these rows before rerunning this migration.',
            v_unassigned_class_count;
    END IF;

    ALTER TABLE pulsar.t_cln_condition_table
        ALTER COLUMN c_class_id SET NOT NULL;
END;
$MIGRATION$;

COMMENT ON TABLE pulsar.t_cln_condition_table
    IS 'Conditional state transitions within a Use Case / انتقال‌های شرطی وضعیت درون یک Use Case';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_condition_id
    IS 'Unique condition table row identifier / شناسه یکتای رکورد Condition Table';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_sequence
    IS 'Order of the condition within the Use Case / ترتیب شرط درون Use Case';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_class_id
    IS 'Required Class identity targeted by this state transition / شناسه اجباری کلاس هدف این انتقال وضعیت';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_start_state
    IS 'Initial state / وضعیت آغازین';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_final_state
    IS 'Resulting state / وضعیت نهایی';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_trigger
    IS 'Event or action triggering the transition / رویداد یا عملی که انتقال را فعال می‌کند';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_condition
    IS 'Condition required for the transition / شرط لازم برای انتقال';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_validation_contract
    IS 'Parameterized SQL validation contract source. Execution must use bound parameters and a read-only validation context / متن قرارداد اعتبارسنجی SQL پارامتری؛ اجرا باید با پارامترهای bind شده و Context فقط‌خواندنی انجام شود';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_title
    IS 'Condition title / عنوان شرط';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_description
    IS 'Condition description / شرح شرط';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_user_id
    IS 'User who performed or defined the condition / کاربری که شرط را اجرا یا تعریف کرده است';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_started_at
    IS 'Execution start timestamp / زمان شروع اجرا';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_ended_at
    IS 'Execution completion timestamp / زمان پایان اجرا';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_score
    IS 'Execution score / امتیاز اجرا';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_status
    IS 'Condition status / وضعیت شرط';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_created_at
    IS 'Record creation timestamp / زمان ایجاد رکورد';

COMMENT ON COLUMN pulsar.t_cln_condition_table.log_time
    IS 'Log timestamp / زمان ثبت لاگ';

COMMENT ON COLUMN pulsar.t_cln_condition_table.log_state
    IS 'Log operation state / وضعیت عملیات لاگ';

COMMENT ON COLUMN pulsar.t_cln_condition_table.log_user
    IS 'Log user / کاربر ثبت‌کننده لاگ';

COMMENT ON COLUMN pulsar.t_cln_condition_table.log_ip
    IS 'Log client IP / نشانی IP ثبت‌کننده لاگ';

-- Index: ix_t_condition_table_class
CREATE INDEX IF NOT EXISTS ix_t_condition_table_class
    ON pulsar.t_cln_condition_table USING btree
    (c_class_id ASC NULLS LAST);

-- Index: ix_t_condition_table_final_state
CREATE INDEX IF NOT EXISTS ix_t_condition_table_final_state
    ON pulsar.t_cln_condition_table USING btree
    (c_final_state COLLATE pg_catalog."default" ASC NULLS LAST);

-- Index: ix_t_condition_table_start_state
CREATE INDEX IF NOT EXISTS ix_t_condition_table_start_state
    ON pulsar.t_cln_condition_table USING btree
    (c_start_state COLLATE pg_catalog."default" ASC NULLS LAST);

-- Index: ix_t_condition_table_trigger
CREATE INDEX IF NOT EXISTS ix_t_condition_table_trigger
    ON pulsar.t_cln_condition_table USING btree
    (c_trigger COLLATE pg_catalog."default" ASC NULLS LAST);

-- Index: unq_ix_seq
CREATE UNIQUE INDEX IF NOT EXISTS unq_ix_seq
    ON pulsar.t_cln_condition_table USING btree
    (c_class_id ASC NULLS LAST, c_pb_id ASC NULLS LAST, c_sequence ASC NULLS LAST);
