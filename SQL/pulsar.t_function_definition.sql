-- Table: pulsar.t_function_definition

CREATE TABLE IF NOT EXISTS pulsar.t_function_definition
(
    function_name character varying(255) COLLATE pg_catalog."default" NOT NULL,
    schema_name character varying(255) COLLATE pg_catalog."default" NOT NULL DEFAULT 'pulsar'::character varying,
    source_code text COLLATE pg_catalog."default" NOT NULL,
    call_template text COLLATE pg_catalog."default" NOT NULL,
    description text COLLATE pg_catalog."default",
    documentation text COLLATE pg_catalog."default",
    return_type text COLLATE pg_catalog."default",
    state character varying(20) COLLATE pg_catalog."default" NOT NULL DEFAULT 'DRAFT'::character varying,
    version integer NOT NULL DEFAULT 1,
    is_active boolean NOT NULL DEFAULT true,
    created_by character varying(100) COLLATE pg_catalog."default",
    created_at timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_by character varying(100) COLLATE pg_catalog."default",
    updated_at timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    parameter_definition jsonb NOT NULL DEFAULT '[]'::jsonb,
    output_definition jsonb NOT NULL DEFAULT '{}'::jsonb,
    c_pb_id bigint NOT NULL DEFAULT 24,
    CONSTRAINT t_function_definition_pkey PRIMARY KEY (function_name),
    CONSTRAINT fk_func_def_ref_pb FOREIGN KEY (c_pb_id)
        REFERENCES pulsar.t_cln_product_backlog (c_pb_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT t_function_definition_state_chk CHECK (state::text = ANY (ARRAY['DRAFT'::character varying, 'TEST'::character varying, 'ACTIVE'::character varying, 'DISABLED'::character varying]::text[]))
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_function_definition
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_function_definition
    IS 'PULSAR function definition repository / مخزن تعریف توابع PULSAR';

COMMENT ON COLUMN pulsar.t_function_definition.function_name
    IS 'PostgreSQL function name and primary key / نام تابع PostgreSQL و کلید اصلی';

COMMENT ON COLUMN pulsar.t_function_definition.schema_name
    IS 'PostgreSQL schema containing the function / اسکیما محل ایجاد تابع';

COMMENT ON COLUMN pulsar.t_function_definition.source_code
    IS 'Complete CREATE OR REPLACE FUNCTION source / سورس کامل CREATE OR REPLACE FUNCTION';

COMMENT ON COLUMN pulsar.t_function_definition.call_template
    IS 'Runtime function call template / الگوی فراخوانی Runtime تابع';

COMMENT ON COLUMN pulsar.t_function_definition.description
    IS 'Short function description / توضیح کوتاه تابع';

COMMENT ON COLUMN pulsar.t_function_definition.documentation
    IS 'Developer documentation and usage notes / مستندات توسعه و نحوه استفاده';

COMMENT ON COLUMN pulsar.t_function_definition.return_type
    IS 'Function return type / نوع خروجی تابع';

COMMENT ON COLUMN pulsar.t_function_definition.state
    IS 'Function lifecycle state / وضعیت چرخه عمر تابع';

COMMENT ON COLUMN pulsar.t_function_definition.version
    IS 'Function definition version / نسخه تعریف تابع';

COMMENT ON COLUMN pulsar.t_function_definition.is_active
    IS 'Whether the function is available for runtime execution / فعال بودن تابع برای اجرای Runtime';

-- Trigger: trg_sync_function_definition_metadata

-- DROP TRIGGER IF EXISTS trg_sync_function_definition_metadata ON pulsar.t_function_definition;

CREATE OR REPLACE TRIGGER trg_sync_function_definition_metadata
    AFTER INSERT OR UPDATE OF source_code
    ON pulsar.t_function_definition
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.trg_sync_function_definition_metadata();