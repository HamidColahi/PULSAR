# Permission Management and Toolbar Authorization

**Status:** Implemented; source reviewed; local runtime verification pending  
**Scope:** Global Permission Management control in `top_controls.vue`, its modal interface, and permission-grant API authorization  
**Governing references:** [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md), [PULSAR Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md)

## 1. Purpose

This document records how the global Permission Management control is authorized and how permission administration is enforced. The toolbar visibility check is a user-interface convenience; backend authorization remains authoritative.

## 2. Toolbar visibility contract

The Permission Management shield is rendered only when both conditions are true:

- The current session is authenticated.
- The authenticated user's permission history contains an effective `SECURITY.PERMISSION.GRANT` grant.

The frontend loads the current user's grants from `GET /permissions/me`. A grant is considered effective by the API only when its permission definition is active, the grant is active, its start time has passed, and its optional end time has not passed.

The grant may be scoped to `SYSTEM`, `SUBSYSTEM`, or `PAGE`. The global toolbar icon is shown when the user has an effective grant at any supported scope; the modal then limits the permission catalog to definitions covered by that scope.

## 3. Frontend trace

| Responsibility | Source |
|---|---|
| Global toolbar and icon visibility | `frontend/src/components/top_controls.vue` |
| Permission administration modal | `frontend/src/components/security/PermissionManager.vue` |
| Effective grant source | `GET /permissions/me` |
| Permission catalog | `GET /permissions/catalog` |

The toolbar uses the shared permission response and checks `is_effective === true` before recognizing `SECURITY.PERMISSION.GRANT`.

The permission-state loader uses a monotonically increasing request sequence. A delayed response from an earlier request is ignored if a newer request has started or the session is no longer authenticated. The icon also checks authentication directly in its render condition. Logging out closes the open Permission Management modal.

When the modal closes, the toolbar reloads permission state so that grants changed during administration are reflected in the toolbar.

## 4. Backend authorization boundary

The backend routes are registered from `backend/general/permissions/routes.py`; shared scope authorization is implemented in `backend/general/permissions/service.py`.

| API | Authorization behavior |
|---|---|
| `GET /permissions/me` | Authenticated user can read their own grant history. |
| `GET /permissions/catalog` | Authenticated user can read active permission definitions; this endpoint does not grant administration authority. |
| `GET /permissions/users/lookup` | Requires an active `SECURITY.PERMISSION.GRANT` grant. |
| `GET /permissions/users/{user_id}/grants` | Requires permission-administration authority and returns grants covered by the caller's scope. |
| `POST /permissions/grants` | Loads the target permission definition and calls `require_grant_authority` before inserting a grant. |
| `PATCH /permissions/grants/{permit_id}` | Locks the target grant, checks scope authority, and prevents self-modification. |
| `DELETE /permissions/grants/{permit_id}` | Locks the target grant, checks scope authority, and prevents self-revocation. |

The shared `require_grant_authority` rule allows:

- `SYSTEM`: manage definitions in every scope.
- `SUBSYSTEM`: manage definitions belonging to the matching subsystem.
- `PAGE`: manage definitions for the exact page.

The UI's manageable-catalog filter is only a usability filter. The backend repeats the scope check for grant creation, update, and revocation; frontend visibility is never treated as a security boundary.

## 5. Corrections applied

### 5.1 Stale permission response protection

A permission request could finish after an authentication transition and overwrite the newer permission state. The toolbar now ignores responses from superseded requests and responses received after authentication has ended.

### 5.2 Explicit authenticated render condition

The shield now requires both `isAuthenticated` and `canManagePermissions` in its render condition. This prevents a stale permission flag from making the control visible in a logged-out state.

### 5.3 Close modal on logout

The global Permission Management modal is closed when the session becomes unauthenticated.

### 5.4 Consistent self-revocation protection

The PATCH endpoint already prevented administrators from modifying their own grants, and grant creation already prevented self-grants. The DELETE endpoint did not apply the equivalent self-target check. It now rejects self-revocation with HTTP 403 before changing the grant row.

## 6. Security and design constraints

- The toolbar permission code is `SECURITY.PERMISSION.GRANT`; it is not a generic administrator flag.
- Grant validity and permission-definition activation are evaluated by the backend.
- Scope checks are performed server-side for every grant mutation.
- Grant records are deactivated rather than deleted, preserving audit history.
- The modal does not provide a separate authorization mechanism.
- Permission catalog visibility does not imply permission to grant any catalog entry.

## 7. Verification record

Source review confirms the toolbar gate, effective-grant check, request-sequence guard, authentication transition handling, shared backend scope check, and self-revocation rejection.

The following local verification remains pending and must not be inferred from source inspection:

- Frontend production build.
- Runtime visibility test with no grant, an expired/inactive grant, and an effective grant.
- Runtime scope tests for SYSTEM, SUBSYSTEM, and PAGE administrators.
- HTTP 403 verification for unauthorized grant mutations and self-revocation.

Suggested local checks:

```bash
cd frontend
yarn build
```

Exercise the API through the authenticated application session and verify that backend responses—not toolbar visibility alone—determine whether each operation is accepted.

## 8. Architecture trace

```text
top_controls.vue
  └── GET /permissions/me
        └── general/permissions/routes.py
              └── pulsar.t_permit_usracc
              └── pulsar.t_permission

PermissionManager.vue
  ├── GET /permissions/catalog
  ├── GET /permissions/users/lookup
  ├── GET /permissions/users/{user_id}/grants
  ├── POST /permissions/grants
  ├── PATCH /permissions/grants/{permit_id}
  └── DELETE /permissions/grants/{permit_id}
        └── general/permissions/service.py
              └── require_grant_authority
```

This document records the current implementation and its evidence boundary. Future changes must preserve the shared backend authorization rule and update this trace when the API or permission model changes.
