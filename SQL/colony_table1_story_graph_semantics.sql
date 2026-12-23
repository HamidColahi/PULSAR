-- ============================================================
-- File: SQL/colony_table1_story_graph_semantics.sql
-- Description: Clarify that Table 1 story groups are narrative metadata, not runtime order.
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Modified: 2026-12-23
-- ============================================================

BEGIN;

COMMENT ON COLUMN pulsar.t_colony_table1_story.story_order
IS 'Presentation order only. Story order is not a Colony execution order, lifecycle sequence, or rule activation priority.';

COMMENT ON COLUMN pulsar.t_colony_table1_story_rule.rule_order
IS 'Stable narrative/display order of rules inside a Story. It does not define runtime rule execution order.';

COMMENT ON TABLE pulsar.t_colony_table1_story
IS 'Presentation-only semantic Story groups derived from Table 1 visual separators. Story membership and order must not drive runtime rule eligibility or execution.';

COMMENT ON TABLE pulsar.t_colony_table1_story_rule
IS 'Presentation-only mapping of Table 1 rules to semantic Story groups. Rule mapping and display order do not alter rule semantics or runtime activation.';

-- Make the non-sequential semantics visible in the actual structured report.
UPDATE pulsar.t_colony_table1_story
SET summary_en =
        CASE
            WHEN summary_en LIKE 'Narrative grouping only; not an execution order.%'
                THEN summary_en
            ELSE 'Narrative grouping only; not an execution order. Rules may be activated across Stories, revisited, and instantiated repeatedly according to current project evidence and Events. ' || summary_en
        END,
    summary_fa =
        CASE
            WHEN summary_fa LIKE 'این گروه‌بندی صرفاً روایی است و ترتیب اجرا نیست.%'
                THEN summary_fa
            ELSE 'این گروه‌بندی صرفاً روایی است و ترتیب اجرا نیست. قواعد می‌توانند بر اساس شواهد و رخدادهای جاری، در Storyهای مختلف فعال شوند، به Storyهای قبلی بازگردند و برای نمونه‌های کاری مستقل تکرار شوند. ' || summary_fa
        END,
    details_en =
        CASE
            WHEN details_en LIKE 'NARRATIVE_ONLY:%'
                THEN details_en
            ELSE 'NARRATIVE_ONLY: The following rule descriptions are an explanatory narrative, not a prescribed execution sequence. Runtime activation is determined independently by the applicable Table 1 rule, Event, concrete Owner Instance, and lifecycle evidence. The same Story or Rule may be revisited or instantiated more than once.\n\n' || details_en
        END,
    details_fa =
        CASE
            WHEN details_fa LIKE 'روایت_صرفاً_توضیحی:%'
                THEN details_fa
            ELSE 'روایت_صرفاً_توضیحی: توضیحات زیر برای فهم ارتباط معنایی قواعد هستند و توالی اجباری اجرا را تعیین نمی‌کنند. فعال‌سازی در زمان اجرا مستقل از ترتیب Story و بر اساس Rule معتبر Table 1، رخداد، نمونه واقعی Owner و شواهد وضعیت چرخه عمر انجام می‌شود. یک Story یا Rule می‌تواند دوباره و برای چند نمونه کاری مستقل فعال شود.\n\n' || details_fa
        END;

COMMENT ON FUNCTION pulsar.fn_colony_table1_state_matrix(bigint, bigint, jsonb)
IS 'Deterministic partial evaluator of Table 1 rules against current project PB/SB evidence. It is not a complete event-dispatch or instance-aware graph runtime; Owner resolution currently requires a unique active record for the Owner rule.';

COMMENT ON FUNCTION pulsar.fn_colony_create_table1_backlog_item(bigint, integer, bigint)
IS 'Creates a developer-selected PB/SB item from a Table 1 INSERT rule using the current unique-Owner resolution contract. It does not yet accept an explicit Owner Instance or Event Occurrence identity; duplicate detection is not yet fully instance-scoped.';

COMMIT;

-- Read-only verification.
SELECT
    story_code,
    story_order AS presentation_order_only,
    left(summary_en, 180) AS summary_en,
    left(summary_fa, 180) AS summary_fa,
    details_en LIKE 'NARRATIVE_ONLY:%' AS has_english_runtime_disclaimer,
    details_fa LIKE 'روایت_صرفاً_توضیحی:%' AS has_persian_runtime_disclaimer
FROM pulsar.t_colony_table1_story
ORDER BY story_order;
