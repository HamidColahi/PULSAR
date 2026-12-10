-- Table: pulsar.t_data_model

CREATE TABLE IF NOT EXISTS pulsar.t_data_model
(
    c_data_model_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_model_name character varying(200) COLLATE pg_catalog."default" NOT NULL,
    c_model_type character varying(20) COLLATE pg_catalog."default" NOT NULL,
    c_schema_name character varying(200) COLLATE pg_catalog."default" NOT NULL,
    c_object_name character varying(200) COLLATE pg_catalog."default" NOT NULL,
    c_title character varying(500) COLLATE pg_catalog."default",
    c_description text COLLATE pg_catalog."default",
    c_state character varying(20) COLLATE pg_catalog."default" NOT NULL DEFAULT 'ACTIVE'::character varying,
    c_created_at timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_at timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_pb_id bigint NOT NULL,
    CONSTRAINT pk_t_data_model PRIMARY KEY (c_data_model_id),
    CONSTRAINT uq_t_data_model_name UNIQUE (c_model_name),
    CONSTRAINT uq_t_data_model_object UNIQUE (c_schema_name, c_object_name),
    CONSTRAINT fk_data_model_ref_product_backlog FOREIGN KEY (c_pb_id)
        REFERENCES pulsar.t_cln_product_backlog (c_pb_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT ck_t_data_model_state CHECK (c_state::text = ANY (ARRAY['ACTIVE'::character varying, 'INACTIVE'::character varying]::text[])),
    CONSTRAINT ck_t_data_model_type CHECK (c_model_type::text = ANY (ARRAY['TABLE'::character varying, 'VIEW'::character varying]::text[]))
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_data_model
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_data_model
    IS 'Data Model Metadata / متادیتای مدل داده';

COMMENT ON COLUMN pulsar.t_data_model.c_data_model_id
    IS 'Data Model Identifier / شناسه مدل داده';

COMMENT ON COLUMN pulsar.t_data_model.c_model_name
    IS 'Logical Model Name / نام منطقی مدل';

COMMENT ON COLUMN pulsar.t_data_model.c_model_type
    IS 'Database Object Type / نوع شیء پایگاه داده';

COMMENT ON COLUMN pulsar.t_data_model.c_schema_name
    IS 'Database Schema Name / نام Schema پایگاه داده';

COMMENT ON COLUMN pulsar.t_data_model.c_object_name
    IS 'Database Object Name / نام شیء پایگاه داده';

COMMENT ON COLUMN pulsar.t_data_model.c_title
    IS 'Model Title / عنوان مدل';

COMMENT ON COLUMN pulsar.t_data_model.c_description
    IS 'Model Description / شرح مدل';

COMMENT ON COLUMN pulsar.t_data_model.c_state
    IS 'Model State / وضعیت مدل';

COMMENT ON COLUMN pulsar.t_data_model.c_created_at
    IS 'Creation Time / زمان ایجاد';

COMMENT ON COLUMN pulsar.t_data_model.c_updated_at
    IS 'Last Update Time / زمان آخرین تغییر';
-- Index: ix_t_data_model_schema_object

-- DROP INDEX IF EXISTS pulsar.ix_t_data_model_schema_object;

CREATE INDEX IF NOT EXISTS ix_t_data_model_schema_object
    ON pulsar.t_data_model USING btree
    (c_schema_name COLLATE pg_catalog."default" ASC NULLS LAST, c_object_name COLLATE pg_catalog."default" ASC NULLS LAST)
;
-- Index: ix_t_data_model_state

-- DROP INDEX IF EXISTS pulsar.ix_t_data_model_state;

CREATE INDEX IF NOT EXISTS ix_t_data_model_state
    ON pulsar.t_data_model USING btree
    (c_state COLLATE pg_catalog."default" ASC NULLS LAST)
;
-- Index: ix_t_data_model_type

-- DROP INDEX IF EXISTS pulsar.ix_t_data_model_type;

CREATE INDEX IF NOT EXISTS ix_t_data_model_type
    ON pulsar.t_data_model USING btree
    (c_model_type COLLATE pg_catalog."default" ASC NULLS LAST)
;

-- Trigger: trg_t_data_model_log

-- DROP TRIGGER IF EXISTS trg_t_data_model_log ON pulsar.t_data_model;

CREATE OR REPLACE TRIGGER trg_t_data_model_log
    AFTER INSERT OR DELETE OR UPDATE 
    ON pulsar.t_data_model
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.fn_t_data_model_log();