-- Table: pulsar.components_config

CREATE TABLE IF NOT EXISTS pulsar.components_config
(
    component_name text COLLATE pg_catalog."default" NOT NULL,
    field_name text COLLATE pg_catalog."default" NOT NULL,
    field_mode text COLLATE pg_catalog."default" NOT NULL,
    search_mode text COLLATE pg_catalog."default",
    visible_in_form boolean DEFAULT true,
    visible_in_grid boolean DEFAULT true,
    visible_in_search boolean DEFAULT true,
    is_readonly boolean DEFAULT false,
    field_edit_policy text NOT NULL DEFAULT 'DEFAULT',
    default_value_source text NOT NULL DEFAULT 'NONE',
    grid_editable boolean NOT NULL DEFAULT false,
    default_value text COLLATE pg_catalog."default",
    label_color text COLLATE pg_catalog."default",
    control_type text COLLATE pg_catalog."default",
    ordering_index integer,
    null_able boolean DEFAULT true,
    accepted_mime_types text[] COLLATE pg_catalog."default",
    max_file_size_bytes bigint,
    field_sort smallint NOT NULL DEFAULT 0,
    field_sort_order integer,
    aggregate_enabled boolean NOT NULL DEFAULT false,
    grid_width_px integer,
    grid_min_width_px integer,
    grid_max_width_px integer,
    CONSTRAINT components_properties_pkey PRIMARY KEY (component_name, field_name, field_mode),
    CONSTRAINT fk_components_config_component_base FOREIGN KEY (component_name)
        REFERENCES pulsar.components_base (component_name) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION,
    CONSTRAINT chk_components_config_field_mode CHECK (field_mode = ANY (ARRAY['list'::text, 'view'::text, 'insert'::text, 'update'::text, 'delete'::text])),
    CONSTRAINT ck_components_config_file_size_positive CHECK (max_file_size_bytes IS NULL OR max_file_size_bytes > 0),
    CONSTRAINT ck_components_config_field_edit_policy CHECK (field_edit_policy = ANY (ARRAY['DEFAULT'::text, 'FORCE_READONLY'::text, 'FORCE_EDITABLE'::text])),
    CONSTRAINT ck_components_config_default_value_source CHECK (default_value_source = ANY (ARRAY['NONE'::text, 'GRID'::text, 'SYSTEM'::text, 'CONSTANT'::text])),
    CONSTRAINT ck_components_config_constant_default_required CHECK (default_value_source <> 'CONSTANT' OR default_value IS NOT NULL),
    CONSTRAINT components_config_field_sort_check CHECK (field_sort = ANY (ARRAY[0, 1, 2, 3])),
    CONSTRAINT components_config_field_sort_order_check CHECK ((field_sort = ANY (ARRAY[0, 1])) AND field_sort_order IS NULL OR (field_sort = ANY (ARRAY[2, 3])) AND field_sort_order > 0),
    CONSTRAINT components_config_grid_max_width_positive CHECK (grid_max_width_px IS NULL OR grid_max_width_px <= 2000),
    CONSTRAINT components_config_grid_min_width_positive CHECK (grid_min_width_px IS NULL OR grid_min_width_px >= 48),
    CONSTRAINT components_config_grid_width_bounds CHECK (grid_min_width_px IS NULL OR grid_max_width_px IS NULL OR grid_min_width_px <= grid_max_width_px),
    CONSTRAINT components_config_grid_width_positive CHECK (grid_width_px IS NULL OR grid_width_px >= 48)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.components_config
    OWNER to postgres;

COMMENT ON TABLE pulsar.components_config
    IS 'Dynamic component field configuration / تنظیمات فیلدهای مؤلفه‌های پویا';

COMMENT ON COLUMN pulsar.components_config.component_name
    IS 'Name of the component to which the field belongs / نام مؤلفه‌ای که فیلد به آن تعلق دارد';

COMMENT ON COLUMN pulsar.components_config.field_name
    IS 'Name of the configured field / نام فیلد مورد تنظیم';

COMMENT ON COLUMN pulsar.components_config.field_mode
    IS 'Field mode defining the usage context of the field / حالت فیلد تعیین‌کننده زمینه استفاده از فیلد';

COMMENT ON COLUMN pulsar.components_config.search_mode
    IS 'Search behavior or mode of the field / نحوه یا حالت جستجوی فیلد';

COMMENT ON COLUMN pulsar.components_config.visible_in_form
    IS 'Determines whether the field is visible in the form / تعیین می‌کند که فیلد در فرم نمایش داده شود';

COMMENT ON COLUMN pulsar.components_config.visible_in_grid
    IS 'Determines whether the field is visible in the grid / تعیین می‌کند که فیلد در Grid نمایش داده شود';

COMMENT ON COLUMN pulsar.components_config.visible_in_search
    IS 'Determines whether the field is visible in the search interface / تعیین می‌کند که فیلد در رابط جستجو نمایش داده شود';

COMMENT ON COLUMN pulsar.components_config.is_readonly
    IS 'Determines whether the field is read-only / تعیین می‌کند که فیلد فقط خواندنی باشد';

COMMENT ON COLUMN pulsar.components_config.field_edit_policy
    IS 'Field edit policy: DEFAULT, FORCE_READONLY, or FORCE_EDITABLE. Grid-scope protection has higher precedence';

COMMENT ON COLUMN pulsar.components_config.default_value_source
    IS 'Field initialization source: NONE, GRID, SYSTEM, or CONSTANT';

COMMENT ON COLUMN pulsar.components_config.grid_editable
    IS 'Allows direct editing of this field in the Grid when page UPDATE access is granted / امکان ویرایش مستقیم فیلد در گرید در صورت داشتن مجوز UPDATE صفحه';

COMMENT ON COLUMN pulsar.components_config.default_value
    IS 'Default value assigned to the field / مقدار پیش‌فرض اختصاص‌یافته به فیلد';

COMMENT ON COLUMN pulsar.components_config.label_color
    IS 'Display color of the field label / رنگ نمایشی برچسب فیلد';

COMMENT ON COLUMN pulsar.components_config.control_type
    IS 'UI control type used to render the field / نوع کنترل رابط کاربری برای نمایش فیلد';

COMMENT ON COLUMN pulsar.components_config.ordering_index
    IS 'Display order of the field within the component / ترتیب نمایش فیلد در مؤلفه';

COMMENT ON COLUMN pulsar.components_config.null_able
    IS 'Determines whether the field can contain a null value / تعیین می‌کند که فیلد می‌تواند مقدار NULL داشته باشد';

COMMENT ON COLUMN pulsar.components_config.accepted_mime_types
    IS 'Allowed MIME types or filename extensions for metadata-defined file controls.';

COMMENT ON COLUMN pulsar.components_config.max_file_size_bytes
    IS 'Maximum accepted upload size in bytes for a metadata-defined file control.';

COMMENT ON COLUMN pulsar.components_config.field_sort
    IS '0=Disabled, 1=User-controlled, 2=Forced DESC, 3=Forced ASC';

COMMENT ON COLUMN pulsar.components_config.field_sort_order
    IS 'Supervisor-defined priority for forced sorting; NULL for disabled and user-controlled fields';
-- Index: components_config_forced_sort_order_uidx

-- DROP INDEX IF EXISTS pulsar.components_config_forced_sort_order_uidx;

CREATE UNIQUE INDEX IF NOT EXISTS components_config_forced_sort_order_uidx
    ON pulsar.components_config USING btree
    (component_name COLLATE pg_catalog."default" ASC NULLS LAST, field_mode COLLATE pg_catalog."default" ASC NULLS LAST, field_sort_order ASC NULLS LAST)
    TABLESPACE pg_default
    WHERE field_sort = ANY (ARRAY[2, 3]);

-- Trigger: trg_validate_components_config

-- DROP TRIGGER IF EXISTS trg_validate_components_config ON pulsar.components_config;

CREATE OR REPLACE TRIGGER trg_validate_components_config
    BEFORE INSERT OR UPDATE 
    ON pulsar.components_config
    FOR EACH ROW
    EXECUTE FUNCTION pulsar.trg_validate_components_config();