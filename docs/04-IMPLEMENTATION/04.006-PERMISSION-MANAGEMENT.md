# Permission Management and Authorization Model

**Status:** Implemented in source; database migration and local verification pending  
**Scope:** Permission catalog, user permission assignments, global/page scope resolution, Permission Manager, and backend authorization  
**Governing references:** [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md), [PULSAR Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md)

## 1. Purpose

PULSAR separates the definition of a permission from the assignment of that permission to a user.

- `pulsar.t_permission` is the unique central permission catalog.
- `pulsar.t_permit_usracc` records who receives a permission, its page scope, validity period, and audit history.

A permission code is defined once. The same definition may be granted to different users, globally or for individual dynamic pages.

## 2. Data model

### 2.1 Permission catalog: `pulsar.t_permission`

The catalog stores the permission definition only:

| Column | Responsibility |
|---|---|
| `permission_id` | Internal catalog identity |
| `permission_code` | Stable, unique permission code |
| `permission_title` | Display title |
| `permission_desc` | English description |\n| `permission_desc_fa` | Required Persian translation of the description |
| `is_active` | Definition activation |
| `created_by`, `created_at` | Creation audit |
| `updated_by`, `updated_at` | Update audit |

Database invariant: `UNIQUE (permission_code)`.

The catalog no longer stores `page_key`, `scope_type`, `scope_key`, or `subsystem_key`. These describe assignment scope, not the permission definition.

### 2.2 User assignments: `pulsar.t_permit_usracc`

| Column | Responsibility |
|---|---|
| `permit_id` | Assignment identity |
| `c_user_id` | Receiving user |
| `permission_id` | FK to `pulsar.t_permission(permission_id)`; numeric relational key |
| `page_key` | Optional FK to `pulsar.dynamic_page(page_key)` |
| `global_confirmed` | Explicit confirmation for global scope |
| `valid_from`, `valid_until` | Half-open validity interval |
| `is_active` | Assignment status |
| `granted_by`, `granted_at` | Grant audit |
| `revoked_by`, `revoked_at` | Revocation audit |
| `grant_reason` | Administrative reason |

The assignment table stores only `permission_id` as its catalog relationship. `permission_code` remains the stable business identifier exposed by APIs, metadata, and integrations; it is resolved through the catalog and is not duplicated in user grants.

## 3. Scope and global confirmation

Exactly two assignment scopes are supported:

| `page_key` | `global_confirmed` | Meaning |
|---|---:|---|
| A valid dynamic page key | `FALSE` | Permission is valid only on that page |
| `NULL` | `TRUE` | Permission is valid on all pages |

The database enforces both conditions:

- `page_key` references `pulsar.dynamic_page(page_key)`.
- A global assignment cannot be inserted or retained unless `global_confirmed = TRUE`.
- A page-scoped assignment must have `global_confirmed = FALSE`.

Global assignment also requires two explicit user actions in Permission Manager: the administrator checks the global-scope confirmation and then confirms the browser prompt. The API independently validates the submitted flag. The database constraint remains the final enforcement layer.

A page-scoped grant never becomes global because the user has another page grant. A global grant is a separate assignment and remains independently revocable. The database also enforces one active assignment record per user, permission, and scope: GLOBAL uniqueness uses `(c_user_id, permission_id)`, while PAGE uniqueness uses `(c_user_id, permission_id, page_key)`. The same permission can therefore be assigned to the same user on different pages.

## 4. Effective permission resolution

For a requested `permission_code` and a known `page_key`, a grant is effective only when:

1. The permission catalog entry is active.
2. The assignment is active.
3. `valid_from <= CURRENT_TIMESTAMP`.
4. `valid_until` is NULL or is later than the current timestamp.
5. The assignment is either explicitly global (`page_key IS NULL AND global_confirmed IS TRUE`) or matches the requested page exactly.

If page context is missing, the resolver recognizes only a confirmed global grant. It never infers global access from a missing page key.

## 5. Permission administration

`SECURITY.PERMISSION.GRANT` uses the same assignment model:

- A confirmed global grant authorizes management of global and page-scoped grants.
- A page-scoped grant authorizes management only for grants on that exact page.
- A page administrator cannot issue a global grant.
- Administrators cannot grant, modify, or revoke their own grants through the Permission Manager API.
- The Permission Management API does not reactivate a revoked global grant; a new grant with fresh explicit global confirmation is required.

The backend enforces this policy for every mutation. Frontend filtering is not an authorization boundary. A duplicate active assignment in the same scope is rejected by PostgreSQL and returned by the API as HTTP 409.

## 6. API contract

| API | Contract |
|---|---|
| `GET /permissions/me` | Current user's grant history and effective status |
| `GET /permissions/catalog` | Unique active permission definitions |
| `GET /permissions/pages` | Pages the caller may administer |
| `GET /permissions/users/lookup` | Active target-user lookup for permission administrators |
| `GET /permissions/users/{user_id}/grants` | Grant history limited to the caller's administration scope |
| `POST /permissions/grants` | Create a grant using `permission_code`, `page_key`, and `global_confirmed` |
| `PATCH /permissions/grants/{permit_id}` | Update validity/status without changing assignment scope |
| `DELETE /permissions/grants/{permit_id}` | Revoke while preserving audit history |

Example page grant:

```json
{
  "c_user_id": "00000000-0000-0000-0000-000000000001",
  "permission_code": "GRID.BULK_DELETE",
  "page_key": "page_t_customer_grid",
  "global_confirmed": false
}
```

Example global grant:

```json
{
  "c_user_id": "00000000-0000-0000-0000-000000000001",
  "permission_code": "SECURITY.PERMISSION.GRANT",
  "page_key": null,
  "global_confirmed": true
}
```

The example UUID is illustrative only and must not be used as an actual user identity.

## 7. Migration

Apply `SQL/003_permission_catalog_and_grant_scope.sql` once after `SQL/001_report_generator_security.sql`. On a fresh installation, run migration 004 after migration 003, then run the updated Grid, Function Onboarding, and Colony permission seed scripts. On an existing installation, any seed rows already present are migrated by 003.

The migration:

- Adds assignment-level `page_key` and `global_confirmed`.
- Preserves legacy PAGE assignments.
- Converts legacy SYSTEM assignments into explicitly confirmed global assignments because their former scope was explicit.
- Expands legacy SUBSYSTEM assignments into matching page assignments. The migration aborts if a subsystem grant has no matching page definitions.
- Consolidates duplicate catalog definitions by `permission_code`.
- Consolidates permission definitions by `permission_code` and uses the numeric `permission_id` as the assignment FK after the scope migration.
- Migration 006 restores `permission_id` to `t_permit_usracc`, backfills it from the catalog, and removes the duplicated `permission_code` column.
- Migration 006 preserves existing grant rows and marks duplicate active assignments as revoked with the deployment actor recorded in the audit fields.
- Adds separate partial unique indexes for GLOBAL and PAGE active assignments, while allowing the same permission on different pages.

Before applying the migration, set the deployment actor and client IP in the same PostgreSQL session. The actor must be an active PULSAR user:

```sql
SELECT set_config('pulsar.log_user', '<ACTIVE_PULSAR_USER_UUID>', FALSE);
SELECT set_config('pulsar.log_ip', '<DEPLOYMENT_CLIENT_IP>', FALSE);
```

Then run the migration in that same session. The script validates this audit context before changing the security tables.

Take a database backup before applying the migration. Do not execute it against a database where the new structure is already installed. The migration is transactional; a raised exception rolls back the complete migration.

After migrations 004 and 005, apply `SQL/006_permission_assignment_numeric_fk_and_uniqueness.sql`. Run the updated `SQL/grid_inline_edit_and_bulk_delete.sql`, `SQL/function_onboarding_permission.sql`, and `SQL/colony_guidance_access.sql` when those features are installed. Run the initial system security administrator bootstrap only after migration 006.

After migration 003, apply `SQL/004_permission_description_persian.sql` once, then apply migration 005 and migration 006 in order, and run the updated Grid, Function Onboarding, and Colony permission seed scripts. Migration 004 adds `permission_desc_fa`, populates Persian descriptions for existing permission definitions, and aborts if any catalog entry remains untranslated. The updated seed scripts require migrations 003 and 004 and provide Persian descriptions for newly registered permissions.

## 8. Implementation trace

```text
PermissionManager.vue
  ├── GET /permissions/me
  ├── GET /permissions/catalog
  ├── GET /permissions/pages
  ├── POST /permissions/grants
  ├── PATCH /permissions/grants/{permit_id}
  └── DELETE /permissions/grants/{permit_id}
        └── general/permissions/routes.py
              └── general/permissions/service.py
                    ├── has_permission
                    ├── require_permission
                    └── require_grant_authority
                          ├── pulsar.t_permission
                          └── pulsar.t_permit_usracc
                                └── pulsar.dynamic_page
```

Other permission consumers, including dynamic navigation, Renderer administration, Report Generator, Colony, and Function Onboarding, use the shared resolver or the new assignment scope columns.

## 9. Verification boundary

Source changes and schema migration are committed, but no claim of successful local database migration, API runtime tests, or frontend build is made until those checks have been executed against the target environment.

Required verification:

- Apply migration 003 on a restored database copy first.
- Confirm one catalog row per `permission_code`.
- Confirm `t_permit_usracc.permission_id` references `t_permission.permission_id` and `permission_code` no longer exists in the grant table.
- Confirm duplicate active GLOBAL grants are rejected.
- Confirm duplicate active PAGE grants on the same page are rejected, while the same permission on a different page is accepted.
- Confirm the page FK rejects unknown page keys.
- Confirm a global row with `global_confirmed = FALSE` is rejected by PostgreSQL.
- Confirm page administrators cannot grant globally or administer another page.
- Confirm a global administrator can grant and revoke both page and global assignments.
- Run the permission schema tests and the frontend production build.
