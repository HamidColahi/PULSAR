-- ===============================================
-- File: SQL/grid_auto_retrieve.sql
-- Description: Developer defaults and per-user Auto Retrieve preferences
-- Modified: 2026-12-04 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply after SQL/grid_personalization.sql.
-- This migration is idempotent and preserves existing user preferences.
-- ===============================================

BEGIN;

ALTER TABLE pulsar.dynamic_page
    ADD COLUMN IF NOT EXISTS c_auto_retrieve_default BOOLEAN
    NOT NULL DEFAULT TRUE;

ALTER TABLE pulsar.t_user_grid_preference
    ADD COLUMN IF NOT EXISTS auto_retrieve BOOLEAN NULL;

ALTER TABLE pulsar.t_grid_personalization_event
    DROP CONSTRAINT IF EXISTS t_grid_personalization_event_type_ck;

ALTER TABLE pulsar.t_grid_personalization_event
    ADD CONSTRAINT t_grid_personalization_event_type_ck
    CHECK (event_type IN (
        'LAYOUT_SAVED',
        'LAYOUT_RESET',
        'COLUMN_VISIBILITY',
        'COLUMN_POSITION',
        'AUTO_RETRIEVE_CHANGED'
    ));

COMMENT ON COLUMN pulsar.dynamic_page.c_auto_retrieve_default IS
    'Developer-controlled default for automatic initial Grid data retrieval; user preferences may override this value.';

COMMENT ON COLUMN pulsar.t_user_grid_preference.auto_retrieve IS
    'Nullable per-user Auto Retrieve override; NULL means inherit the developer default from pulsar.dynamic_page.';

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('pulsar.grid.autoRetrieve', 'en', 'Auto Retrieve'),
    ('pulsar.grid.autoRetrieve', 'fa', 'بازیابی خودکار'),
    ('pulsar.grid.waitingForRefresh', 'en', 'Set your filters and select Refresh to retrieve records.'),
    ('pulsar.grid.waitingForRefresh', 'fa', 'فیلترها را تعیین کنید و برای دریافت رکوردها دکمه Refresh را بزنید.')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;

-- Important Learning Points:
-- 1. Developer defaults belong to pulsar.dynamic_page.
-- 2. A NULL user preference inherits the page-level developer default.
-- 3. Explicit user choices are isolated by user, component, and field mode.
-- 4. Existing layout and search preferences are preserved.
-- 5. Auto Retrieve changes are recorded without storing search values.
