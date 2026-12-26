-- Add a shared, metadata-driven source-record selection requirement to Cartable Panels.
-- Existing panels remain selection-dependent by default.

ALTER TABLE pulsar.t_cartable_panel
    ADD COLUMN IF NOT EXISTS c_panel_requires_selection boolean NOT NULL DEFAULT TRUE;

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_requires_selection IS
    'Whether this Panel requires a selected source record before it can be opened; TRUE by default / آیا برای باز شدن پنل انتخاب رکورد مبدأ الزامی است؛ مقدار پیش‌فرض TRUE';
