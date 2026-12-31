-- ============================================================
-- PULSAR AI-assisted Translation Maintenance
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram
--
-- Apply once before enabling the Pali Translation Maintenance action.
-- ============================================================

BEGIN;

CREATE TABLE IF NOT EXISTS pulsar.t_translation_ai_control
(
    item_code VARCHAR(255) NOT NULL,
    language_code VARCHAR(10) NOT NULL,
    management_mode VARCHAR(20) NOT NULL DEFAULT 'HUMAN_MANAGED',
    source_hash CHAR(64),
    translation_hash CHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_translation_ai_control
        PRIMARY KEY (item_code, language_code),
    CONSTRAINT ck_translation_ai_control_mode
        CHECK (management_mode IN ('AI_MANAGED', 'HUMAN_MANAGED'))
);

COMMENT ON TABLE pulsar.t_translation_ai_control IS
'Tracks whether a localized dictionary entry is maintained by Pali or protected as human-managed content.';

COMMENT ON COLUMN pulsar.t_translation_ai_control.management_mode IS
'AI_MANAGED entries may be corrected by Pali when their translation hash still matches; HUMAN_MANAGED entries are never overwritten automatically.';

CREATE TABLE IF NOT EXISTS pulsar.t_translation_ai_suggestion
(
    item_code VARCHAR(255) NOT NULL,
    language_code VARCHAR(10) NOT NULL,
    source_text TEXT NOT NULL,
    current_text TEXT NOT NULL,
    proposed_text TEXT NOT NULL,
    confidence NUMERIC(5,4),
    reason TEXT,
    state VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_translation_ai_suggestion
        PRIMARY KEY (item_code, language_code),
    CONSTRAINT ck_translation_ai_suggestion_state
        CHECK (state IN ('PENDING', 'APPLIED', 'REJECTED', 'STALE')),
    CONSTRAINT ck_translation_ai_suggestion_confidence
        CHECK (confidence IS NULL OR confidence BETWEEN 0 AND 1)
);

COMMENT ON TABLE pulsar.t_translation_ai_suggestion IS
'Stores Pali-proposed corrections for existing human-managed dictionary translations without overwriting them.';

COMMENT ON COLUMN pulsar.t_translation_ai_suggestion.state IS
'PENDING suggestions require review; APPLIED, REJECTED, and STALE records are retained as review history.';

CREATE INDEX IF NOT EXISTS ix_translation_ai_suggestion_state
    ON pulsar.t_translation_ai_suggestion (state, language_code, item_code);

COMMIT;
