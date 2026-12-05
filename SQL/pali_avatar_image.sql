-- Configure the metadata-driven portrait for Pali Analyst.
-- Place the supplied image at frontend/public/avatars/pali.webp before building the frontend.

DO $$
DECLARE
    v_updated_count integer;
BEGIN
    UPDATE pulsar.t_ai_presentation p
    SET
        c_definition = jsonb_set(
            p.c_definition,
            '{visual}',
            COALESCE(p.c_definition->'visual', '{}'::jsonb)
                || jsonb_build_object('image_url', '/avatars/pali.webp'),
            true
        ),
        c_updated_at = CURRENT_TIMESTAMP
    FROM pulsar.t_ai_definition_presentation dp
    JOIN pulsar.t_ai_definition d
      ON d.c_ai_definition_id = dp.c_ai_definition_id
    WHERE dp.c_ai_presentation_id = p.c_ai_presentation_id
      AND dp.c_is_default = TRUE
      AND upper(dp.c_state) = 'ACTIVE'
      AND d.c_definition_code = 'PULSAR_ANALYST'
      AND d.c_avatar_manager_id = 5
      AND upper(d.c_state) = 'ACTIVE';

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count <> 1 THEN
        RAISE EXCEPTION
            'Expected exactly one active default presentation for PULSAR_ANALYST; updated % rows.',
            v_updated_count;
    END IF;
END;
$$;
