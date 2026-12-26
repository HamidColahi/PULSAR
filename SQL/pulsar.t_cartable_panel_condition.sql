-- ============================================================
-- Migration: Cartable Panel selected-record activation condition
-- ============================================================

ALTER TABLE pulsar.t_cartable_panel
    ADD COLUMN IF NOT EXISTS c_panel_condition text;

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_condition IS
    'Optional SQL-like, safely parsed condition evaluated against the selected Grid record to enable this Panel; NULL means always enabled / شرط اختیاری و امن برای فعال‌سازی پنل بر اساس رکورد انتخاب‌شده؛ مقدار NULL یعنی همیشه فعال';
