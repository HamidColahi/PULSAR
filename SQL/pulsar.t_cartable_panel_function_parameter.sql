-- Table: pulsar.t_cartable_panel_function_parameter
-- Per-Panel parameter source configuration for registered PostgreSQL Functions.

CREATE TABLE IF NOT EXISTS pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key text NOT NULL,
    c_panel_key text NOT NULL,
    parameter_name text NOT NULL,
    source_type text NOT NULL,
    source_path text,
    static_value jsonb,
    binding_options jsonb NOT NULL DEFAULT '{}'::jsonb,
    is_active boolean NOT NULL DEFAULT TRUE,
    log_time timestamp without time zone NOT NULL DEFAULT CURRENT_TIMESTAMP,
    log_state text DEFAULT 'inserted',
    log_user text,
    log_ip text,
    CONSTRAINT pk_cartable_panel_function_parameter
        PRIMARY KEY (c_cartable_key, c_panel_key, parameter_name),
    CONSTRAINT fk_panel_function_parameter_panel
        FOREIGN KEY (c_cartable_key, c_panel_key)
        REFERENCES pulsar.t_cartable_panel (c_cartable_key, c_panel_key)
        ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT chk_panel_function_parameter_source
        CHECK (source_type IN (
            'SELECTED_RECORD',
            'PARENT_RECORD',
            'RUNTIME_CONTEXT',
            'PROFILE',
            'STATIC',
            'USER_INPUT'
        )),
    CONSTRAINT chk_panel_function_parameter_options_object
        CHECK (jsonb_typeof(binding_options) = 'object'),
    CONSTRAINT chk_panel_function_parameter_source_data
        CHECK (
            (source_type = 'STATIC' AND static_value IS NOT NULL)
            OR
            (source_type IN (
                'SELECTED_RECORD',
                'PARENT_RECORD',
                'RUNTIME_CONTEXT',
                'PROFILE'
            ) AND NULLIF(BTRIM(source_path), '') IS NOT NULL)
            OR
            (source_type = 'USER_INPUT')
        )
);

CREATE INDEX IF NOT EXISTS ix_panel_function_parameter_active
    ON pulsar.t_cartable_panel_function_parameter
       (c_cartable_key, c_panel_key, is_active);

COMMENT ON TABLE pulsar.t_cartable_panel_function_parameter IS
    'Deterministic parameter bindings for each Function Panel in a Cartable.';
COMMENT ON COLUMN pulsar.t_cartable_panel_function_parameter.source_type IS
    'Parameter source: selected record, parent record, runtime context, profile, static value, or user input.';
COMMENT ON COLUMN pulsar.t_cartable_panel_function_parameter.source_path IS
    'Explicit dot-separated path within the configured source; never executable code.';
COMMENT ON COLUMN pulsar.t_cartable_panel_function_parameter.static_value IS
    'JSON value used only by STATIC bindings.';
COMMENT ON COLUMN pulsar.t_cartable_panel_function_parameter.binding_options IS
    'Declarative input and binding options; must be a JSON object.';
