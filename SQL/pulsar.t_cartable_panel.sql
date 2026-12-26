-- Table: pulsar.t_cartable_panel

CREATE TABLE IF NOT EXISTS pulsar.t_cartable_panel
(
    c_cartable_key text COLLATE pg_catalog."default" NOT NULL,
    c_panel_key text COLLATE pg_catalog."default" NOT NULL,
    c_panel_state text COLLATE pg_catalog."default" NOT NULL DEFAULT 'active'::text,
    c_panel_acc_level text COLLATE pg_catalog."default" NOT NULL DEFAULT 'readonly'::text,
    log_time timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    log_state text COLLATE pg_catalog."default" DEFAULT 'inserted'::text,
    log_user text COLLATE pg_catalog."default",
    log_ip text COLLATE pg_catalog."default",
    c_panel_type text COLLATE pg_catalog."default" NOT NULL DEFAULT 'PAGE'::text,
    c_panel_condition text COLLATE pg_catalog."default",
    c_panel_requires_selection boolean NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_t_cartable_panel PRIMARY KEY (c_cartable_key, c_panel_key),
    CONSTRAINT fk_cartable_key_ref_dynamic_page FOREIGN KEY (c_cartable_key)
        REFERENCES pulsar.dynamic_page (page_key) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT t_cartable_panel_state_check CHECK (c_panel_state = ANY (ARRAY['active'::text, 'inactive'::text])),
    CONSTRAINT t_cartable_panel_type_check CHECK (c_panel_type = ANY (ARRAY['PAGE'::text, 'FORM'::text, 'FUNCTION'::text]))
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_cartable_panel
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_cartable_panel
    IS 'Cartable panel access configuration / تنظیمات دسترسی پنل‌های کارتابل';

COMMENT ON COLUMN pulsar.t_cartable_panel.c_cartable_key
    IS 'Unique key identifying the cartable / کلید یکتای شناسایی کارتابل';

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_key
    IS 'Unique key identifying the panel / کلید یکتای شناسایی پنل';

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_state
    IS 'Access configuration state: active or inactive / وضعیت تنظیمات دسترسی: فعال یا غیرفعال';

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_acc_level
    IS 'Access level granted to the panel within the cartable / سطح دسترسی اعطاشده به پنل در کارتابل';

COMMENT ON COLUMN pulsar.t_cartable_panel.log_time
    IS 'Timestamp of the latest configuration change / زمان آخرین تغییر تنظیمات';

COMMENT ON COLUMN pulsar.t_cartable_panel.log_state
    IS 'State of the latest logged change / وضعیت آخرین تغییر ثبت‌شده';

COMMENT ON COLUMN pulsar.t_cartable_panel.log_user
    IS 'User responsible for the latest configuration change / کاربر مسئول آخرین تغییر تنظیمات';

COMMENT ON COLUMN pulsar.t_cartable_panel.log_ip
    IS 'IP address from which the latest change was made / نشانی IP مبدأ آخرین تغییر';
COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_condition
    IS 'Optional SQL-like, safely parsed condition evaluated against the selected Grid record to enable this Panel; NULL means always enabled / شرط اختیاری و امن برای فعال‌سازی پنل بر اساس رکورد انتخاب‌شده؛ مقدار NULL یعنی همیشه فعال';

COMMENT ON COLUMN pulsar.t_cartable_panel.c_panel_requires_selection
    IS 'Whether this Panel requires a selected source record before it can be opened; TRUE by default / آیا برای باز شدن پنل انتخاب رکورد مبدأ الزامی است؛ مقدار پیش‌فرض TRUE';
