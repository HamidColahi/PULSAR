-- ============================================================
-- PULSAR Language & Content Dictionary Management
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Apply after the existing permission and Administration workspace migrations.
-- ============================================================

BEGIN;

DO $audit_context$
DECLARE
    v_actor_text TEXT;
    v_actor UUID;
    v_ip_text TEXT;
BEGIN
    v_actor_text := NULLIF(current_setting('pulsar.log_user', TRUE), '');
    IF v_actor_text IS NULL THEN
        RAISE EXCEPTION 'Set pulsar.log_user to an active PULSAR user UUID before applying this migration.';
    END IF;
    v_actor := v_actor_text::UUID;
    IF NOT EXISTS (
        SELECT 1 FROM pulsar.t_user
        WHERE c_user_id = v_actor AND c_user_active IS TRUE
    ) THEN
        RAISE EXCEPTION 'The migration audit actor does not exist or is inactive.';
    END IF;
    v_ip_text := NULLIF(current_setting('pulsar.log_ip', TRUE), '');
    IF v_ip_text IS NULL THEN
        RAISE EXCEPTION 'Set pulsar.log_ip to the deployment client IP before applying this migration.';
    END IF;
    PERFORM v_ip_text::INET;
    PERFORM set_config('pulsar.log_user', v_actor::TEXT, TRUE);
    PERFORM set_config('pulsar.log_ip', v_ip_text, TRUE);
END;
$audit_context$;

INSERT INTO pulsar.t_permission
(
    permission_code, permission_title, permission_desc, permission_desc_fa,
    permission_icon, is_active, created_by, created_at
)
VALUES
(
    'TRANSLATION.DICTIONARY.MANAGE',
    'Manage Language and Content Dictionary',
    'Create, update, search, and delete localized dictionary entries and their semantic metadata.',
    'جست‌وجو، ایجاد، ویرایش و حذف محتوای چندزبانه و فراداده معنایی دیکشنری.',
    'languages', TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP
)
ON CONFLICT (permission_code)
DO UPDATE SET
    permission_title = EXCLUDED.permission_title,
    permission_desc = EXCLUDED.permission_desc,
    permission_desc_fa = EXCLUDED.permission_desc_fa,
    permission_icon = EXCLUDED.permission_icon,
    is_active = TRUE,
    updated_by = NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    updated_at = CURRENT_TIMESTAMP;

INSERT INTO pulsar.t_permit_usracc
(
    c_user_id, permission_id, valid_from, valid_until, is_active,
    granted_by, granted_at, grant_reason, page_key, global_confirmed
)
SELECT DISTINCT
    source_grant.c_user_id, capability.permission_id,
    CURRENT_TIMESTAMP, NULL, TRUE,
    NULLIF(current_setting('pulsar.log_user', TRUE), '')::UUID,
    CURRENT_TIMESTAMP,
    'Dictionary management capability assigned to an effective confirmed GLOBAL security permission administrator.',
    NULL, TRUE
FROM pulsar.t_permit_usracc source_grant
JOIN pulsar.t_permission source_permission
  ON source_permission.permission_id = source_grant.permission_id
JOIN pulsar.t_permission capability
  ON capability.permission_code = 'TRANSLATION.DICTIONARY.MANAGE'
WHERE source_permission.permission_code = 'SECURITY.PERMISSION.GRANT'
  AND source_permission.is_active IS TRUE
  AND source_grant.is_active IS TRUE
  AND source_grant.valid_from <= CURRENT_TIMESTAMP
  AND (source_grant.valid_until IS NULL OR CURRENT_TIMESTAMP < source_grant.valid_until)
  AND source_grant.page_key IS NULL
  AND source_grant.global_confirmed IS TRUE
  AND NOT EXISTS (
      SELECT 1 FROM pulsar.t_permit_usracc existing
      WHERE existing.c_user_id = source_grant.c_user_id
        AND existing.permission_id = capability.permission_id
        AND existing.page_key IS NULL
        AND existing.global_confirmed IS TRUE
        AND existing.is_active IS TRUE
  );

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('administration.dictionary', 'en', 'Language & Content Dictionary'),
    ('administration.dictionary', 'fa', 'مدیریت دیکشنری زبان و محتوا'),
    ('administration.dictionaryCapability', 'en', 'Manage contextual multilingual content and translations.'),
    ('administration.dictionaryCapability', 'fa', 'مدیریت محتوای چندزبانه و ترجمه‌ها بر اساس مفهوم و کاربرد.')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
