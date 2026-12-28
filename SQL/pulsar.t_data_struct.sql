-- Table: pulsar.t_data_struct

-- DROP TABLE IF EXISTS pulsar.t_data_struct;

CREATE TABLE IF NOT EXISTS pulsar.t_data_struct
(
    c_data_struct_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_data_model_id uuid NOT NULL,
    c_field_name character varying(200) COLLATE pg_catalog."default" NOT NULL,
    c_field_order integer NOT NULL,
    c_data_type character varying(100) COLLATE pg_catalog."default" NOT NULL,
    c_length integer,
    c_precision integer,
    c_scale integer,
    c_nullable boolean NOT NULL DEFAULT true,
    c_primary_key boolean NOT NULL DEFAULT false,
    c_unique boolean NOT NULL DEFAULT false,
    c_default_value text COLLATE pg_catalog."default",
    c_identity boolean NOT NULL DEFAULT false,
    c_fk_data_model_id uuid,
    c_fk_field_name character varying(200) COLLATE pg_catalog."default",
    c_title character varying(500) COLLATE pg_catalog."default",
    c_description text COLLATE pg_catalog."default",
    c_state character varying(20) COLLATE pg_catalog."default" NOT NULL DEFAULT 'ACTIVE'::character varying,
    c_created_at timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_at timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_t_data_struct PRIMARY KEY (c_data_struct_id),
    CONSTRAINT uq_t_data_struct_field UNIQUE (c_data_model_id, c_field_name),
    CONSTRAINT uq_t_data_struct_order UNIQUE (c_data_model_id, c_field_order),
    CONSTRAINT fk_t_data_struct_fk_model FOREIGN KEY (c_fk_data_model_id)
        REFERENCES pulsar.t_data_model (c_data_model_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE RESTRICT,
    CONSTRAINT fk_t_data_struct_model FOREIGN KEY (c_data_model_id)
        REFERENCES pulsar.t_data_model (c_data_model_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE CASCADE,
    CONSTRAINT ck_t_data_struct_fk CHECK (c_fk_data_model_id IS NULL AND c_fk_field_name IS NULL OR c_fk_data_model_id IS NOT NULL AND c_fk_field_name IS NOT NULL),
    CONSTRAINT ck_t_data_struct_order CHECK (c_field_order > 0),
    CONSTRAINT ck_t_data_struct_state CHECK (c_state::text = ANY (ARRAY['ACTIVE'::character varying, 'INACTIVE'::character varying]::text[]))
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_data_struct
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_data_struct
    IS 'Data Model Field Structure / ساختار فیلدهای مدل داده';

COMMENT ON COLUMN pulsar.t_data_struct.c_data_struct_id
    IS 'Data Structure Identifier / شناسه ساختار داده';

COMMENT ON COLUMN pulsar.t_data_struct.c_data_model_id
    IS 'Owner Data Model Identifier / شناسه مدل داده مالک';

COMMENT ON COLUMN pulsar.t_data_struct.c_field_name
    IS 'Field Name / نام فیلد';

COMMENT ON COLUMN pulsar.t_data_struct.c_field_order
    IS 'Field Display Order / ترتیب فیلد';

COMMENT ON COLUMN pulsar.t_data_struct.c_data_type
    IS 'Database Data Type / نوع داده پایگاه داده';

COMMENT ON COLUMN pulsar.t_data_struct.c_length
    IS 'Data Length / طول داده';

COMMENT ON COLUMN pulsar.t_data_struct.c_precision
    IS 'Numeric Precision / دقت عددی';

COMMENT ON COLUMN pulsar.t_data_struct.c_scale
    IS 'Numeric Scale / مقیاس عددی';

COMMENT ON COLUMN pulsar.t_data_struct.c_nullable
    IS 'Nullable Field / امکان مقدار NULL';

COMMENT ON COLUMN pulsar.t_data_struct.c_primary_key
    IS 'Primary Key Field / فیلد کلید اصلی';

COMMENT ON COLUMN pulsar.t_data_struct.c_unique
    IS 'Unique Field / فیلد یکتا';

COMMENT ON COLUMN pulsar.t_data_struct.c_default_value
    IS 'Default Value Expression / عبارت مقدار پیش‌فرض';

COMMENT ON COLUMN pulsar.t_data_struct.c_identity
    IS 'Identity or Auto Generated Field / فیلد تولیدشونده خودکار';

COMMENT ON COLUMN pulsar.t_data_struct.c_fk_data_model_id
    IS 'Referenced Data Model Identifier / شناسه مدل داده مرجع';

COMMENT ON COLUMN pulsar.t_data_struct.c_fk_field_name
    IS 'Referenced Field Name / نام فیلد مرجع';

COMMENT ON COLUMN pulsar.t_data_struct.c_title
    IS 'Field Title / عنوان فیلد';

COMMENT ON COLUMN pulsar.t_data_struct.c_description
    IS 'Field Description / شرح فیلد';

COMMENT ON COLUMN pulsar.t_data_struct.c_state
    IS 'Field State / وضعیت فیلد';

COMMENT ON COLUMN pulsar.t_data_struct.c_created_at
    IS 'Creation Time / زمان ایجاد';

COMMENT ON COLUMN pulsar.t_data_struct.c_updated_at
    IS 'Last Update Time / زمان آخرین تغییر';
-- Index: ix_t_data_struct_fk_model

-- DROP INDEX IF EXISTS pulsar.ix_t_data_struct_fk_model;

CREATE INDEX IF NOT EXISTS ix_t_data_struct_fk_model
    ON pulsar.t_data_struct USING btree
    (c_fk_data_model_id ASC NULLS LAST)
;
-- Index: ix_t_data_struct_model

-- DROP INDEX IF EXISTS pulsar.ix_t_data_struct_model;

CREATE INDEX IF NOT EXISTS ix_t_data_struct_model
    ON pulsar.t_data_struct USING btree
    (c_data_model_id ASC NULLS LAST)
;
-- Index: ix_t_data_struct_state

-- DROP INDEX IF EXISTS pulsar.ix_t_data_struct_state;

CREATE INDEX IF NOT EXISTS ix_t_data_struct_state
    ON pulsar.t_data_struct USING btree
    (c_state COLLATE pg_catalog."default" ASC NULLS LAST)
;

-- Trigger: trg_t_data_struct_log

-- DROP TRIGGER IF EXISTS trg_t_data_struct_log ON pulsar.t_data_struct;

CREATE OR REPLACE TRIGGER trg_t_data_struct_log
    AFTER INSERT OR DELETE OR UPDATE 
    ON pulsar.t_data_struct
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.fn_t_data_struct_log();