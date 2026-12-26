-- Enable standalone metadata-driven Forms as Cartable Panel targets.
-- FORM panel keys identify registered DataWindow Form component names,
-- not dynamic_page records. Visibility inherits the host Cartable page grant.

ALTER TABLE pulsar.t_cartable_panel
    DROP CONSTRAINT IF EXISTS fk_panel_key_ref_page_key;

ALTER TABLE pulsar.t_cartable_panel
    DROP CONSTRAINT IF EXISTS t_cartable_panel_type_check;

ALTER TABLE pulsar.t_cartable_panel
    ADD CONSTRAINT t_cartable_panel_type_check
    CHECK (c_panel_type = ANY (ARRAY['PAGE'::text, 'FORM'::text, 'FUNCTION'::text]));

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_type IS
    'Panel target type: PAGE, FORM, or FUNCTION / نوع مقصد پنل: صفحه، فرم یا تابع';

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_key IS
    'PAGE: dynamic page key; FORM: registered Form component name; FUNCTION: registered function name / کلید صفحه، نام کامپاننت فرم یا نام تابع بر اساس نوع پنل';
