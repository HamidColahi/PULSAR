-- ============================================================
-- PULSAR Profile Identity, Contact, Affiliation, and Documents
-- Purpose: Add shared identity records, JSONB contact data,
--          dynamic document definitions, review workflow, and search indexes.
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

CREATE TABLE IF NOT EXISTS pulsar.t_profile_identity
(
    c_identity_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    profile_id UUID NOT NULL REFERENCES pulsar.t_profile(profile_id) ON DELETE CASCADE,
    c_subject_type VARCHAR(12) NOT NULL,
    c_user_id UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE CASCADE,
    c_first_name VARCHAR(150) NULL,
    c_last_name VARCHAR(150) NULL,
    c_birth_date DATE NULL,
    c_national_id VARCHAR(40) NULL,
    c_organization_name VARCHAR(300) NULL,
    c_legal_national_id VARCHAR(40) NULL,
    c_economic_code VARCHAR(60) NULL,
    c_registration_number VARCHAR(80) NULL,
    c_registration_date DATE NULL,
    c_description TEXT NULL,
    c_media_data JSONB NOT NULL DEFAULT '{}'::JSONB,
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_created_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    CONSTRAINT ck_profile_identity_subject
        CHECK (
            (c_subject_type = 'PROFILE' AND c_user_id IS NULL)
            OR (c_subject_type = 'USER' AND c_user_id IS NOT NULL)
        ),
    CONSTRAINT ck_profile_identity_media_object
        CHECK (jsonb_typeof(c_media_data) = 'object')
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_profile_identity_profile
    ON pulsar.t_profile_identity(profile_id)
    WHERE c_subject_type = 'PROFILE';

CREATE UNIQUE INDEX IF NOT EXISTS uq_profile_identity_user
    ON pulsar.t_profile_identity(c_user_id)
    WHERE c_subject_type = 'USER';

CREATE INDEX IF NOT EXISTS ix_profile_identity_national_id
    ON pulsar.t_profile_identity(c_national_id)
    WHERE c_national_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS ix_profile_identity_legal_national_id
    ON pulsar.t_profile_identity(c_legal_national_id)
    WHERE c_legal_national_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS ix_profile_identity_economic_code
    ON pulsar.t_profile_identity(c_economic_code)
    WHERE c_economic_code IS NOT NULL;

CREATE TABLE IF NOT EXISTS pulsar.t_profile_contact_info
(
    c_contact_info_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    profile_id UUID NOT NULL REFERENCES pulsar.t_profile(profile_id) ON DELETE CASCADE,
    c_subject_type VARCHAR(12) NOT NULL,
    c_user_id UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE CASCADE,
    c_contact_data JSONB NOT NULL DEFAULT '{"addresses":[],"contacts":[]}'::JSONB,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    CONSTRAINT ck_profile_contact_subject
        CHECK (
            (c_subject_type = 'PROFILE' AND c_user_id IS NULL)
            OR (c_subject_type = 'USER' AND c_user_id IS NOT NULL)
        ),
    CONSTRAINT ck_profile_contact_data_object
        CHECK (jsonb_typeof(c_contact_data) = 'object')
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_profile_contact_profile
    ON pulsar.t_profile_contact_info(profile_id)
    WHERE c_subject_type = 'PROFILE';

CREATE UNIQUE INDEX IF NOT EXISTS uq_profile_contact_user
    ON pulsar.t_profile_contact_info(c_user_id)
    WHERE c_subject_type = 'USER';

CREATE INDEX IF NOT EXISTS ix_profile_contact_data_gin
    ON pulsar.t_profile_contact_info USING GIN (c_contact_data jsonb_path_ops);

CREATE TABLE IF NOT EXISTS pulsar.t_profile_affiliation
(
    c_affiliation_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    c_person_user_id UUID NOT NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE RESTRICT,
    c_organization_profile_id UUID NOT NULL REFERENCES pulsar.t_profile(profile_id) ON DELETE RESTRICT,
    c_position_code VARCHAR(80) NOT NULL,
    c_start_date DATE NOT NULL,
    c_end_date DATE NULL,
    c_description TEXT NULL,
    c_state VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    c_reviewed_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_reviewed_at TIMESTAMPTZ NULL,
    c_review_note TEXT NULL,
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_created_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    CONSTRAINT ck_profile_affiliation_dates
        CHECK (c_end_date IS NULL OR c_end_date >= c_start_date),
    CONSTRAINT ck_profile_affiliation_state
        CHECK (c_state IN ('PENDING', 'VERIFIED', 'REJECTED', 'INACTIVE'))
);

CREATE INDEX IF NOT EXISTS ix_profile_affiliation_person
    ON pulsar.t_profile_affiliation(c_person_user_id, c_start_date DESC);

CREATE INDEX IF NOT EXISTS ix_profile_affiliation_organization
    ON pulsar.t_profile_affiliation(c_organization_profile_id, c_state);

CREATE TABLE IF NOT EXISTS pulsar.t_document_type
(
    c_document_type_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    c_document_code VARCHAR(100) NOT NULL UNIQUE,
    c_document_name VARCHAR(250) NOT NULL,
    c_category VARCHAR(100) NULL,
    c_profile_scope VARCHAR(20) NOT NULL DEFAULT 'BOTH',
    c_description TEXT NULL,
    c_requires_number BOOLEAN NOT NULL DEFAULT FALSE,
    c_requires_issue_date BOOLEAN NOT NULL DEFAULT FALSE,
    c_requires_expiry_date BOOLEAN NOT NULL DEFAULT FALSE,
    c_requires_attachment BOOLEAN NOT NULL DEFAULT TRUE,
    c_allow_multiple_files BOOLEAN NOT NULL DEFAULT TRUE,
    c_is_active BOOLEAN NOT NULL DEFAULT TRUE,
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_created_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    CONSTRAINT ck_document_type_scope
        CHECK (c_profile_scope IN ('PERSON', 'ORGANIZATION', 'BOTH'))
);

CREATE INDEX IF NOT EXISTS ix_document_type_active_category
    ON pulsar.t_document_type(c_is_active, c_category, c_document_name);

CREATE TABLE IF NOT EXISTS pulsar.t_profile_document
(
    c_document_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    profile_id UUID NOT NULL REFERENCES pulsar.t_profile(profile_id) ON DELETE RESTRICT,
    c_document_type_id UUID NOT NULL REFERENCES pulsar.t_document_type(c_document_type_id) ON DELETE RESTRICT,
    c_title VARCHAR(300) NOT NULL,
    c_document_number VARCHAR(120) NULL,
    c_description TEXT NULL,
    c_issue_date DATE NULL,
    c_expiry_date DATE NULL,
    c_status VARCHAR(20) NOT NULL DEFAULT 'DRAFT',
    c_submitted_at TIMESTAMPTZ NULL,
    c_reviewed_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_reviewed_at TIMESTAMPTZ NULL,
    c_review_note TEXT NULL,
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_created_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_deleted_at TIMESTAMPTZ NULL,
    c_deleted_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    CONSTRAINT ck_profile_document_status
        CHECK (c_status IN ('DRAFT', 'SUBMITTED', 'UNDER_REVIEW', 'VERIFIED', 'REJECTED')),
    CONSTRAINT ck_profile_document_dates
        CHECK (c_expiry_date IS NULL OR c_issue_date IS NULL OR c_expiry_date >= c_issue_date)
);

CREATE INDEX IF NOT EXISTS ix_profile_document_profile_status
    ON pulsar.t_profile_document(profile_id, c_status, c_created_at DESC)
    WHERE c_deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS ix_profile_document_type_status
    ON pulsar.t_profile_document(c_document_type_id, c_status, c_expiry_date)
    WHERE c_deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS ix_profile_document_number
    ON pulsar.t_profile_document(c_document_number)
    WHERE c_document_number IS NOT NULL AND c_deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS pulsar.t_profile_document_attachment
(
    c_attachment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    c_document_id UUID NOT NULL REFERENCES pulsar.t_profile_document(c_document_id) ON DELETE RESTRICT,
    c_file_reference TEXT NOT NULL,
    c_title VARCHAR(250) NULL,
    c_order INTEGER NOT NULL DEFAULT 1,
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_created_by UUID NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    CONSTRAINT uq_profile_document_file UNIQUE (c_document_id, c_file_reference),
    CONSTRAINT ck_profile_document_attachment_order CHECK (c_order > 0)
);

CREATE INDEX IF NOT EXISTS ix_profile_document_attachment_document
    ON pulsar.t_profile_document_attachment(c_document_id, c_order);

CREATE TABLE IF NOT EXISTS pulsar.t_profile_document_review_log
(
    c_review_log_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    c_document_id UUID NOT NULL REFERENCES pulsar.t_profile_document(c_document_id) ON DELETE RESTRICT,
    c_old_status VARCHAR(20) NULL,
    c_new_status VARCHAR(20) NOT NULL,
    c_review_note TEXT NULL,
    c_reviewed_by UUID NOT NULL REFERENCES pulsar.t_user(c_user_id) ON DELETE RESTRICT,
    c_reviewed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS ix_profile_document_review_log_document
    ON pulsar.t_profile_document_review_log(c_document_id, c_reviewed_at DESC);

COMMENT ON TABLE pulsar.t_profile_identity IS
    'Shared identity registry for profile-level legal identity and account-level personal identity. Sensitive identifiers require authorized access.';
COMMENT ON COLUMN pulsar.t_profile_identity.c_media_data IS
    'JSONB references to managed media assets; binary files are stored by the platform file service.';
COMMENT ON TABLE pulsar.t_profile_contact_info IS
    'Profile addresses and communication channels stored as one validated JSONB document.';
COMMENT ON TABLE pulsar.t_profile_affiliation IS
    'Time-bounded personal affiliations with organizations; claimed roles are pending until verified.';
COMMENT ON TABLE pulsar.t_document_type IS
    'Commercial-system-managed dynamic document definitions; no dedicated table is required for individual document categories.';
COMMENT ON TABLE pulsar.t_profile_document IS
    'Profile documents with submission and verification lifecycle. Submitted content is treated as an immutable review snapshot by the application.';
COMMENT ON TABLE pulsar.t_profile_document_attachment IS
    'References managed file-service objects attached to a profile document; file bytes are not stored here.';
COMMENT ON TABLE pulsar.t_profile_document_review_log IS
    'Append-only history of document status transitions and review decisions.';

COMMIT;
