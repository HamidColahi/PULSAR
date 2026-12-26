-- ============================================================
-- File: SQL/template_component_demo.sql
-- Description: Register the copyable Template Component Developer Example
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

-- The demo is a dedicated coded page, not an External Web Component.
INSERT INTO pulsar.dynamic_page
    (page_key, page_type, page_level, "Page_desc")
VALUES
    ('page_template_component_demo', 'S', 'C',
     'Developer reference: copyable Panel-launched coded component')
ON CONFLICT (page_key) DO UPDATE
SET page_type = EXCLUDED.page_type,
    page_level = EXCLUDED.page_level,
    "Page_desc" = EXCLUDED."Page_desc";

ALTER TABLE pulsar.t_cartable_panel
    ADD COLUMN IF NOT EXISTS c_panel_route_path VARCHAR(500),
    ADD COLUMN IF NOT EXISTS c_panel_parameters JSONB NOT NULL DEFAULT '{}'::jsonb;

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_route_path IS
    'Dedicated frontend route opened by this Panel / مسیر صفحه اختصاصی که این پنل باز می‌کند';
COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_parameters IS
    'JSONB launch parameters supplied to the dedicated page / پارامترهای JSON زمان اجرای صفحه اختصاصی';

-- The demo entry is intentionally attached only to the Colony Project Grid.
-- If this page key is absent in an installation, no Panel row is inserted.
INSERT INTO pulsar.t_cartable_panel
    (c_cartable_key, c_panel_key, c_panel_state, c_panel_acc_level,
     c_panel_type, c_panel_route_path, c_panel_parameters)
SELECT
    source_page.page_key,
    'page_template_component_demo',
    'active',
    'readonly',
    'PAGE',
    '/template/component-demo',
    jsonb_build_object(
        'demo_name', 'Template Component Developer Example',
        'message', 'Parameters arrive from Context Panel metadata.',
        'display_mode', 'diagnostic'
    )
FROM pulsar.dynamic_page AS source_page
WHERE source_page.page_key = 'page_t_cln_project_grid'
ON CONFLICT (c_cartable_key, c_panel_key) DO UPDATE
SET c_panel_state = EXCLUDED.c_panel_state,
    c_panel_acc_level = EXCLUDED.c_panel_acc_level,
    c_panel_type = EXCLUDED.c_panel_type,
    c_panel_route_path = EXCLUDED.c_panel_route_path,
    c_panel_parameters = EXCLUDED.c_panel_parameters,
    log_time = CURRENT_TIMESTAMP,
    log_state = 'updated';

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('page_template_component_demo', 'en', 'Template Component Test'),
    ('page_template_component_demo', 'fa', 'آزمایش کامپاننت Template'),
    ('page_template_component_demo.description', 'en', 'Copyable developer reference for Panel-launched coded pages.'),
    ('page_template_component_demo.description', 'fa', 'نمونه مرجع و آموزشی برای ساخت صفحات اختصاصی قابل اجرا از پنل.')
ON CONFLICT (item_code, language_code) DO UPDATE
SET translated_text = EXCLUDED.translated_text;

COMMIT;

-- Grant c_page_view for page_template_component_demo through the existing
-- Page Access Management workflow. This migration intentionally does not
-- grant access to every user or copy permissions from the source Grid.
SELECT
    dp.page_key,
    dp.page_type,
    dp."Page_desc",
    cp.c_cartable_key,
    cp.c_panel_key,
    cp.c_panel_route_path,
    cp.c_panel_parameters
FROM pulsar.dynamic_page AS dp
LEFT JOIN pulsar.t_cartable_panel AS cp
    ON cp.c_panel_key = dp.page_key
WHERE dp.page_key = 'page_template_component_demo';
