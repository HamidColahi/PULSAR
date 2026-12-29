-- ===============================================
-- File: SQL/grid_shared_layout.sql
-- Description: Shared Grid layouts with enforced and default policies
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

BEGIN;

DO $audit_context$
DECLARE
    v_actor UUID;
    v_ip TEXT;
BEGIN
    v_actor := NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID;
    v_ip := NULLIF(current_setting('pulsar.log_ip', TRUE), '');
    IF v_actor IS NULL OR NOT EXISTS (
        SELECT 1 FROM pulsar.t_user
        WHERE c_user_id = v_actor AND c_user_active IS TRUE
    ) THEN
        RAISE EXCEPTION 'Set pulsar.log_user to an active PULSAR user UUID before applying this migration.';
    END IF;
    IF v_ip IS NULL THEN
        RAISE EXCEPTION 'Set pulsar.log_ip to the deployment client IP before applying this migration.';
    END IF;
    PERFORM v_ip::INET;
END;
$audit_context$;

CREATE TABLE IF NOT EXISTS pulsar.t_grid_shared_layout
(
    page_key TEXT NOT NULL REFERENCES pulsar.dynamic_page(page_key) ON UPDATE CASCADE ON DELETE CASCADE,
    component_name TEXT NOT NULL,
    field_mode TEXT NOT NULL DEFAULT 'list',
    layout JSONB NOT NULL DEFAULT '{}'::JSONB,
    layout_policy TEXT NOT NULL DEFAULT 'DEFAULT',
    updated_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON UPDATE CASCADE ON DELETE SET NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT t_grid_shared_layout_pkey PRIMARY KEY (page_key, component_name, field_mode),
    CONSTRAINT t_grid_shared_layout_component_ck CHECK (NULLIF(BTRIM(component_name), '') IS NOT NULL),
    CONSTRAINT t_grid_shared_layout_mode_ck CHECK (NULLIF(BTRIM(field_mode), '') IS NOT NULL),
    CONSTRAINT t_grid_shared_layout_object_ck CHECK (JSONB_TYPEOF(layout) = 'object'),
    CONSTRAINT t_grid_shared_layout_policy_ck CHECK (layout_policy IN ('ENFORCED', 'DEFAULT'))
);

COMMENT ON TABLE pulsar.t_grid_shared_layout IS
    'Administrator/developer-managed Grid layouts shared by component and field mode; personal preferences are retained independently.';
COMMENT ON COLUMN pulsar.t_grid_shared_layout.layout_policy IS
    'ENFORCED overrides personal layouts; DEFAULT is a fallback when a user has no personal layout.';

INSERT INTO pulsar.t_permission (permission_code, permission_title, permission_desc, permission_desc_fa, is_active, created_by, created_at)
VALUES ('GRID.PERSONALIZATION.MANAGE_SHARED', 'Manage shared Grid layouts',
        'Allows authorized administrators and developers to publish shared Grid layouts with enforced or default policy.',
        'امکان انتشار چیدمان مشترک گرید با سیاست اجباری یا پیش‌فرض برای مدیران و توسعه‌دهندگان مجاز.',
        TRUE, NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID, CURRENT_TIMESTAMP)
ON CONFLICT (permission_code) DO UPDATE SET
    permission_title = EXCLUDED.permission_title, permission_desc = EXCLUDED.permission_desc,
    permission_desc_fa = EXCLUDED.permission_desc_fa, is_active = TRUE, updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP;

INSERT INTO pulsar.translation_dictionary (item_code, language_code, translated_text)
VALUES
('pulsar.grid.sharedLayout', 'en', 'Shared Grid settings'),
('pulsar.grid.sharedLayout', 'fa', 'تنظیمات مشترک گرید'),
('pulsar.grid.sharedLayoutSave', 'en', 'Publish shared layout'),
('pulsar.grid.sharedLayoutSave', 'fa', 'انتشار چیدمان مشترک'),
('pulsar.grid.sharedLayoutPolicy', 'en', 'Shared layout policy'),
('pulsar.grid.sharedLayoutPolicy', 'fa', 'سیاست چیدمان مشترک'),
('pulsar.grid.sharedLayoutEnforced', 'en', 'Enforced for everyone'),
('pulsar.grid.sharedLayoutEnforced', 'fa', 'اجباری برای همه'),
('pulsar.grid.sharedLayoutDefault', 'en', 'Default for everyone'),
('pulsar.grid.sharedLayoutDefault', 'fa', 'پیش‌فرض برای همه'),
('pulsar.grid.sharedLayoutReset', 'en', 'Remove shared layout'),
('pulsar.grid.sharedLayoutReset', 'fa', 'حذف چیدمان مشترک'),
('pulsar.grid.sharedLayoutActive', 'en', 'Shared layout is active for this user'),
('pulsar.grid.sharedLayoutActive', 'fa', 'چیدمان مشترک برای این کاربر فعال است'),
('pulsar.grid.sharedLayoutFallback', 'en', 'Personal layout takes precedence'),
('pulsar.grid.sharedLayoutFallback', 'fa', 'چیدمان شخصی اولویت دارد')
ON CONFLICT (item_code, language_code) DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
