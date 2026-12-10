-- Register and place the independent PULSAR Hello Card smoke test.
-- Re-runnable: replaces only this component's existing Dashboard placement.

BEGIN;

INSERT INTO pulsar.external_component_registry
    (component_key, tag_name, module_url, integrity, c_state, c_description)
VALUES
    (
        'PULSAR_HELLO_CARD',
        'pulsar-hello-card',
        '/external-components/pulsar-hello-card.js',
        'sha384-E7DQjkBuZtAIoJ/NHEIj9X1kELNGKxryGEAITerI0AwtTEV0a0no+PPWYD5nlX8D',
        'active',
        'Independent Web Component runtime smoke test'
    )
ON CONFLICT (component_key) DO UPDATE
SET
    tag_name = EXCLUDED.tag_name,
    module_url = EXCLUDED.module_url,
    integrity = EXCLUDED.integrity,
    c_state = EXCLUDED.c_state,
    c_description = EXCLUDED.c_description;

UPDATE pulsar.dynamic_page AS page
SET c_external_components =
    COALESCE(
        (
            SELECT jsonb_agg(item)
            FROM jsonb_array_elements(
                COALESCE(page.c_external_components, '[]'::jsonb)
            ) AS existing(item)
            WHERE item ->> 'component_key' IS DISTINCT FROM 'PULSAR_HELLO_CARD'
        ),
        '[]'::jsonb
    )
    ||
    jsonb_build_array(
        jsonb_build_object(
            'component_key', 'PULSAR_HELLO_CARD',
            'placement', 'DASHBOARD',
            'slot', 'hello-card-smoke-test',
            'ordering_index', 5,
            'enabled', true,
            'properties', jsonb_build_object(
                'title', 'PULSAR External Component Runtime',
                'message', 'This card is an independently developed Custom Element. It is loaded through the metadata registry and protected by Subresource Integrity.'
            ),
            'events', jsonb_build_array('pulsar-action'),
            'min_height', '180px'
        )
    )
WHERE page.page_key = 'dashboard_page';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.dynamic_page
        WHERE page_key = 'dashboard_page'
    ) THEN
        RAISE EXCEPTION 'dashboard_page metadata row does not exist';
    END IF;
END;
$$;

COMMIT;
