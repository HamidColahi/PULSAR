-- ============================================================
-- PULSAR Profile Identity and Access Governance Foundation
-- Purpose: Establish profile membership roles and administrator-
--          initiated access requests for commercial system review.
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

BEGIN;

CREATE TABLE IF NOT EXISTS pulsar.t_profile_user
(
    profile_id UUID NOT NULL
        REFERENCES pulsar.t_profile(profile_id) ON DELETE CASCADE,
    c_user_id UUID NOT NULL
        REFERENCES pulsar.t_user(c_user_id) ON DELETE CASCADE,
    c_role_code VARCHAR(20) NOT NULL DEFAULT 'MEMBER',
    c_state VARCHAR(20) NOT NULL DEFAULT 'active',
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_created_by UUID NULL
        REFERENCES pulsar.t_user(c_user_id) ON DELETE SET NULL,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_profile_user PRIMARY KEY (profile_id, c_user_id),
    CONSTRAINT ck_profile_user_role
        CHECK (c_role_code IN ('OWNER', 'ADMIN', 'MEMBER')),
    CONSTRAINT ck_profile_user_state
        CHECK (c_state IN ('active', 'inactive'))
);

CREATE INDEX IF NOT EXISTS ix_profile_user_user
    ON pulsar.t_profile_user(c_user_id, c_state);

CREATE INDEX IF NOT EXISTS ix_profile_user_profile_role
    ON pulsar.t_profile_user(profile_id, c_role_code, c_state);

-- A profile has one immutable ownership seat. Additional administrators
-- are represented by ADMIN memberships and may be appointed by an active
-- OWNER or ADMIN through the authenticated profile-management API.
CREATE UNIQUE INDEX IF NOT EXISTS uq_profile_user_single_owner
    ON pulsar.t_profile_user(profile_id)
    WHERE c_role_code = 'OWNER' AND c_state = 'active';

-- Backfill current one-profile-per-user registrations. The earliest
-- registered account becomes the initial owner; remaining accounts become
-- members. Registration writes are serialized by locking the profile row.
WITH ranked_users AS
(
    SELECT
        u.profile_id,
        u.c_user_id,
        ROW_NUMBER() OVER (
            PARTITION BY u.profile_id
            ORDER BY u.c_user_created_at NULLS LAST, u.c_user_id
        ) AS profile_rank
    FROM pulsar.t_user u
)
INSERT INTO pulsar.t_profile_user
    (profile_id, c_user_id, c_role_code, c_state, c_created_by)
SELECT
    profile_id,
    c_user_id,
    CASE WHEN profile_rank = 1 THEN 'OWNER' ELSE 'MEMBER' END,
    'active',
    c_user_id
FROM ranked_users
ON CONFLICT (profile_id, c_user_id) DO NOTHING;

CREATE TABLE IF NOT EXISTS pulsar.t_profile_access_request
(
    c_request_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    profile_id UUID NOT NULL
        REFERENCES pulsar.t_profile(profile_id) ON DELETE RESTRICT,
    c_requested_by UUID NOT NULL
        REFERENCES pulsar.t_user(c_user_id) ON DELETE RESTRICT,
    c_target_user_id UUID NULL
        REFERENCES pulsar.t_user(c_user_id) ON DELETE RESTRICT,
    c_request_type VARCHAR(30) NOT NULL,
    page_key VARCHAR(255) NULL
        REFERENCES pulsar.dynamic_page(page_key) ON UPDATE CASCADE ON DELETE RESTRICT,
    permission_code VARCHAR(150) NULL,
    c_requested_access JSONB NOT NULL DEFAULT '{}'::JSONB,
    c_request_reason TEXT NOT NULL,
    c_request_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    c_admin_note TEXT NULL,
    c_reviewed_by UUID NULL
        REFERENCES pulsar.t_user(c_user_id) ON DELETE RESTRICT,
    c_reviewed_at TIMESTAMPTZ NULL,
    c_fulfilled_at TIMESTAMPTZ NULL,
    c_created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    c_updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ck_profile_access_request_type
        CHECK (c_request_type IN ('PAGE_ACCESS', 'PERMISSION')),
    CONSTRAINT ck_profile_access_request_status
        CHECK (c_request_status IN ('PENDING', 'IN_REVIEW', 'APPROVED', 'REJECTED', 'FULFILLED', 'CANCELLED')),
    CONSTRAINT ck_profile_access_request_target
        CHECK (c_target_user_id IS NULL OR c_target_user_id IS NOT NULL),
    CONSTRAINT ck_profile_access_request_reason
        CHECK (NULLIF(BTRIM(c_request_reason), '') IS NOT NULL),
    CONSTRAINT ck_profile_access_request_subject
        CHECK (
            (c_request_type = 'PAGE_ACCESS' AND page_key IS NOT NULL)
            OR
            (c_request_type = 'PERMISSION' AND NULLIF(BTRIM(permission_code), '') IS NOT NULL)
        )
);

CREATE INDEX IF NOT EXISTS ix_profile_access_request_profile
    ON pulsar.t_profile_access_request(profile_id, c_created_at DESC);

CREATE INDEX IF NOT EXISTS ix_profile_access_request_status
    ON pulsar.t_profile_access_request(c_request_status, c_created_at DESC);

CREATE INDEX IF NOT EXISTS ix_profile_access_request_target
    ON pulsar.t_profile_access_request(c_target_user_id, c_created_at DESC)
    WHERE c_target_user_id IS NOT NULL;

COMMENT ON TABLE pulsar.t_profile_user IS
    'Profile membership and profile-scoped role assignments. OWNER is the initial registering account; ADMIN can manage profile data and appoint additional administrators; MEMBER has no administrative authority.';

COMMENT ON COLUMN pulsar.t_profile_user.c_role_code IS
    'Profile-scoped role: OWNER, ADMIN, or MEMBER. This role never grants application page access by itself.';

COMMENT ON TABLE pulsar.t_profile_access_request IS
    'Access requests submitted by active profile owners or administrators for review and fulfillment by commercial system administrators. Requests do not grant access automatically.';

COMMENT ON COLUMN pulsar.t_profile_access_request.c_requested_access IS
    'Requested page action flags or permission context, stored as JSONB for review. It is request data only and never an authorization source.';

COMMIT;
