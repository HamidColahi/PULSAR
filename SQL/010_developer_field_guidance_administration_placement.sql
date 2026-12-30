-- ============================================================
-- PULSAR Field Guidance Designer placement
-- Keep the Designer exclusively in the dashboard Administration Workspace.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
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
        SELECT 1
        FROM pulsar.t_user
        WHERE c_user_id = v_actor
          AND c_user_active IS TRUE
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

-- Remove only the dedicated Field Guidance navigation action.
-- Keep the route and permission intact; the Administration Workspace card
-- remains the sole dashboard entry point.
DELETE FROM pulsar.t_navigation_item
WHERE c_action_key = 'DEVELOPER_FIELD_GUIDANCE'
  AND c_route_path = '/developer/field-guidance'
  AND c_permission_code = 'DEVELOPER.FIELD_GUIDANCE.MANAGE';

COMMIT;
