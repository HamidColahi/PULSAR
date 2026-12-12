# Profile Identity, Membership, and Access Governance

**Status:** Profile membership/governance foundation and dashboard page-type restriction are implemented. The identity/credentials database foundation, self/profile identity and contact read/write APIs, commercial-system profile/user search plus CSV reporting API, and a bilingual search/reporting page are committed. Dynamic document CRUD/review, managed-file attachment integration, and local integration verification remain pending.
**Implementation branch:** `feature/colony-deterministic-guidance`
**Database migration:** `SQL/profile_identity_access_foundation.sql`

## 1. Governance principles

PULSAR separates profile administration from commercial-system administration.

| Actor | Authority |
|---|---|
| Commercial System Administrator | Reviews profile access requests and is the only actor who assigns application page/menu access and system permissions to users. |
| Profile Owner | The first account registered for a profile. Holds the immutable ownership seat and profile-administration authority. |
| Profile Administrator | Manages profile information, appoints or removes additional profile administrators, and submits access requests for profile members. |
| Profile Member | Maintains their own personal identity information and uses only the application pages and permissions assigned by the commercial system administrator. |

Profile roles are not application permissions. Being an OWNER or ADMIN must never automatically create a row in `t_page_usracc`, grant a permission, or expose a dynamic page.

A profile administrator may submit a request for a member's page/menu access or a system permission. The request is a reviewable workflow record, not an access grant. The commercial system administrator independently reviews the request and configures the actual access through the existing permission and page-access administration facilities.

Profile administrators cannot create, remove, reorder, or otherwise modify users' application menus.

## 2. Registration and initial ownership

The current registration model associates each account with one `t_profile` through `t_user.profile_id`. This remains the canonical account-to-profile relationship for this implementation slice.

When the first account registers for a profile, the registration transaction must:

1. Lock the target `t_profile` row to serialize concurrent registrations.
2. Insert the account.
3. Insert `t_profile_user` with role `OWNER` if no active owner exists for that profile; otherwise insert role `MEMBER`.
4. Commit the account and membership together.

The current registration endpoint implements this transaction in `backend/general/user/routes/register.py`. It requires `SQL/profile_identity_access_foundation.sql` to have been applied first.

The database migration backfills existing users. For each profile, the earliest account by `c_user_created_at` (then user UUID as a deterministic tie-breaker) becomes OWNER; remaining accounts become MEMBER.

The unique partial index `uq_profile_user_single_owner` protects the single active ownership seat. The profile-row lock and membership transaction protect the registration decision from races.

## 3. Membership model

`pulsar.t_profile_user` stores profile-scoped roles:

- `OWNER`: initial account and immutable ownership seat.
- `ADMIN`: may manage profile data and appoint additional administrators.
- `MEMBER`: ordinary profile membership.

The membership table is intentionally separate from `t_user`. The current account schema remains one-profile-per-user; the membership relation provides explicit role and lifecycle semantics without introducing a second account or profile system.

## 4. Access request workflow

`pulsar.t_profile_access_request` stores requests submitted by an active OWNER or ADMIN.

Supported request types:

- `PAGE_ACCESS`: request application page/menu access for a profile member. `c_requested_access` contains requested page action flags for review.
- `PERMISSION`: request a named system permission for a profile member.

Lifecycle:

`PENDING → IN_REVIEW → APPROVED / REJECTED → FULFILLED`

A request may also be cancelled while it is still pending. Approval is not itself an authorization grant. The commercial system administrator must configure the effective page access or permission through the existing administrative facilities and then mark the request fulfilled.

Only active profile owners/administrators may create and view requests for their profile. The API also supports member listing, administrator appointment/removal, a commercial-system review inbox, and review status changes. Only the commercial system administrator may review or fulfill requests. Fulfillment is rejected unless the requested page flags or permission are already effective for the target user. All endpoints derive the actor from the authenticated JWT; client-supplied actor IDs are never trusted.

Backend implementation: `backend/general/user/routes/profile_governance.py`, registered in `backend/main.py`. System review currently uses the existing system-scoped `SECURITY.PERMISSION.GRANT` authority. Profile administration does not confer this authority. The dashboard workspace context endpoint is `GET /profile/workspace`. Personal identity updates are handled by `PATCH /profile/identity`; the first delivered field is `c_user_full_name`, scoped strictly to the authenticated user. Profile administrator UI is `frontend/src/pages/profile_governance_page.vue`, and personal identity UI is `frontend/src/views/profile.vue`.

## 5. Profile and personal identity separation

The existing `t_profile` remains the source of profile-level identity. Profile details such as legal/business data, addresses, contacts, licenses, documents, logo, and stamps belong to profile-scoped records and are editable only by active profile OWNER/ADMIN members.

Personal identity data belongs to the authenticated user and is editable only by that user (with any explicitly approved support/admin exception handled separately). Personal photos, addresses, and contact methods must not be stored as company profile data.

The existing `t_prfimg` is a profile-media asset, not a complete license/document registry. Its role and storage lifecycle must be assessed before extending it; document metadata and access control must not be duplicated in an unrelated upload table.

## 6. Onboarding and navigation

Newly registered users must receive a dedicated onboarding/workspace entry point even when they have no dynamic-page grants. It must not be implemented by granting broad page access.

The initial workspace context is supplied by authenticated `GET /profile/workspace`; the dashboard displays the account identity, profile identity, and profile role. It explicitly communicates that application menus remain controlled by the commercial system administrator. The initial workspace should expose only actions authorized for the current account:

- Personal Identity
- My Profile
- Profile Administrators (OWNER/ADMIN only)
- Profile Access Requests (OWNER/ADMIN only)
- Support & Feedback

Dynamic application pages continue to be filtered by `t_page_usracc`. Profile roles must not alter that query or become a shortcut around page-level authorization.

## 7. Support privacy

Ordinary users may list, read, and download attachments only for their own support reports. The support inbox and cross-user report access are restricted to designated commercial support operators with the explicit support-inbox permission.

The backend is authoritative for list, detail, response, status, and attachment endpoints. Frontend visibility is only a usability layer. A profile OWNER/ADMIN is not automatically a support operator and cannot see another member's support reports merely because they administer that member's profile.

## 8. Implementation sequence

1. **Foundation and registration:** membership roles, migration/backfill, transaction-safe initial OWNER assignment.
2. **Profile administration:** membership listing and administrator appointment/removal; profile-level edit authorization.
3. **Access request workflow:** profile-admin submission and tracking; commercial-system-admin review/fulfillment; no direct menu editing by profile admins.
4. **Personal identity:** self-service identity, addresses, contacts, and personal media.
5. **Profile records:** business/private profile details, licenses, documents, addresses, contacts, logo, and stamp.
6. **Onboarding navigation:** metadata-driven workspace actions independent of dynamic page grants.
7. **Support hardening:** audit all list/detail/attachment/status/response paths and verify two-user isolation with tests.

Each phase must include English-only source comments, translations, database comments, backend authorization tests, and an implementation update in this document. Do not duplicate the archived PULSAR-COLONY sources.


## 9. Current verification boundary

The foundation migration and backend changes are committed to the implementation branch. They have not yet been executed or tested in the project owner's local PostgreSQL/Python environment. Apply the migration before exercising registration. Then run the focused backend tests and add coverage for first-user OWNER assignment, subsequent MEMBER assignment, concurrent first registrations, cross-profile administrator denial, profile-admin access-request restrictions, and fulfillment only after the actual access grant exists. The onboarding frontend and profile/personal identity CRUD are not yet implemented.


## 10. Dashboard launch-page restriction

The dashboard may expose a dynamic page link only when `pulsar.get_page_type(page_key) IN ('O', 'RG')`. This applies to navigation groups, action links, favorites, and recent pages. Intermediate pages must not appear as dashboard links, even if a direct page-view grant or navigation metadata exists. The backend applies the rule in `backend/navigation/routes.py`; the dashboard frontend receives an already-filtered page set. This restriction does not replace runtime page authorization.


## 11. Current onboarding scope

The first usable onboarding slice now exposes the user's account identity and profile role on the dashboard. A user can edit their own full name. An active profile OWNER/ADMIN can manage profile ADMIN memberships and submit/track access requests. Addresses, contact methods, personal/profile images, licenses, legal documents, full profile detail editing, and the commercial-system request inbox UI remain future implementation work. The API authorization checks are server-side; UI visibility is not the security boundary.


## 11. Profile identity and credentials foundation

Migration: `SQL/profile_identity_credentials_foundation.sql`.

The migration creates a shared identity registry with two subject scopes:
- `PROFILE`: legal/business identity owned by the profile.
- `USER`: personal identity owned by one account within its profile.

The migration also creates:
- `t_profile_contact_info`: one JSONB document per profile for addresses and communication channels.
- `t_profile_affiliation`: time-bounded person-to-organization roles, with a pending/verified/rejected lifecycle.
- `t_document_type`: commercial-system-defined document types with person/organization/both applicability and basic field requirements.
- `t_profile_document`: common document records with draft/submission/review status and logical deletion.
- `t_profile_document_attachment`: storage-agnostic references to managed file-service objects; binary data is not stored in this table.
- `t_profile_document_review_log`: append-only review transition history.

The attachment table deliberately stores a file-service UUID reference without assuming a specific file-service table or duplicating the platform's existing media storage. The existing `t_prfimg` remains available for legacy profile media and must be reconciled with the file service before the document upload UI is implemented.

## 12. Commercial-system search and reporting

Backend router: `backend/general/user/routes/profile_identity.py`, registered under the existing `/profile` prefix. Frontend page: `frontend/src/pages/profile_identity_search_page.vue`, route: `/profile/system-search`, translations: `SQL/profile_identity_search_translations.sql`.

Endpoints:
- `GET /profile/system/search/fields`: returns the supported field catalog and operators.
- `POST /profile/system/search`: searches profile and account records with a free-text query, up to 20 structured filters, sorting, and pagination.
- `POST /profile/system/search/report`: exports the same filtered result set as UTF-8 CSV (with BOM), limited to 5,000 rows per request.

Search spans profile title/type/sector, account email/name/active state, personal and legal identifiers, economic and registration codes, both personal and profile JSONB contact data, descriptions, and registered document titles/numbers/types. Document status/type filters use correlated existence checks to avoid duplicate profile rows.

All search and report endpoints require the existing system-scoped `SECURITY.PERMISSION.GRANT` permission. This is intentionally conservative for the first API slice: profile administrators do not receive cross-profile search or reporting access. Search fields and sort expressions are allow-listed; user-provided field names are never interpolated into SQL. Search results and CSV reports include sensitive identity/contact data, so access remains restricted to authorized commercial-system operators and must be audited.

The search API is a backend foundation, not yet a complete search/reporting UI. Before production rollout, introduce a dedicated least-privilege permission such as `PROFILE.IDENTITY.SEARCH` and separate permissions for sensitive identifiers, document review, and document file access through the existing permission catalog. The current implementation reuses the already-established system grant permission to avoid silently introducing an unregistered authorization code.

## 13. Implementation boundary and next steps

The current commit delivers database foundations, self/profile identity and contact read/write endpoints, and a protected search/report API. It does not yet deliver CRUD endpoints for affiliations, document types, documents, managed-file attachments, or review decisions. Those must be implemented against the actual platform file-service contract and permission metadata rather than guessing file-table relationships or exposing public file URLs.

Next implementation slices:
1. Identity and contact CRUD with self/profile ownership enforcement.
2. Dynamic document type administration and document/attachment CRUD.
3. Review queue, state-transition validation, immutable submitted snapshots, and review-log writes.
4. Search/report frontend with metadata-driven field selection, filters, saved report definitions, and safe export.
5. Focused authorization, filter-safety, audit, and integration tests.
