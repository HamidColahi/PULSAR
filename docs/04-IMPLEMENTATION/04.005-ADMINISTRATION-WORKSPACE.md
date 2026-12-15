# PULSAR Administration Workspace

- **Status:** Implemented in the dashboard; local end-to-end verification pending.
- **Scope:** Three independently authorized administration capabilities presented in one dashboard category.
- **Architecture:** Existing management components and authorization services are reused. Each capability has its own catalog permission; existing page and grant scopes remain additional security boundaries.

## Dashboard placement

The Administration Workspace is a dedicated category on the authenticated Dashboard. It is not part of `top_controls.vue` and does not add another Navigation menu entry.

The category contains three independently evaluated cards:

1. **Permission Management** — opens the existing `PermissionManager.vue`.
2. **Renderer Access Management** — searches and selects an authorized dynamic page, then opens `RendererAccessPanel.vue`.
3. **External Component Management** — opens `/external-components`.

Only cards whose capability permission is effective and whose underlying scope checks succeed are displayed. The legacy `/administration` URL redirects to `/dashboard`.

## Capability permissions

| Dashboard capability | Required permission | Additional authorization boundary |
|---|---|---|
| Permission Management | `SECURITY.PERMISSION.MANAGE` | `SECURITY.PERMISSION.GRANT` remains mandatory for grant operations and limits the target page/global scope. |
| Renderer Access Management | `RENDERER.ACCESS.MANAGE` | `SECURITY.PERMISSION.GRANT` is also required for the selected page; Renderer type administration requires confirmed global grant scope. |
| External Component Management | `EXTERNAL_COMPONENT.MANAGE` | Active `t_page_usracc` view access to `page_external_component_manager`; update operations additionally require `c_page_update = TRUE`. |

All three capability permissions are independent catalog entries and must be assigned as confirmed global grants (`page_key = NULL`, `global_confirmed = TRUE`) to enable their respective workspace tools. These capability grants only enable access to the management tool; the actual operations remain limited by `SECURITY.PERMISSION.GRANT` scope or the independent page access flags.

The migration `SQL/005_administration_workspace_permissions.sql` creates the capability definitions and preserves existing effective access by migrating:
- Existing `SECURITY.PERMISSION.GRANT` scopes to `SECURITY.PERMISSION.MANAGE` and `RENDERER.ACCESS.MANAGE`.
- Existing active External Component Manager page-view access to `EXTERNAL_COMPONENT.MANAGE`.

This compatibility migration does not broaden the existing page/grant scope. External Component Manager page flags remain independently enforced.

## API enforcement

- Permission catalog, manageable-page, user lookup, grant-history, grant creation, grant update, and revoke APIs require `SECURITY.PERMISSION.MANAGE`. Grant mutations continue to require the existing `SECURITY.PERMISSION.GRANT` scope.
- Renderer administration APIs require `RENDERER.ACCESS.MANAGE` and retain the existing `SECURITY.PERMISSION.GRANT` page/global scope check.
- External Component Manager APIs require `EXTERNAL_COMPONENT.MANAGE` and retain the existing page view/update checks.

Dashboard visibility is a usability feature, not a security boundary. The backend independently enforces every capability and its underlying scope.

## Search and large lists

- Permission Management retains server-side user lookup and searchable permission catalog/history.
- Renderer Access Management searches page title and page key before opening the existing paginated user-management panel.
- External Component Management retains its existing page, component, and placement search facilities.

## Deployment

After pulling the branch, back up the database and apply `SQL/005_administration_workspace_permissions.sql` once. In the same database session, set the active deployment actor and client IP before execution:

```sql
SELECT set_config('pulsar.log_user', '<ACTIVE_PULSAR_USER_UUID>', FALSE);
SELECT set_config('pulsar.log_ip', '<DEPLOYMENT_CLIENT_IP>', FALSE);
```

The migration is additive. It does not remove `SECURITY.PERMISSION.GRANT` or existing page access assignments.

## Verification status

Repository changes are committed. The following still require local verification:

- Pull the branch and build the frontend.
- Apply migration 005 once.
- Confirm the dashboard category shows only the capabilities assigned to the signed-in user.
- Confirm each API returns HTTP 403 when its capability permission is absent.
- Confirm Permission Management and Renderer operations still enforce the original grant scopes.
- Confirm External Component Manager still enforces independent page view/update flags.

## Implementation files

- `frontend/src/pages/dashboard_page.vue`
- `frontend/src/components/top_controls.vue`
- `frontend/src/router/index.js`
- `backend/general/permissions/routes.py`
- `backend/renderer/routes.py`
- `backend/external_components/routes.py`
- `backend/general/permissions/service.py`
- `SQL/005_administration_workspace_permissions.sql`
