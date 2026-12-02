-- Table: pulsar.translation_dictionary

CREATE TABLE IF NOT EXISTS pulsar.translation_dictionary
(
    id integer NOT NULL DEFAULT nextval('pulsar.translation_dictionary_id_seq'::regclass),
    item_code character varying COLLATE pg_catalog."default" NOT NULL,
    language_code character varying(10) COLLATE pg_catalog."default" NOT NULL,
    translated_text text COLLATE pg_catalog."default" NOT NULL,
    context_type character varying(50) COLLATE pg_catalog."default",
    owner_column_table character varying(50) COLLATE pg_catalog."default",
    form_name character varying(100) COLLATE pg_catalog."default",
    CONSTRAINT translation_dictionary_pkey PRIMARY KEY (id),
    CONSTRAINT translation_dictionary_unique_code_lang UNIQUE (item_code, language_code),
    CONSTRAINT fk_td_ref_lang FOREIGN KEY (language_code)
        REFERENCES pulsar.t_language (language_code) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.translation_dictionary
    OWNER to postgres;

GRANT ALL ON TABLE pulsar.translation_dictionary TO postgres;

COMMENT ON TABLE pulsar.translation_dictionary
    IS 'Existing table description.';
-- Index: idx_translation_form

-- DROP INDEX IF EXISTS pulsar.idx_translation_form;

CREATE INDEX IF NOT EXISTS idx_translation_form
    ON pulsar.translation_dictionary USING btree
    (form_name COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default;