-- Table: pulsar.t_function_usracc

CREATE TABLE IF NOT EXISTS pulsar.t_function_usracc
(
    c_user_id uuid NOT NULL,
    function_name text COLLATE pg_catalog."default" NOT NULL,
    c_func_state text COLLATE pg_catalog."default" NOT NULL DEFAULT 'active'::text,
    c_func_acc_start timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    c_func_acc_end timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    log_time timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    log_state text COLLATE pg_catalog."default" DEFAULT 'inserted'::text,
    log_user text COLLATE pg_catalog."default",
    log_ip text COLLATE pg_catalog."default",
    c_func_renderer boolean NOT NULL DEFAULT true,
    CONSTRAINT pk_t1415_usracc PRIMARY KEY (c_user_id, function_name),
    CONSTRAINT fk_function_name_ref_func FOREIGN KEY (function_name)
        REFERENCES pulsar.t_function_definition (function_name) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE NO ACTION
        NOT VALID,
    CONSTRAINT fk_t1415_usracc_user FOREIGN KEY (c_user_id)
        REFERENCES pulsar.t_user (c_user_id) MATCH SIMPLE
        ON UPDATE NO ACTION
        ON DELETE CASCADE,
    CONSTRAINT t1415_usracc_c1415_state_check CHECK (c_func_state = ANY (ARRAY['active'::text, 'inactive'::text]))
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.t_function_usracc
    OWNER to postgres;

COMMENT ON TABLE pulsar.t_function_usracc
    IS 'User Function Access / دسترسی کاربر به فانکشن';

COMMENT ON COLUMN pulsar.t_function_usracc.c_user_id
    IS 'User ID / شناسه کاربر';

COMMENT ON COLUMN pulsar.t_function_usracc.function_name
    IS 'Page Key / کلید فانکشن';

COMMENT ON COLUMN pulsar.t_function_usracc.c_func_state
    IS 'Access State / وضعیت دسترسی';

COMMENT ON COLUMN pulsar.t_function_usracc.c_func_acc_start
    IS 'Access Start Time / زمان شروع دسترسی';

COMMENT ON COLUMN pulsar.t_function_usracc.c_func_acc_end
    IS 'Access End Time / زمان پایان دسترسی';

COMMENT ON COLUMN pulsar.t_function_usracc.log_time
    IS 'Log Time / زمان ثبت';

COMMENT ON COLUMN pulsar.t_function_usracc.log_state
    IS 'Log State / وضعیت ثبت';

COMMENT ON COLUMN pulsar.t_function_usracc.log_user
    IS 'Log User / کاربر ثبت کننده';

COMMENT ON COLUMN pulsar.t_function_usracc.log_ip
    IS 'Log IP / آدرس IP ثبت کننده';

COMMENT ON COLUMN pulsar.t_function_usracc.c_func_renderer
    IS 'Renderer Permission / مجوز استفاده از Renderer';