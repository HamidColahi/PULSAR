-- Table: pulsar.t_function_output_config

CREATE TABLE IF NOT EXISTS pulsar.t_function_output_config
(
    output_config_id bigint NOT NULL GENERATED ALWAYS AS IDENTITY ( INCREMENT 1 START 1 MINVALUE 1 MAXVALUE 9223372036854775807 CACHE 1 ),
    config_code character varying(100) COLLATE pg_catalog."default" NOT NULL,
    config_group character varying(100) COLLATE pg_catalog."default" NOT NULL,
    schema_name character varying(128) COLLATE pg_catalog."default" NOT NULL,
    function_name character varying(256) COLLATE pg_catalog."default" NOT NULL,
    match_condition jsonb NOT NULL DEFAULT '{}'::jsonb,
    output_type_code character varying(100) COLLATE pg_catalog."default" NOT NULL,
    transform_key character varying(100) COLLATE pg_catalog."default",
    renderer_key character varying(100) COLLATE pg_catalog."default" NOT NULL,
    presentation_code character varying(100) COLLATE pg_catalog."default" NOT NULL,
    label_code character varying(200) COLLATE pg_catalog."default",
    display_options jsonb NOT NULL DEFAULT '{}'::jsonb,
    is_default boolean NOT NULL DEFAULT false,
    priority integer NOT NULL DEFAULT 100,
    is_active boolean NOT NULL DEFAULT true,
    created_at timestamp with time zone NOT NULL DEFAULT now(),
    updated_at timestamp with time zone NOT NULL DEFAULT now(),
    c_avatar_manager_id bigint,
    CONSTRAINT t_function_output_config_pkey PRIMARY KEY (output_config_id),
    CONSTRAINT t_function_output_config_config_code_key UNIQUE (config_code),
    CONSTRAINT fk_func_output_ref_avatar_manager FOREIGN KEY (c_avatar_manager_id)
        REFERENCES pulsar.t_avatar_manager (c_avatar_manager_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT fk_func_output_ref_func_def FOREIGN KEY (function_name)
        REFERENCES pulsar.t_function_definition (function_name) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT ck_function_output_config_condition_object CHECK (jsonb_typeof(match_condition) = 'object'::text),
    CONSTRAINT ck_function_output_config_options_object CHECK (jsonb_typeof(display_options) = 'object'::text),
    CONSTRAINT ck_function_output_config_priority CHECK (priority >= 0)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_function_output_config
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_function_output_config
    IS 'Defines metadata-driven presentation configurations for PostgreSQL function outputs, including output matching conditions, optional transformations, renderers, presentation modes, display options, and default selection.';

COMMENT ON COLUMN pulsar.t_function_output_config.output_config_id
    IS 'Unique surrogate identifier of the function output configuration.';

COMMENT ON COLUMN pulsar.t_function_output_config.config_code
    IS 'Unique stable code identifying this presentation configuration.';

COMMENT ON COLUMN pulsar.t_function_output_config.config_group
    IS 'Logical group of presentation options offered for the same output scenario.';

COMMENT ON COLUMN pulsar.t_function_output_config.schema_name
    IS 'PostgreSQL schema containing the target function.';

COMMENT ON COLUMN pulsar.t_function_output_config.function_name
    IS 'Name of the PostgreSQL function whose output is configured.';

COMMENT ON COLUMN pulsar.t_function_output_config.match_condition
    IS 'JSON object defining the runtime conditions under which this configuration applies.';

COMMENT ON COLUMN pulsar.t_function_output_config.output_type_code
    IS 'Code identifying the expected output data type or structural category.';

COMMENT ON COLUMN pulsar.t_function_output_config.transform_key
    IS 'Optional registered identifier of a data transformation operation applied before rendering.';

COMMENT ON COLUMN pulsar.t_function_output_config.renderer_key
    IS 'Registered identifier of the frontend renderer used to display the output.';

COMMENT ON COLUMN pulsar.t_function_output_config.presentation_code
    IS 'Code identifying the presentation mode, such as report, table, tree, chart, or text.';

COMMENT ON COLUMN pulsar.t_function_output_config.label_code
    IS 'Translation dictionary item code used to resolve the presentation option label.';

COMMENT ON COLUMN pulsar.t_function_output_config.display_options
    IS 'JSON object containing renderer-specific presentation settings without executable code.';

COMMENT ON COLUMN pulsar.t_function_output_config.is_default
    IS 'Indicates whether this configuration is the default option within its configuration group.';

COMMENT ON COLUMN pulsar.t_function_output_config.priority
    IS 'Non-negative ordering priority used when presenting or resolving eligible configurations.';

COMMENT ON COLUMN pulsar.t_function_output_config.is_active
    IS 'Indicates whether this configuration is enabled for runtime selection.';

COMMENT ON COLUMN pulsar.t_function_output_config.created_at
    IS 'Timestamp when the configuration record was created.';

COMMENT ON COLUMN pulsar.t_function_output_config.updated_at
    IS 'Timestamp when the configuration record was last updated.';
-- Index: ix_function_output_config_function

-- DROP INDEX IF EXISTS pulsar.ix_function_output_config_function;

CREATE INDEX IF NOT EXISTS ix_function_output_config_function
    ON pulsar.t_function_output_config USING btree
    (schema_name COLLATE pg_catalog."default" ASC NULLS LAST, function_name COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default
    WHERE is_active = true;
-- Index: ix_function_output_config_group

-- DROP INDEX IF EXISTS pulsar.ix_function_output_config_group;

CREATE INDEX IF NOT EXISTS ix_function_output_config_group
    ON pulsar.t_function_output_config USING btree
    (config_group COLLATE pg_catalog."default" ASC NULLS LAST, priority ASC NULLS LAST)
    TABLESPACE pg_default
    WHERE is_active = true;
-- Index: ux_function_output_config_default

-- DROP INDEX IF EXISTS pulsar.ux_function_output_config_default;

CREATE UNIQUE INDEX IF NOT EXISTS ux_function_output_config_default
    ON pulsar.t_function_output_config USING btree
    (config_group COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default
    WHERE is_active = true AND is_default = true;