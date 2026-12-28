-- Table: pulsar.t_data_model_log

-- DROP TABLE IF EXISTS pulsar.t_data_model_log;

CREATE TABLE IF NOT EXISTS pulsar.t_data_model_log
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
    log_user text COLLATE pg_catalog."default",
    log_time timestamp without time zone,
    log_ip text COLLATE pg_catalog."default",
    log_state character varying(1) COLLATE pg_catalog."default"
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_data_model_log
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_data_model_log
    IS 'Data Model Change History / تاریخچه تغییرات مدل داده';