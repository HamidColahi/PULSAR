-- =============================================================
-- Pali Translator low-resource Ollama runtime profile
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- =============================================================
-- Reduce inference thread count, context memory and output ceiling.
-- Preserve unrelated operation metadata and the existing model/provider.
BEGIN;

UPDATE pulsar.t_ai_operation AS operation
SET c_parameters =
    jsonb_set(
      jsonb_set(
        jsonb_set(
          jsonb_set(
            jsonb_set(
              jsonb_set(
                jsonb_set(
                  jsonb_set(
                    COALESCE(operation.c_parameters, '{}'::jsonb),
                    '{runtime_limits,num_ctx}', '4096'::jsonb, true
                  ),
                  '{runtime_limits,num_thread}', '2'::jsonb, true
                ),
                '{runtime_limits,num_predict}', '2048'::jsonb, true
              ),
              '{request_template,options,num_ctx}', '4096'::jsonb, true
            ),
            '{request_template,options,num_thread}', '2'::jsonb, true
          ),
          '{request_template,options,num_predict}', '2048'::jsonb, true
        ),
        '{request_template,keep_alive}', '"1m"'::jsonb, true
      ),
      '{pali_execution}',
      '{"batch_size":4,"cooldown_seconds":2,"cpu_pressure_limit":75,"memory_pressure_limit":88}'::jsonb,
      true
    )
FROM pulsar.t_ai_definition_operation AS mapping
JOIN pulsar.t_ai_definition AS definition
  ON definition.c_ai_definition_id = mapping.c_ai_definition_id
WHERE mapping.c_ai_operation_id = operation.c_ai_operation_id
  AND mapping.c_is_default IS TRUE
  AND upper(mapping.c_state) = 'ACTIVE'
  AND definition.c_definition_code = 'PULSAR_TRANSLATOR'
  AND upper(definition.c_state) = 'ACTIVE'
  AND operation.c_operation_code = 'PALI_TRANSLATION_MAINTENANCE';

COMMIT;

SELECT
    operation.c_operation_code,
    operation.c_parameters->'runtime_limits' AS runtime_limits,
    operation.c_parameters->'pali_execution' AS pali_execution,
    operation.c_parameters->'request_template'->'options' AS ollama_options,
    operation.c_parameters->'request_template'->>'keep_alive' AS keep_alive
FROM pulsar.t_ai_operation AS operation
JOIN pulsar.t_ai_definition_operation AS mapping
  ON mapping.c_ai_operation_id = operation.c_ai_operation_id
JOIN pulsar.t_ai_definition AS definition
  ON definition.c_ai_definition_id = mapping.c_ai_definition_id
WHERE definition.c_definition_code = 'PULSAR_TRANSLATOR'
  AND operation.c_operation_code = 'PALI_TRANSLATION_MAINTENANCE';
