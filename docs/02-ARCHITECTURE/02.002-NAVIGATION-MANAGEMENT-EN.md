# Navigation Management

**Status:** Implemented  
**Scope:** Administration Workspace  
**Canonical source:** PULSAR repository

## 1. Purpose

Navigation Management provides an authenticated, metadata-driven interface for maintaining the Navigation menu. Administrators can create and maintain navigation groups, nested groups, and dynamic-page assignments without editing frontend source code or issuing routine SQL changes.

## 2. Architecture

The database remains the source of truth:

- `pulsar.t_navigation_group` stores group code, title, icon, parent relationship, display order, and state.
- `pulsar.t_navigation_item` stores dynamic-page placement, optional display title, icon, order, and state.
- `pulsar.dynamic_page` supplies the available dynamic-page catalog.
- `GET /navigation` builds the user menu from active metadata and filters pages using the caller's effective page-view grants.
- `GET /navigation/admin/catalog` and the `/navigation/admin/*` mutation endpoints support the management interface.

The frontend route is `/navigation/manage`; its entry is displayed in Administration Workspace only when the caller holds the effective, confirmed GLOBAL `NAVIGATION.MANAGE` capability.

## 3. Authorization

The manager API independently verifies `NAVIGATION.MANAGE` on every request. The grant must be active, within its validity interval, GLOBAL (`page_key IS NULL)), and explicitly confirmed (`global_confirmed IS TRUE`). Grant-to-catalog joins use the numeric `permission_id` foreign key.

The capability controls access to the management tool. It does not grant users access to the pages placed in the menu. Runtime navigation continues to enforce each user's independent page-view authorization.

## 4. Supported operations

- Create and edit navigation groups.
- Define nested groups through `c_parent_group_id`.
- Configure group code, title, icon, order, and active state.
- Assign an existing dynamic page to one navigation group.
- Configure page display title, icon, order, and active state.
- Search page assignments by page title, page key, group, or state.
- Deactivate groups and assignments without deleting historical metadata.

The reserved `GENERAL` fallback group cannot be renamed or deactivated. A group with active child groups or active page assignments cannot be deactivated. Parent groups must be active, and hierarchy cycles are rejected. A dynamic page can have only one ordinary page assignment; action entries remain independently managed metadata.

## 5. Runtime behavior

Only active groups and active navigation items participate in the menu. The menu API filters dynamic pages by active page access and supported page types. Unassigned pages continue to use the active `GENERAL` fallback group. Favorites and Recent Pages remain user-specific and are not changed by group maintenance.

## 6. Deployment

Apply `SQL/008_navigation_management.sql` after the existing Navigation and permission migrations. The migration requires the standard PULSAR audit context:

- `pulsar.log_user`: UUID of an active user.
- `pulsar.log_ip`: valid client IP address.

The migration registers `NAVIGATION.MANAGE`, grants it to users with an effective confirmed GLOBAL `SECURITY.PERMISSION.GRANT`, and installs English/Persian translations. The original permission-grant authority remains independently enforced.

## 7. Verification

Run the focused backend tests:

```bash
cd backend
./venv/bin/python -m pytest tests/test_navigation_routes.py tests/test_navigation_management.py -v
```

Then verify:

1. The migration completes successfully.
2. An authorized administrator sees Navigation Management in Administration Workspace.
3. An unauthorized user receives HTTP 403 from the manager API.
4. Group creation, editing, nesting, ordering, and deactivation behave as specified.
5. Page assignment changes appear in the Navigation menu after reload.
6. Users without page-view access do not see the assigned page.
7. The GENERAL fallback continues to serve unassigned pages.

## 8. Governance

Navigation grouping is configuration, not frontend business logic. Keep group and item metadata in PostgreSQL, authorization in the backend, and rendering in the shared navigation components. Do not introduce page-specific category conditionals or bypass the permission and page-access checks.
