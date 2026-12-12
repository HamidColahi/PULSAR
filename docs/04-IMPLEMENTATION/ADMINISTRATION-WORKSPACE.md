# PULSAR Administration Workspace

- **Status:** Implemented; local end-to-end verification pending.
- **Scope:** Central entry point for permission administration, Renderer access, and external component placement.
- **Architecture:** Existing authorization services and management components are reused; this workspace does not create a parallel permission model.

## Navigation

The **Administration Workspace** entry is added to the existing metadata-driven **Navigation → Administration** group for users who hold at least one of:

- An effective `SECURITY.PERMISSION.GRANT` permission.
- Active view access to `page_external_component_manager`.

The old global Permission Management icon in `top_controls.vue`, page-level Renderer Access action in `generic_page.vue`, and Dashboard external-component shortcut are removed. The three tools are reached from one Administration workspace at `/administration`.

The page is an authenticated frontend route. Each management API continues to enforce its own server-side permission checks; hiding a navigation entry is not treated as an authorization boundary.

The authenticated user chip in `top_controls.vue` also exposes a **System Administrator** menu when the current user has at least one Administration capability. Its single **Administration Workspace** action routes to `/administration`; it does not create separate entry points for the three tools. The menu closes on outside click, Escape, or route change.

## Required permissions

The user menu is shown when at least one of the following capabilities is available. The workspace then displays only the sections the user can access:

| Capability | Required authorization |
|---|---|
| Permission Management | Active, currently valid `SECURITY.PERMISSION.GRANT`. Page-scoped grants limit administration to their page scope. |
| Renderer Access Management | Active, currently valid `SECURITY.PERMISSION.GRANT` for the target page, or a confirmed global grant. The page list is limited to eligible dynamic pages. |
| External Component Management — view | Active `t_page_usracc` access to `page_external_component_manager` with `c_page_view = TRUE`. |
| External Component Management — modify placements | The same page access with both `c_page_view = TRUE` and `c_page_update = TRUE`. |

For unrestricted Permission Management and Renderer administration across all eligible pages, grant `SECURITY.PERMISSION.GRANT` globally with `page_key = NULL` and `global_confirmed = TRUE`. A NULL page key without explicit global confirmation is not a global grant. External Component Management remains independently controlled by the page access flags above; the global permission does not replace them.

## Workspace sections

1. **Permission Management** — opens the existing `PermissionManager.vue`.
2. **Renderer Access Management** — choose a page covered by the caller's effective grant scope, then open `RendererAccessPanel.vue`.
3. **External Component Management** — opens `/external-components`; view-only users can inspect metadata, while update controls remain disabled unless they hold update access.

## Search and large lists

- User lookup in Permission Management searches through the existing server endpoint using the entered name/email query.
- Permission catalog search filters permission code, localized/title text, scope, subsystem, and page key.
- Grant history search filters permission, scope/page, grantor/revoker, and reason for the selected user.
- Renderer page selection searches page title and page key.
- Renderer user lookup is server-side and paginated (50 users per page), searching full name, email, and user ID. The backend returns a total count and applies the permission-scope check before returning results.
- External Component Management filters target pages, active component keys/tags/descriptions, and placement component/slot/type/order metadata.

## Backend/API changes

- `GET /renderer/admin/pages` returns only dynamic pages covered by the caller's effective `SECURITY.PERMISSION.GRANT` scope.
- `GET /renderer/admin/access` accepts `page_key`, `search`, `limit`, and `offset`; results are paginated by user before expanding Renderer types.
- `PUT /renderer/admin/access` retains its existing page-scoped authorization and audit behavior.

## Translation migration

After pulling the branch, run `SQL/navigation_metadata.sql` first. It adds the navigation-action metadata columns and registers the Administration Workspace action idempotently. Then run `SQL/administration_navigation_translations.sql` to upsert English and Persian labels for the workspace and search controls. Neither migration grants permissions.

## Verification status

Repository implementation is complete. The System Administrator user-menu entry and capability checks are implemented. The following still require local verification:

- Pull and build the frontend.
- Run the translation SQL migration.
- Confirm the Administration entry appears in the System Administrator user menu for users with at least one capability and is hidden for users without any capability.
- Verify that Permission Management, Renderer Access, and External Component Management open with their expected authorization.
- Test user search and pagination with more than 50 eligible users.
- Verify search in permission definitions, grant history, pages, components, and placements.

## Implementation files

- `frontend/src/components/top_controls.vue`
- `frontend/src/pages/administration_page.vue`
- `frontend/src/components/navigation/NavigationSidebar.vue`
- `frontend/src/components/navigation/NavigationGroup.vue`
- `frontend/src/components/security/PermissionManager.vue`
- `frontend/src/components/renderer/RendererAccessPanel.vue`
- `frontend/src/pages/external_component_manager_page.vue`
- `backend/renderer/routes.py`
- `SQL/administration_navigation_translations.sql`
