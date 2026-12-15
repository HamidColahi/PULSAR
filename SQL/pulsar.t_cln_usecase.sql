-- Table: pulsar.t_cln_usecase

CREATE TABLE IF NOT EXISTS pulsar.t_cln_usecase
(
    c_usecase_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_sb_id bigint NOT NULL,
    c_title character varying(255) COLLATE pg_catalog."default" NOT NULL,
    c_component_name character varying(255) COLLATE pg_catalog."default",
    c_user_story text COLLATE pg_catalog."default",
    c_priority numeric(12,4),
    c_status character varying(30) COLLATE pg_catalog."default" NOT NULL DEFAULT 'READY'::character varying,
    c_created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_t_usecase PRIMARY KEY (c_usecase_id),
    CONSTRAINT fk_t_usecase_sprint_backlog FOREIGN KEY (c_sb_id)
        REFERENCES pulsar.t_cln_sprint_backlog (c_sb_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_cln_usecase
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_cln_usecase
    IS 'Use Case definition and lifecycle data / تعریف و چرخه حیات Use Case';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_usecase_id
    IS 'Unique Use Case identifier / شناسه یکتای Use Case';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_sb_id
    IS 'Parent Sprint Backlog identifier / شناسه Sprint Backlog والد';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_title
    IS 'Analysis-stage title / عنوان Use Case در مرحله تحلیل';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_component_name
    IS 'Physical execution component name / نام فیزیکی کامپوننت اجرایی';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_user_story
    IS 'User Story description / شرح User Story';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_priority
    IS 'Use Case priority derived from Invite volume / اولویت Use Case مشتق‌شده از حجم Invite';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_status
    IS 'Use Case lifecycle status / وضعیت چرخه حیات Use Case';

COMMENT ON COLUMN pulsar.t_cln_usecase.c_created_at
    IS 'Use Case creation timestamp / تاریخ و زمان ایجاد Use Case';
-- Index: ix_t_usecase_priority

-- DROP INDEX IF EXISTS pulsar.ix_t_usecase_priority;

CREATE INDEX IF NOT EXISTS ix_t_usecase_priority
    ON pulsar.t_cln_usecase USING btree
    (c_priority ASC NULLS LAST)
;
-- Index: ix_t_usecase_sb

-- DROP INDEX IF EXISTS pulsar.ix_t_usecase_sb;

CREATE INDEX IF NOT EXISTS ix_t_usecase_sb
    ON pulsar.t_cln_usecase USING btree
    (c_sb_id ASC NULLS LAST)
;
-- Index: ix_t_usecase_status

-- DROP INDEX IF EXISTS pulsar.ix_t_usecase_status;

CREATE INDEX IF NOT EXISTS ix_t_usecase_status
    ON pulsar.t_cln_usecase USING btree
    (c_status COLLATE pg_catalog."default" ASC NULLS LAST)
;