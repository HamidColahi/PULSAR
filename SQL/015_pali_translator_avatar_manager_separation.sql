-- =============================================================
-- Pali Translator Avatar Manager Separation
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- =============================================================
-- Moves PULSAR_TRANSLATOR and its dedicated AI metadata from
-- Pali General (Avatar Manager 3) to the independent Translator
-- manager (Avatar Manager 6).
--
-- PULSAR_AVATAR remains under Avatar Manager 3.
-- The operation is safe to re-run and does not change model,
-- provider, prompts, policies, presentation, or runtime settings.
-- =============================================================

BEGIN;

DO $migration$
DECLARE
    v_general_manager_id bigint := 3;
    v_translator_manager_id bigint := 6;
    v_definition_id uuid;
    v_provider_id uuid;
    v_model_id uuid;
    v_operation_id uuid;
    v_context_id uuid;
    v_policy_id uuid;
    v_presentation_id uuid;
    v_manager_description text;
BEGIN
    SELECT c_avatar_manager_desc
      INTO v_manager_description
      FROM pulsar.t_avatar_manager
     WHERE c_avatar_manager_id = v_translator_manager_id;

    IF v_manager_description IS NULL THEN
        INSERT INTO pulsar.t_avatar_manager (
            c_avatar_manager_id,
            c_avatar_manager_desc
        )
        VALUES (
            v_translator_manager_id,
            'Pali Translator'
        );
    ELSIF lower(btrim(v_manager_description)) <> 'pali translator' THEN
        RAISE EXCEPTION
            'Avatar Manager ID 6 is already assigned to "%"; refusing to reassign it.',
            v_manager_description;
    END IF;

    SELECT c_ai_definition_id
      INTO v_definition_id
      FROM pulsar.t_ai_definition
     WHERE c_definition_code = 'PULSAR_TRANSLATOR';

    IF v_definition_id IS NULL THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATOR definition was not found.';
    END IF;

    SELECT c_ai_provider_id
      INTO v_provider_id
      FROM pulsar.t_ai_provider
     WHERE c_provider_code = 'PULSAR_TRANSLATOR_OLLAMA';

    IF v_provider_id IS NULL THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATOR_OLLAMA provider was not found.';
    END IF;

    SELECT c_ai_model_id
      INTO v_model_id
      FROM pulsar.t_ai_model
     WHERE c_ai_provider_id = v_provider_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id)
       AND c_model_code = 'qwen3:8b';

    IF v_model_id IS NULL THEN
        RAISE EXCEPTION 'The dedicated Pali Translator model was not found.';
    END IF;

    SELECT c_ai_operation_id
      INTO v_operation_id
      FROM pulsar.t_ai_operation
     WHERE c_ai_model_id = v_model_id
       AND c_operation_code = 'PALI_TRANSLATION_MAINTENANCE';

    IF v_operation_id IS NULL THEN
        RAISE EXCEPTION 'PALI_TRANSLATION_MAINTENANCE operation was not found.';
    END IF;

    SELECT c_ai_context_id
      INTO v_context_id
      FROM pulsar.t_ai_context
     WHERE c_context_code = 'PULSAR_TRANSLATION_SEMANTIC_CONTEXT';

    IF v_context_id IS NULL THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATION_SEMANTIC_CONTEXT was not found.';
    END IF;

    SELECT c_ai_policy_id
      INTO v_policy_id
      FROM pulsar.t_ai_policy
     WHERE c_policy_code = 'PULSAR_TRANSLATOR_POLICY';

    IF v_policy_id IS NULL THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATOR_POLICY was not found.';
    END IF;

    SELECT c_ai_presentation_id
      INTO v_presentation_id
      FROM pulsar.t_ai_presentation
     WHERE c_presentation_code = 'PULSAR_TRANSLATOR_SERVICE';

    IF v_presentation_id IS NULL THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATOR_SERVICE presentation was not found.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pulsar.t_ai_definition
        WHERE c_avatar_manager_id = v_translator_manager_id
          AND c_enabled IS TRUE
          AND upper(c_state) = 'ACTIVE'
          AND c_ai_definition_id <> v_definition_id
    ) THEN
        RAISE EXCEPTION
            'Avatar Manager 6 already has another active definition; resolve the manager assignment before migration.';
    END IF;

    -- Move the definition and all dedicated metadata ownership records.
    UPDATE pulsar.t_ai_definition
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_provider
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_provider_id = v_provider_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_model
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_model_id = v_model_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_operation
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_operation_id = v_operation_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_context
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_context_id = v_context_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_policy
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_policy_id = v_policy_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_presentation
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_presentation_id = v_presentation_id
       AND c_avatar_manager_id IN (v_general_manager_id, v_translator_manager_id);

    UPDATE pulsar.t_ai_definition_model
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id;

    UPDATE pulsar.t_ai_definition_operation
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id;

    UPDATE pulsar.t_ai_definition_context
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id;

    UPDATE pulsar.t_ai_definition_policy
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id;

    UPDATE pulsar.t_ai_definition_presentation
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id;

    UPDATE pulsar.t_ai_avatar_memory_policy
       SET c_avatar_manager_id = v_translator_manager_id
     WHERE c_ai_definition_id = v_definition_id;

    -- Keep the manager sequence aligned after assigning the explicit ID.
    PERFORM setval(
        pg_get_serial_sequence('pulsar.t_avatar_manager', 'c_avatar_manager_id'),
        GREATEST(
            v_translator_manager_id,
            (SELECT COALESCE(MAX(c_avatar_manager_id), 1)
               FROM pulsar.t_avatar_manager)
        ),
        TRUE
    );

    IF EXISTS (
        SELECT 1
        FROM pulsar.t_ai_definition
        WHERE c_definition_code = 'PULSAR_TRANSLATOR'
          AND c_avatar_manager_id <> v_translator_manager_id
    ) THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATOR manager ownership verification failed.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM pulsar.t_ai_definition
        WHERE c_avatar_manager_id = v_general_manager_id
          AND c_definition_code = 'PULSAR_TRANSLATOR'
    ) THEN
        RAISE EXCEPTION 'PULSAR_TRANSLATOR is still assigned to Avatar Manager 3.';
    END IF;
END;
$migration$;

COMMIT;

-- Post-migration verification: each manager must resolve one active definition.
SELECT
    am.c_avatar_manager_id,
    am.c_avatar_manager_desc,
    d.c_definition_code,
    d.c_title,
    d.c_enabled,
    d.c_state
FROM pulsar.t_avatar_manager am
LEFT JOIN pulsar.t_ai_definition d
  ON d.c_avatar_manager_id = am.c_avatar_manager_id
 AND d.c_enabled IS TRUE
 AND upper(d.c_state) = 'ACTIVE'
WHERE am.c_avatar_manager_id IN (3, 6)
ORDER BY am.c_avatar_manager_id, d.c_definition_code;

-- Verify Translator ownership across all dedicated metadata.
SELECT
    d.c_definition_code,
    d.c_avatar_manager_id AS definition_manager_id,
    p.c_avatar_manager_id AS provider_manager_id,
    m.c_avatar_manager_id AS model_manager_id,
    o.c_avatar_manager_id AS operation_manager_id,
    c.c_avatar_manager_id AS context_manager_id,
    po.c_avatar_manager_id AS policy_manager_id,
    pr.c_avatar_manager_id AS presentation_manager_id,
    mp.c_avatar_manager_id AS memory_policy_manager_id
FROM pulsar.t_ai_definition d
JOIN pulsar.t_ai_provider p
  ON p.c_provider_code = 'PULSAR_TRANSLATOR_OLLAMA'
JOIN pulsar.t_ai_model m
  ON m.c_ai_provider_id = p.c_ai_provider_id
 AND m.c_model_code = 'qwen3:8b'
JOIN pulsar.t_ai_operation o
  ON o.c_ai_model_id = m.c_ai_model_id
 AND o.c_operation_code = 'PALI_TRANSLATION_MAINTENANCE'
JOIN pulsar.t_ai_context c
  ON c.c_context_code = 'PULSAR_TRANSLATION_SEMANTIC_CONTEXT'
JOIN pulsar.t_ai_policy po
  ON po.c_policy_code = 'PULSAR_TRANSLATOR_POLICY'
JOIN pulsar.t_ai_presentation pr
  ON pr.c_presentation_code = 'PULSAR_TRANSLATOR_SERVICE'
JOIN pulsar.t_ai_avatar_memory_policy mp
  ON mp.c_ai_definition_id = d.c_ai_definition_id
WHERE d.c_definition_code = 'PULSAR_TRANSLATOR';
