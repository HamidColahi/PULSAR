/*
File: PULSAR/SQL/colony_inception_presentation.sql
Description: Metadata-driven bilingual presentation for Colony Inception results
Change Date: 2026-12-18 (Asia/Baku)
In collaboration with GPT4 Chat Assistant: Bahram
*/

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.t_function_output_config
        WHERE schema_name = 'pulsar'
          AND function_name = 'fn_colony_inception'
          AND is_active IS TRUE
    ) THEN
        RAISE EXCEPTION
            'No active Function Output Configuration exists for pulsar.fn_colony_inception. Synchronize its output configuration first.';
    END IF;
END;
$$;

UPDATE pulsar.t_function_output_config
SET
    renderer_key = 'structured-report',
    presentation_code = 'COLONY_INCEPTION_REPORT',
    display_options = COALESCE(display_options, '{}'::jsonb)
        || jsonb_build_object(
            'display_type', 'structured_report',
            'title', 'Colony Inception',
            'presentation_definition',
            $presentation$
            {
              "version": 1,
              "title": "Colony Inception",
              "hide_header_title": true,
              "show_unmapped": false,
              "header": {
                "title": "Colony Inception Result",
                "badges": [
                  {"path": "status", "label": "Initialization"}
                ]
              },
              "sections": [
                {
                  "key": "record",
                  "title": "Product Backlog Record",
                  "type": "record",
                  "path": "record",
                  "fields": [
                    {"path": "c_pb_id", "label": "Record ID"},
                    {"path": "c_pb_code", "label": "Backlog Code"},
                    {"path": "c_pb_title", "label": "Title"},
                    {"path": "c_pb_type", "label": "Type"},
                    {"path": "c_pb_status", "label": "Status", "display": "status"}
                  ]
                },
                {
                  "key": "result_message",
                  "title": "Result",
                  "type": "bilingual_text",
                  "path_en": "message",
                  "path_fa": "message_fa"
                },
                {
                  "key": "current_guidance",
                  "title": "Colony Inception Guidance",
                  "type": "bilingual_markdown",
                  "path": "current_rule",
                  "path_en": "current_rule.guidance_md",
                  "path_fa": "current_rule.guidance_md_fa"
                },
                {
                  "key": "how_to_complete",
                  "title": "What to Do Now",
                  "type": "bilingual_text",
                  "path": "how_to_complete"
                },
                {
                  "key": "editable_fields",
                  "title": "Fields to Complete or Update",
                  "type": "bilingual_field_table",
                  "path": "field_guidance"
                },
                {
                  "key": "next_step",
                  "title": "Next Methodology Step",
                  "type": "record",
                  "path": "next_step",
                  "fields": [
                    {"path": "row_no", "label": "Table 1 Row"},
                    {"path": "event", "label": "Event"},
                    {"path": "pbi_sbi", "label": "Work Product"},
                    {"path": "inquiry", "label": "Inquiry"},
                    {"path": "reaction", "label": "Reaction"},
                    {"path": "action", "label": "Action"}
                  ]
                },
                {
                  "key": "next_step_instruction",
                  "title": "Next Step Instruction",
                  "type": "bilingual_text",
                  "path": "next_step",
                  "path_en": "next_step.instruction_en",
                  "path_fa": "next_step.instruction_fa"
                },
                {
                  "key": "next_step_guidance",
                  "title": "Detailed Guidance for the Next Step",
                  "type": "bilingual_markdown",
                  "path": "next_step",
                  "path_en": "next_step.guidance_md",
                  "path_fa": "next_step.guidance_md_fa"
                }
              ]
            }
            $presentation$::jsonb
        ),
    updated_at = CURRENT_TIMESTAMP
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_colony_inception'
  AND is_active IS TRUE;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.t_function_output_config
        WHERE schema_name = 'pulsar'
          AND function_name = 'fn_colony_inception'
          AND is_active IS TRUE
          AND renderer_key = 'structured-report'
          AND display_options->>'display_type' = 'structured_report'
          AND display_options ? 'presentation_definition'
    ) THEN
        RAISE EXCEPTION
            'Colony Inception presentation metadata was not saved.';
    END IF;
END;
$$;

COMMIT;

SELECT
    output_config_id,
    config_code,
    renderer_key,
    presentation_code,
    display_options->>'display_type' AS display_type,
    jsonb_array_length(
        display_options->'presentation_definition'->'sections'
    ) AS presentation_section_count
FROM pulsar.t_function_output_config
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_colony_inception'
  AND is_active IS TRUE;
