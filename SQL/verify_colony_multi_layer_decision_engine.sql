-- ============================================================
-- File: SQL/verify_colony_multi_layer_decision_engine.sql
-- Description: Read-only verification for the Colony Multi-Layer Decision Engine.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Modified: 2026-12-11 (Asia/Baku)
-- ============================================================

-- 1. Table 1 schema and rule inventory.
SELECT
    COUNT(*) AS table1_rule_count,
    COUNT(*) FILTER (WHERE owner_row_no IS NOT NULL) AS assigned_owner_count,
    COUNT(*) FILTER (WHERE guidance_md IS NOT NULL AND btrim(guidance_md) <> '') AS english_markdown_guidance_count,
    COUNT(*) FILTER (WHERE guidance_md_fa IS NOT NULL AND btrim(guidance_md_fa) <> '') AS persian_markdown_guidance_count,
    COUNT(*) FILTER (WHERE guidance_pdf IS NOT NULL AND octet_length(guidance_pdf) > 0) AS legacy_pdf_guidance_count
FROM pulsar.table_1;

-- 2. Owner self-reference constraint state.
SELECT
    conname,
    contype,
    convalidated,
    pg_get_constraintdef(oid) AS constraint_definition
FROM pg_catalog.pg_constraint
WHERE conrelid = 'pulsar.table_1'::regclass
  AND conname = 'fk_table_1_ref_table_1';

-- 3. Function metadata and activation boundaries.
SELECT
    function_name,
    state,
    is_active,
    version,
    return_type
FROM pulsar.t_function_definition
WHERE schema_name = 'pulsar'
  AND function_name IN (
      'fn_colony_guidance',
      'fn_colony_guidance_legacy',
      'fn_colony_table1_state_matrix',
      'fn_colony_create_table1_backlog_item'
  )
ORDER BY function_name;

-- 4. Explicit Panel binding verification.
SELECT
    p.parameter->>'name' AS parameter_name,
    p.parameter->'panel_binding'->>'source_type' AS source_type,
    p.parameter->'panel_binding'->>'source_path' AS source_path
FROM pulsar.t_function_definition AS fd
CROSS JOIN LATERAL jsonb_array_elements(fd.parameter_definition) AS p(parameter)
WHERE fd.schema_name = 'pulsar'
  AND fd.function_name = 'fn_colony_guidance'
ORDER BY p.parameter->>'name';

-- 5. Active structured-report output configuration.
SELECT
    config_code,
    renderer_key,
    presentation_code,
    is_default,
    is_active,
    jsonb_array_length(
        COALESCE(
            display_options->'presentation_definition'->'sections',
            '[]'::jsonb
        )
    ) AS presentation_section_count
FROM pulsar.t_function_output_config
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_colony_guidance'
  AND config_code = 'COLONY_GUIDANCE_JSON'
  AND is_active = TRUE;

-- 6. Evaluate one existing project without mutating project data.
WITH selected_project AS (
    SELECT c_project_id
    FROM pulsar.t_cln_project
    ORDER BY c_project_id
    LIMIT 1
),
guidance AS (
    SELECT
        p.c_project_id,
        pulsar.fn_colony_guidance(p.c_project_id, NULL::bigint) AS result
    FROM selected_project AS p
)
SELECT
    c_project_id,
    result->>'status' AS guidance_status,
    result->'decision_engine'->>'status' AS decision_engine_status,
    jsonb_array_length(
        COALESCE(
            result->'decision_engine'->'rule_evaluation_matrix',
            '[]'::jsonb
        )
    ) AS actionable_recommendation_count,
    result->'decision_engine'->'summary' AS matrix_summary,
    result->'decision_engine'->'development_decision'->'options' AS selectable_options,
    result->'decision_engine'->'warnings' AS warnings,
    result->>'mutation_performed' AS legacy_mutation_flag,
    result->'decision_engine'->'development_decision'->>'mutation_performed' AS matrix_mutation_flag
FROM guidance;

-- 7. Rule status distribution for the same project context.
WITH selected_project AS (
    SELECT c_project_id
    FROM pulsar.t_cln_project
    ORDER BY c_project_id
    LIMIT 1
),
guidance AS (
    SELECT pulsar.fn_colony_guidance(c_project_id, NULL::bigint) AS result
    FROM selected_project
)
SELECT
    rule->>'evaluation_status' AS evaluation_status,
    COUNT(*) AS rule_count
FROM guidance
CROSS JOIN LATERAL jsonb_array_elements(
    COALESCE(
        result->'decision_engine'->'rule_evaluation_matrix',
        '[]'::jsonb
    )
) AS rule
GROUP BY rule->>'evaluation_status'
ORDER BY evaluation_status;

-- This verification script is read-only. It does not populate Owner mappings,
-- create PB/SB records, claim ownership, or change lifecycle states.
-- 8. Generic Table 1 planning handler must exist but remain disabled for direct Panel use.
SELECT
    to_regprocedure('pulsar.fn_colony_create_table1_backlog_item(bigint,integer,bigint)')
        AS creation_handler_signature,
    function_name,
    state,
    is_active
FROM pulsar.t_function_definition
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_colony_create_table1_backlog_item';


-- 9. Table 1 story metadata completeness and source-order coverage.
SELECT
    (SELECT COUNT(*) FROM pulsar.t_colony_table1_story WHERE is_active IS TRUE) AS active_story_count,
    (
        SELECT COUNT(*)
        FROM pulsar.t_colony_table1_story
        WHERE details_en IS NULL OR btrim(details_en) = ''
           OR details_fa IS NULL OR btrim(details_fa) = ''
    ) AS stories_missing_bilingual_details,
    (SELECT COUNT(*) FROM pulsar.t_colony_table1_story_rule) AS story_rule_mapping_count,
    (SELECT COUNT(DISTINCT row_no) FROM pulsar.t_colony_table1_story_rule) AS distinct_mapped_rule_count,
    (
        SELECT COUNT(*)
        FROM pulsar.table_1 AS rule
        LEFT JOIN pulsar.t_colony_table1_story_rule AS mapping
            ON mapping.row_no = rule.row_no
        WHERE mapping.row_no IS NULL
    ) AS unmapped_table1_rule_count;

-- 10. Story tree is returned by fn_colony_guidance.
WITH selected_project AS (
    SELECT c_project_id
    FROM pulsar.t_cln_project
    ORDER BY c_project_id
    LIMIT 1
)
SELECT
    guidance.result->>'colony_item_guidance_count' AS story_count,
    jsonb_array_length(
        COALESCE(guidance.result->'colony_item_guidance', '[]'::jsonb)
    ) AS returned_story_count,
    (
        SELECT COUNT(*)
        FROM jsonb_array_elements(
            COALESCE(guidance.result->'colony_item_guidance', '[]'::jsonb)
        ) AS story
        CROSS JOIN LATERAL jsonb_array_elements(
            COALESCE(story->'rules', '[]'::jsonb)
        ) AS rule
    ) AS returned_rule_detail_count
FROM selected_project AS project
CROSS JOIN LATERAL (
    SELECT pulsar.fn_colony_guidance(project.c_project_id, NULL::bigint) AS result
) AS guidance;

-- 11. No non-INSERT Table 1 rule may appear in the creation decision options.
WITH selected_project AS (
    SELECT c_project_id
    FROM pulsar.t_cln_project
    ORDER BY c_project_id
    LIMIT 1
),
guidance AS (
    SELECT pulsar.fn_colony_guidance(c_project_id, NULL::bigint) AS result
    FROM selected_project
),
options AS (
    SELECT option_item
    FROM guidance
    CROSS JOIN LATERAL jsonb_array_elements(
        COALESCE(
            result->'decision_engine'->'development_decision'->'options',
            '[]'::jsonb
        )
    ) AS option_item
)
SELECT
    COUNT(*) AS decision_option_count,
    COUNT(*) FILTER (
        WHERE upper(btrim(COALESCE(rule.action, ''))) <> 'INSERT'
           OR rule.row_no IS NULL
    ) AS invalid_non_insert_option_count
FROM options
LEFT JOIN pulsar.table_1 AS rule
    ON rule.row_no = NULLIF(options.option_item->>'rule_row_no', '')::integer;

-- 12. Server-side creation handler must independently enforce Action = INSERT.
SELECT
    position(
        'upper(btrim(COALESCE(v_rule.action, '')))' IN
        pg_get_functiondef(
            'pulsar.fn_colony_create_table1_backlog_item(bigint,integer,bigint)'::regprocedure
        )
    ) > 0
    AND position(
        '<> ''INSERT''' IN
        pg_get_functiondef(
            'pulsar.fn_colony_create_table1_backlog_item(bigint,integer,bigint)'::regprocedure
        )
    ) > 0 AS insert_only_server_validation;


-- 13. Story descriptions must not repeat the global narrative/runtime disclaimer.
SELECT
    COUNT(*) AS story_count,
    COUNT(*) FILTER (
        WHERE summary_en NOT LIKE 'Narrative grouping only; not an execution order.%'
          AND summary_fa NOT LIKE 'این گروه‌بندی صرفاً روایی است و ترتیب اجرا نیست.%'
          AND details_en NOT LIKE 'NARRATIVE_ONLY:%'
          AND details_fa NOT LIKE 'روایت_صرفاً_توضیحی:%'
    ) AS stories_without_repeated_global_disclaimer,
    COUNT(*) FILTER (
        WHERE summary_en LIKE 'Narrative grouping only; not an execution order.%'
           OR summary_fa LIKE 'این گروه‌بندی صرفاً روایی است و ترتیب اجرا نیست.%'
           OR details_en LIKE 'NARRATIVE_ONLY:%'
           OR details_fa LIKE 'روایت_صرفاً_توضیحی:%'
    ) AS stories_with_repeated_global_disclaimer
FROM pulsar.t_colony_table1_story
WHERE is_active IS TRUE;
