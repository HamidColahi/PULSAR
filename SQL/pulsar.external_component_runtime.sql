-- External Web Component runtime metadata.
-- Only registered modules can be executed by the browser.

CREATE TABLE IF NOT EXISTS pulsar.external_component_registry
(
    component_key text PRIMARY KEY,
    tag_name text NOT NULL,
    module_url text NOT NULL,
    integrity text,
    c_state text NOT NULL DEFAULT 'inactive',
    c_description text,
    CONSTRAINT external_component_registry_tag_ck
        CHECK (tag_name ~ '^[a-z][a-z0-9]*(?:-[a-z0-9]+)+$'),
    CONSTRAINT external_component_registry_state_ck
        CHECK (c_state IN ('active', 'inactive')),
    CONSTRAINT external_component_registry_module_url_ck
        CHECK (
            module_url ~* '^https://'
            OR (
                module_url ~ '^/[^/]'
                AND module_url !~ '(^|/)[.][.]?(/|$)'
                AND module_url !~ '[?#]'
            )
        )
);

-- Replace the original HTTPS-only constraint on already provisioned databases.
ALTER TABLE pulsar.external_component_registry
    DROP CONSTRAINT IF EXISTS external_component_registry_https_ck;

ALTER TABLE pulsar.external_component_registry
    DROP CONSTRAINT IF EXISTS external_component_registry_module_url_ck;

ALTER TABLE pulsar.external_component_registry
    ADD CONSTRAINT external_component_registry_module_url_ck
    CHECK (
        module_url ~* '^https://'
        OR (
            module_url ~ '^/[^/]'
            AND module_url !~ '(^|/)[.][.]?(/|$)'
            AND module_url !~ '[?#]'
        )
    );

COMMENT ON TABLE pulsar.external_component_registry IS
    'Trusted registry of independently developed Web Component modules allowed in PULSAR runtime.';

COMMENT ON COLUMN pulsar.external_component_registry.module_url IS
    'Approved HTTPS or same-origin root-relative module URL; never supplied directly by page metadata.';

ALTER TABLE pulsar.dynamic_page
    ADD COLUMN IF NOT EXISTS c_external_components jsonb NOT NULL DEFAULT '[]'::jsonb;

ALTER TABLE pulsar.dynamic_page
    DROP CONSTRAINT IF EXISTS dynamic_page_external_components_array_ck;

ALTER TABLE pulsar.dynamic_page
    ADD CONSTRAINT dynamic_page_external_components_array_ck
    CHECK (jsonb_typeof(c_external_components) = 'array');

COMMENT ON COLUMN pulsar.dynamic_page.c_external_components IS
    'Ordered external Web Component placements for PAGE, PANEL, or DASHBOARD runtime slots. Each entry references a trusted component_key in external_component_registry.';

-- The authenticated workspace dashboard uses this metadata row as its configuration owner.
INSERT INTO pulsar.dynamic_page (page_key, page_type, page_level, "Page_desc")
VALUES ('dashboard_page', 'O', 'C', 'PULSAR Workspace Dashboard')
ON CONFLICT (page_key) DO NOTHING;


-- Register the metadata-driven placement manager as a permission-controlled page.
INSERT INTO pulsar.dynamic_page (page_key, page_type, page_level, "Page_desc")
VALUES (
    'page_external_component_manager',
    'O',
    'C',
    'External Web Component Placement Manager'
)
ON CONFLICT (page_key) DO NOTHING;

COMMENT ON COLUMN pulsar.dynamic_page.c_external_components IS
    'Ordered external Web Component placements for PAGE, PANEL, or DASHBOARD runtime slots. Managed through the External Component Manager page; each entry references a trusted active component_key.';
