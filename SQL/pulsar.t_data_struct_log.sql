-- Table: pulsar.t_data_struct_log

-- DROP TABLE IF EXISTS pulsar.t_data_struct_log;

CREATE TABLE IF NOT EXISTS pulsar.t_data_struct_log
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
    log_user text COLLATE pg_catalog."default",
    log_time timestamp without time zone,
    log_ip text COLLATE pg_catalog."default",
    log_state character varying(1) COLLATE pg_catalog."default"
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_data_struct_log
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_data_struct_log
    IS 'Data Structure Change History / تاریخچه تغییرات ساختار داده';