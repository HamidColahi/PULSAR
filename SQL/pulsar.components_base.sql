-- Table: pulsar.components_base

CREATE TABLE IF NOT EXISTS pulsar.components_base
(
    component_name text COLLATE pg_catalog."default" NOT NULL,
    tbl_name text COLLATE pg_catalog."default" NOT NULL,
    schm_name text COLLATE pg_catalog."default" NOT NULL,
    primary_key text COLLATE pg_catalog."default" NOT NULL,
    where_clause text COLLATE pg_catalog."default" NOT NULL,
    CONSTRAINT components_base_pkey PRIMARY KEY (component_name)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.components_base
    OWNER to postgres;

COMMENT ON TABLE pulsar.components_base
    IS 'Base metadata and runtime data definition for dynamic components / فراداده پایه و تعریف داده در زمان اجرا برای مؤلفه‌های پویا';

COMMENT ON COLUMN pulsar.components_base.component_name
    IS 'Unique name identifying the dynamic component / نام یکتای شناسایی مؤلفه پویا';

COMMENT ON COLUMN pulsar.components_base.tbl_name
    IS 'Database table associated with the component / نام جدول پایگاه داده مرتبط با مؤلفه';

COMMENT ON COLUMN pulsar.components_base.schm_name
    IS 'Database schema containing the component data table / نام Schema پایگاه داده حاوی جدول داده مؤلفه';

COMMENT ON COLUMN pulsar.components_base.primary_key
    IS 'Primary key field or fields of the component data table / فیلد یا فیلدهای کلید اصلی جدول داده مؤلفه';

COMMENT ON COLUMN pulsar.components_base.where_clause
    IS 'Metadata-defined filter condition used to restrict component data / شرط فیلتر تعریف‌شده در فراداده برای محدود کردن داده‌های مؤلفه';

-- Trigger: trg_validate_components_base

-- DROP TRIGGER IF EXISTS trg_validate_components_base ON pulsar.components_base;

CREATE OR REPLACE TRIGGER trg_validate_components_base
    BEFORE INSERT OR UPDATE 
    ON pulsar.components_base
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.trg_validate_components_base();