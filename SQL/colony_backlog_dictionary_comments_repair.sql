-- ============================================================
-- PULSAR Colony Backlog Dictionary and Comment Repair
-- Purpose: Complete bilingual dictionary metadata and missing SQL comments
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Target tables:
--   pulsar.t_cln_product_backlog
--   pulsar.t_cln_sprint_backlog
--
-- Safe to execute repeatedly.
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 1. Register table and column labels in the central dictionary.
--    Column item codes use the fully qualified table/column name.
-- ------------------------------------------------------------

WITH dictionary_source(item_code, context_type, owner_column_table, form_name, en_text, fa_text) AS (
    VALUES
    ('pulsar.t_cln_product_backlog', 'TABLE', 't_cln_product_backlog', 't_cln_product_backlog', 'Product Backlog', 'بک‌لاگ محصول'),
    ('pulsar.t_cln_product_backlog.c_pb_id', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Product Backlog ID', 'شناسه بک‌لاگ محصول'),
    ('pulsar.t_cln_product_backlog.c_pb_code', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Product Backlog Code', 'کد بک‌لاگ محصول'),
    ('pulsar.t_cln_product_backlog.c_pb_title', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Title', 'عنوان'),
    ('pulsar.t_cln_product_backlog.c_pb_description', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Description', 'شرح'),
    ('pulsar.t_cln_product_backlog.c_pb_product', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Product', 'محصول'),
    ('pulsar.t_cln_product_backlog.c_pb_module', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Module', 'ماژول'),
    ('pulsar.t_cln_product_backlog.c_pb_type', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Item Type', 'نوع آیتم'),
    ('pulsar.t_cln_product_backlog.c_pb_priority', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Priority', 'اولویت'),
    ('pulsar.t_cln_product_backlog.c_pb_status', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Status', 'وضعیت'),
    ('pulsar.t_cln_product_backlog.c_pb_parent_id', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Parent Backlog Item', 'آیتم والد بک‌لاگ'),
    ('pulsar.t_cln_product_backlog.c_pb_owner_id', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Owner', 'مالک'),
    ('pulsar.t_cln_product_backlog.c_pb_assignee_id', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Assignee', 'مسئول اجرا'),
    ('pulsar.t_cln_product_backlog.c_pb_source', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Source', 'منبع'),
    ('pulsar.t_cln_product_backlog.c_pb_target_version', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Target Version', 'نسخه هدف'),
    ('pulsar.t_cln_product_backlog.c_pb_estimate', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Estimated Effort', 'تلاش برآوردشده'),
    ('pulsar.t_cln_product_backlog.c_pb_actual_effort', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Actual Effort', 'تلاش واقعی'),
    ('pulsar.t_cln_product_backlog.c_pb_score', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Colony Contribution Score', 'امتیاز مشارکت کلونی'),
    ('pulsar.t_cln_product_backlog.c_pb_score_definition_id', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Score Definition', 'تعریف امتیاز'),
    ('pulsar.t_cln_product_backlog.c_pb_acceptance_criteria', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Acceptance Criteria', 'معیارهای پذیرش'),
    ('pulsar.t_cln_product_backlog.c_pb_ordering', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Display Order', 'ترتیب نمایش'),
    ('pulsar.t_cln_product_backlog.c_pb_start_date', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Start Date', 'تاریخ شروع'),
    ('pulsar.t_cln_product_backlog.c_pb_due_date', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Due Date', 'تاریخ سررسید'),
    ('pulsar.t_cln_product_backlog.c_pb_completed_date', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Completion Date', 'تاریخ تکمیل'),
    ('pulsar.t_cln_product_backlog.c_pb_is_active', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Active', 'فعال'),
    ('pulsar.t_cln_product_backlog.c_pb_created_at', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Created At', 'زمان ایجاد'),
    ('pulsar.t_cln_product_backlog.c_pb_updated_at', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Updated At', 'زمان به‌روزرسانی'),
    ('pulsar.t_cln_product_backlog.log_user', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Log User', 'کاربر ثبت‌کننده'),
    ('pulsar.t_cln_product_backlog.log_time', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Log Time', 'زمان ثبت لاگ'),
    ('pulsar.t_cln_product_backlog.log_ip', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Log IP Address', 'نشانی IP ثبت‌کننده'),
    ('pulsar.t_cln_product_backlog.log_state', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Log State', 'وضعیت ثبت لاگ'),
    ('pulsar.t_cln_product_backlog.c_project_id', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Project', 'پروژه'),
    ('pulsar.t_cln_product_backlog.c_pb_colony_backlog', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Colony Backlog Type', 'نوع بک‌لاگ در کلونی'),
    ('pulsar.t_cln_product_backlog.c_pb_colony_inquiry', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Colony Inquiry', 'پرس‌وجوی کلونی'),
    ('pulsar.t_cln_product_backlog.c_pb_colony_event', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Colony Event', 'رویداد کلونی'),
    ('pulsar.t_cln_product_backlog.c_pb_colony_reaction', 'COLUMN', 't_cln_product_backlog', 't_cln_product_backlog', 'Colony Reaction', 'واکنش کلونی'),

    ('pulsar.t_cln_sprint_backlog', 'TABLE', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Sprint Backlog', 'بک‌لاگ اسپرینت'),
    ('pulsar.t_cln_sprint_backlog.c_sb_id', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Sprint Backlog ID', 'شناسه بک‌لاگ اسپرینت'),
    ('pulsar.t_cln_sprint_backlog.c_sb_code', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Sprint Backlog Code', 'کد بک‌لاگ اسپرینت'),
    ('pulsar.t_cln_sprint_backlog.c_sb_title', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Title', 'عنوان'),
    ('pulsar.t_cln_sprint_backlog.c_sb_description', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Description', 'شرح'),
    ('pulsar.t_cln_sprint_backlog.c_pb_id', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Parent Product Backlog Item', 'آیتم والد در بک‌لاگ محصول'),
    ('pulsar.t_cln_sprint_backlog.c_sb_product', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Product', 'محصول'),
    ('pulsar.t_cln_sprint_backlog.c_sb_module', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Module', 'ماژول'),
    ('pulsar.t_cln_sprint_backlog.c_sb_type', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Item Type', 'نوع آیتم'),
    ('pulsar.t_cln_sprint_backlog.c_sb_priority', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Priority', 'اولویت'),
    ('pulsar.t_cln_sprint_backlog.c_sb_status', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Status', 'وضعیت'),
    ('pulsar.t_cln_sprint_backlog.c_sb_owner_id', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Owner', 'مالک'),
    ('pulsar.t_cln_sprint_backlog.c_sb_assignee_id', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Assignee', 'مسئول اجرا'),
    ('pulsar.t_cln_sprint_backlog.c_sb_source', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Source', 'منبع'),
    ('pulsar.t_cln_sprint_backlog.c_sb_target_version', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Target Version', 'نسخه هدف'),
    ('pulsar.t_cln_sprint_backlog.c_sb_estimate', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Estimated Effort', 'تلاش برآوردشده'),
    ('pulsar.t_cln_sprint_backlog.c_sb_actual_effort', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Actual Effort', 'تلاش واقعی'),
    ('pulsar.t_cln_sprint_backlog.c_sb_score', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Colony Contribution Score', 'امتیاز مشارکت کلونی'),
    ('pulsar.t_cln_sprint_backlog.c_sb_score_definition_id', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Score Definition', 'تعریف امتیاز'),
    ('pulsar.t_cln_sprint_backlog.c_sb_acceptance_criteria', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Acceptance Criteria', 'معیارهای پذیرش'),
    ('pulsar.t_cln_sprint_backlog.c_sb_ordering', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Display Order', 'ترتیب نمایش'),
    ('pulsar.t_cln_sprint_backlog.c_sb_start_date', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Start Date', 'تاریخ شروع'),
    ('pulsar.t_cln_sprint_backlog.c_sb_due_date', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Due Date', 'تاریخ سررسید'),
    ('pulsar.t_cln_sprint_backlog.c_sb_completed_date', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Completion Date', 'تاریخ تکمیل'),
    ('pulsar.t_cln_sprint_backlog.c61_state', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Lifecycle State', 'وضعیت چرخه حیات'),
    ('pulsar.t_cln_sprint_backlog.c_sb_is_active', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Active', 'فعال'),
    ('pulsar.t_cln_sprint_backlog.c_sb_created_at', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Created At', 'زمان ایجاد'),
    ('pulsar.t_cln_sprint_backlog.c_sb_updated_at', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Updated At', 'زمان به‌روزرسانی'),
    ('pulsar.t_cln_sprint_backlog.log_user', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Log User', 'کاربر ثبت‌کننده'),
    ('pulsar.t_cln_sprint_backlog.log_time', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Log Time', 'زمان ثبت لاگ'),
    ('pulsar.t_cln_sprint_backlog.log_ip', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Log IP Address', 'نشانی IP ثبت‌کننده'),
    ('pulsar.t_cln_sprint_backlog.log_state', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Log State', 'وضعیت ثبت لاگ'),
    ('pulsar.t_cln_sprint_backlog.c_sb_colony_backlog', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Colony Backlog Type', 'نوع بک‌لاگ در کلونی'),
    ('pulsar.t_cln_sprint_backlog.c_sb_colony_inquiry', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Colony Inquiry', 'پرس‌وجوی کلونی'),
    ('pulsar.t_cln_sprint_backlog.c_sb_colony_event', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Colony Event', 'رویداد کلونی'),
    ('pulsar.t_cln_sprint_backlog.c_sb_colony_reaction', 'COLUMN', 't_cln_sprint_backlog', 't_cln_sprint_backlog', 'Colony Reaction', 'واکنش کلونی')
)
INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text, context_type, owner_column_table, form_name)
SELECT
    source.item_code,
    language.language_code,
    CASE language.language_code
        WHEN 'en' THEN source.en_text
        WHEN 'fa' THEN source.fa_text
    END,
    source.context_type,
    source.owner_column_table,
    source.form_name
FROM dictionary_source AS source
CROSS JOIN (VALUES ('en'), ('fa')) AS language(language_code)
ON CONFLICT (item_code, language_code)
DO UPDATE SET
    translated_text = EXCLUDED.translated_text,
    context_type = EXCLUDED.context_type,
    owner_column_table = EXCLUDED.owner_column_table,
    form_name = EXCLUDED.form_name;

-- ------------------------------------------------------------
-- 2. Add the missing Product Backlog column comments.
-- ------------------------------------------------------------

COMMENT ON COLUMN pulsar.t_cln_product_backlog.c_project_id
    IS 'Owning Colony project identifier / شناسه پروژه کلونی مربوطه';

COMMENT ON COLUMN pulsar.t_cln_product_backlog.c_pb_colony_backlog
    IS 'Colony backlog classification for this record / طبقه‌بندی نوع بک‌لاگ این رکورد در کلونی';

COMMENT ON COLUMN pulsar.t_cln_product_backlog.c_pb_colony_inquiry
    IS 'Colony inquiry associated with this backlog record / پرس‌وجوی مرتبط با این رکورد در کلونی';

COMMENT ON COLUMN pulsar.t_cln_product_backlog.c_pb_colony_event
    IS 'Colony event associated with this backlog record / رویداد مرتبط با این رکورد در کلونی';

COMMENT ON COLUMN pulsar.t_cln_product_backlog.c_pb_colony_reaction
    IS 'Colony reaction associated with this backlog record / واکنش مرتبط با این رکورد در کلونی';

COMMENT ON CONSTRAINT pk_t_product_backlog ON pulsar.t_cln_product_backlog
    IS 'Primary key for Product Backlog records / کلید اصلی رکوردهای بک‌لاگ محصول';

COMMENT ON CONSTRAINT uq_t_product_backlog_code ON pulsar.t_cln_product_backlog
    IS 'Ensures Product Backlog item codes are unique / تضمین یکتایی کد آیتم‌های بک‌لاگ محصول';

COMMENT ON CONSTRAINT fk_pb_ref_project ON pulsar.t_cln_product_backlog
    IS 'References the owning Colony project / ارجاع به پروژه مالک در کلونی';

-- ------------------------------------------------------------
-- 3. Add the missing Sprint Backlog Colony field comments.
-- ------------------------------------------------------------

COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_colony_backlog
    IS 'Colony backlog classification for this record / طبقه‌بندی نوع بک‌لاگ این رکورد در کلونی';

COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_colony_inquiry
    IS 'Colony inquiry associated with this sprint backlog record / پرس‌وجوی مرتبط با این رکورد اسپرینت در کلونی';

COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_colony_event
    IS 'Colony event associated with this sprint backlog record / رویداد مرتبط با این رکورد اسپرینت در کلونی';

COMMENT ON COLUMN pulsar.t_cln_sprint_backlog.c_sb_colony_reaction
    IS 'Colony reaction associated with this sprint backlog record / واکنش مرتبط با این رکورد اسپرینت در کلونی';

COMMIT;

-- ------------------------------------------------------------
-- 4. Verification: dictionary coverage for both tables.
--    Expected: 72 items (2 tables + 70 columns), each in EN and FA.
-- ------------------------------------------------------------

SELECT
    owner_column_table,
    context_type,
    COUNT(DISTINCT item_code) AS dictionary_items,
    COUNT(*) FILTER (WHERE language_code = 'en') AS english_entries,
    COUNT(*) FILTER (WHERE language_code = 'fa') AS persian_entries
FROM pulsar.translation_dictionary
WHERE owner_column_table IN ('t_cln_product_backlog', 't_cln_sprint_backlog')
GROUP BY owner_column_table, context_type
ORDER BY owner_column_table, context_type;

-- ------------------------------------------------------------
-- 5. Verification: no target columns should remain uncommented.
-- ------------------------------------------------------------

SELECT
    table_name,
    column_name
FROM information_schema.columns AS column_info
LEFT JOIN pg_catalog.pg_class AS relation
    ON relation.relname = column_info.table_name
LEFT JOIN pg_catalog.pg_namespace AS namespace
    ON namespace.oid = relation.relnamespace
LEFT JOIN pg_catalog.pg_attribute AS attribute
    ON attribute.attrelid = relation.oid
   AND attribute.attname = column_info.column_name
WHERE column_info.table_schema = 'pulsar'
  AND column_info.table_name IN ('t_cln_product_backlog', 't_cln_sprint_backlog')
  AND namespace.nspname = 'pulsar'
  AND attribute.attnum > 0
  AND NOT attribute.attisdropped
  AND pg_catalog.col_description(relation.oid, attribute.attnum) IS NULL
ORDER BY table_name, ordinal_position;
