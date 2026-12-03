-- Table: pulsar.dynamic_components

CREATE TABLE IF NOT EXISTS pulsar.dynamic_components
(
    component_name text COLLATE pg_catalog."default" NOT NULL,
    field_mode text COLLATE pg_catalog."default" NOT NULL,
    page_key text COLLATE pg_catalog."default" NOT NULL,
    CONSTRAINT dynamic_components_pkey1 PRIMARY KEY (page_key, component_name, field_mode),
    CONSTRAINT dynamic_components_pkey UNIQUE (component_name, page_key, field_mode),
    CONSTRAINT fk_component_ref_page FOREIGN KEY (page_key)
        REFERENCES pulsar.dynamic_page (page_key) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT fk_dynamic_components_component_base FOREIGN KEY (component_name)
        REFERENCES pulsar.components_base (component_name) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.dynamic_components
    OWNER to postgres;

COMMENT ON TABLE pulsar.dynamic_components
    IS 'Dynamic components assigned to pages / مؤلفه‌های پویا تخصیص‌یافته به صفحات';

COMMENT ON COLUMN pulsar.dynamic_components.component_name
    IS 'Name of the dynamic component / نام مؤلفه پویا';

COMMENT ON COLUMN pulsar.dynamic_components.field_mode
    IS 'Field mode defining the component usage context / حالت فیلد تعیین‌کننده نحوه استفاده از مؤلفه';

COMMENT ON COLUMN pulsar.dynamic_components.page_key
    IS 'Key of the dynamic page containing the component / کلید صفحه پویای دربرگیرنده مؤلفه';