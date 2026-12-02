-- Table: pulsar.t_function_output_analysis_session

CREATE TABLE IF NOT EXISTS pulsar.t_function_output_analysis_session
(
    c_analysis_session_id uuid NOT NULL DEFAULT gen_random_uuid(),
    c_user_id uuid NOT NULL,
    c_ai_definition_id uuid NOT NULL,
    output_config_id bigint NOT NULL,
    c_definition_code character varying(100) COLLATE pg_catalog."default" NOT NULL,
    c_topic character varying(200) COLLATE pg_catalog."default" NOT NULL,
    c_payload_ciphertext bytea NOT NULL,
    c_encryption_nonce bytea NOT NULL,
    c_encryption_tag bytea NOT NULL,
    c_encryption_key_ref character varying(255) COLLATE pg_catalog."default" NOT NULL,
    c_encryption_key_version character varying(100) COLLATE pg_catalog."default" NOT NULL,
    c_current_section_index integer NOT NULL DEFAULT 0,
    c_status character varying(20) COLLATE pg_catalog."default" NOT NULL DEFAULT 'READY'::character varying,
    c_conversation_id uuid,
    c_created_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_at timestamp with time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_expires_at timestamp with time zone NOT NULL DEFAULT (CURRENT_TIMESTAMP + '30 days'::interval),
    CONSTRAINT pk_function_output_analysis_session PRIMARY KEY (c_analysis_session_id),
    CONSTRAINT fk_function_output_analysis_session_config FOREIGN KEY (output_config_id)
        REFERENCES pulsar.t_function_output_config (output_config_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE RESTRICT,
    CONSTRAINT fk_function_output_analysis_session_definition FOREIGN KEY (c_ai_definition_id)
        REFERENCES pulsar.t_ai_definition (c_ai_definition_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE RESTRICT,
    CONSTRAINT fk_function_output_analysis_session_user FOREIGN KEY (c_user_id)
        REFERENCES pulsar.t_user (c_user_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE CASCADE,
    CONSTRAINT ck_function_output_analysis_session_ciphertext CHECK (octet_length(c_payload_ciphertext) > 0),
    CONSTRAINT ck_function_output_analysis_session_nonce CHECK (octet_length(c_encryption_nonce) = 12),
    CONSTRAINT ck_function_output_analysis_session_tag CHECK (octet_length(c_encryption_tag) = 16),
    CONSTRAINT ck_function_output_analysis_session_index CHECK (c_current_section_index >= 0),
    CONSTRAINT ck_function_output_analysis_session_status CHECK (c_status::text = ANY (ARRAY['READY'::character varying, 'PAUSED'::character varying, 'COMPLETED'::character varying, 'STOPPED'::character varying]::text[])),
    CONSTRAINT ck_function_output_analysis_session_topic CHECK (length(btrim(c_topic::text)) > 0)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_function_output_analysis_session
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_function_output_analysis_session
    IS 'Encrypted Pali Analyst Function output analysis session / نشست رمزنگاری‌شده تحلیل خروجی تابع توسط Pali Analyst';

COMMENT ON COLUMN pulsar.t_function_output_analysis_session.c_user_id
    IS 'Authenticated owner of the analysis session / مالک نشست تحلیل';

COMMENT ON COLUMN pulsar.t_function_output_analysis_session.c_ai_definition_id
    IS 'Pali Analyst AI definition used by the session / تعریف هوش مصنوعی Pali Analyst';

COMMENT ON COLUMN pulsar.t_function_output_analysis_session.output_config_id
    IS 'Function output configuration that grants resource access / پیکربندی خروجی که مجوز منابع را تعیین می‌کند';

COMMENT ON COLUMN pulsar.t_function_output_analysis_session.c_payload_ciphertext
    IS 'AES-GCM encrypted Function output, sections, evidence references, and checkpoints / خروجی تابع، بخش‌ها، ارجاعات شواهد و نقاط کنترل رمزنگاری‌شده';
-- Index: ix_function_output_analysis_session_expiry

-- DROP INDEX IF EXISTS pulsar.ix_function_output_analysis_session_expiry;

CREATE INDEX IF NOT EXISTS ix_function_output_analysis_session_expiry
    ON pulsar.t_function_output_analysis_session USING btree
    (c_expires_at ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: ix_function_output_analysis_session_user_updated

-- DROP INDEX IF EXISTS pulsar.ix_function_output_analysis_session_user_updated;

CREATE INDEX IF NOT EXISTS ix_function_output_analysis_session_user_updated
    ON pulsar.t_function_output_analysis_session USING btree
    (c_user_id ASC NULLS LAST, c_updated_at DESC NULLS FIRST)
    TABLESPACE pg_default;