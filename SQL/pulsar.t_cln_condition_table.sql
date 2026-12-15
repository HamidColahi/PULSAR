-- Table: pulsar.t_cln_condition_table

CREATE TABLE IF NOT EXISTS pulsar.t_cln_condition_table
(
    c_condition_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_usecase_id uuid NOT NULL,
    c_sequence integer NOT NULL,
    c_class_id uuid,
    c_start_state character varying(255) COLLATE pg_catalog."default" NOT NULL,
    c_final_state character varying(255) COLLATE pg_catalog."default" NOT NULL,
    c_trigger character varying(255) COLLATE pg_catalog."default",
    c_condition text COLLATE pg_catalog."default",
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
    CONSTRAINT pk_t_condition_table PRIMARY KEY (c_condition_id),
    CONSTRAINT uq_t_condition_table_sequence UNIQUE (c_usecase_id, c_sequence),
    CONSTRAINT fk_t_condition_table_usecase FOREIGN KEY (c_usecase_id)
        REFERENCES pulsar.t_cln_usecase (c_usecase_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT ck_t_condition_table_state CHECK (c_start_state::text <> c_final_state::text)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_cln_condition_table
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_cln_condition_table
    IS 'Conditional state transitions within a Use Case / انتقال‌های شرطی وضعیت درون یک Use Case';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_condition_id
    IS 'Unique condition table row identifier / شناسه یکتای رکورد Condition Table';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_usecase_id
    IS 'Parent Use Case / Use Case والد';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_sequence
    IS 'Order of the condition within the Use Case / ترتیب شرط درون Use Case';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_class_id
    IS 'Class associated with the state transition / Class مرتبط با انتقال وضعیت';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_start_state
    IS 'Initial state / وضعیت آغازین';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_final_state
    IS 'Resulting state / وضعیت نهایی';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_trigger
    IS 'Event or action triggering the transition / رویداد یا عملی که انتقال را فعال می‌کند';

COMMENT ON COLUMN pulsar.t_cln_condition_table.c_condition
    IS 'Condition required for the transition / شرط لازم برای انتقال';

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

-- DROP INDEX IF EXISTS pulsar.ix_t_condition_table_class;

CREATE INDEX IF NOT EXISTS ix_t_condition_table_class
    ON pulsar.t_cln_condition_table USING btree
    (c_class_id ASC NULLS LAST)
;
-- Index: ix_t_condition_table_final_state

-- DROP INDEX IF EXISTS pulsar.ix_t_condition_table_final_state;

CREATE INDEX IF NOT EXISTS ix_t_condition_table_final_state
    ON pulsar.t_cln_condition_table USING btree
    (c_final_state COLLATE pg_catalog."default" ASC NULLS LAST)
;
-- Index: ix_t_condition_table_start_state

-- DROP INDEX IF EXISTS pulsar.ix_t_condition_table_start_state;

CREATE INDEX IF NOT EXISTS ix_t_condition_table_start_state
    ON pulsar.t_cln_condition_table USING btree
    (c_start_state COLLATE pg_catalog."default" ASC NULLS LAST)
;
-- Index: ix_t_condition_table_trigger

-- DROP INDEX IF EXISTS pulsar.ix_t_condition_table_trigger;

CREATE INDEX IF NOT EXISTS ix_t_condition_table_trigger
    ON pulsar.t_cln_condition_table USING btree
    (c_trigger COLLATE pg_catalog."default" ASC NULLS LAST)
;
-- Index: ix_t_condition_table_usecase

-- DROP INDEX IF EXISTS pulsar.ix_t_condition_table_usecase;

CREATE INDEX IF NOT EXISTS ix_t_condition_table_usecase
    ON pulsar.t_cln_condition_table USING btree
    (c_usecase_id ASC NULLS LAST)
;