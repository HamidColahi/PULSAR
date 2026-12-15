# Metadata-Driven Navigation

**Status:** Implemented in source; database migration and local integration verification pending.

## Purpose

Replace the flat Dashboard page-button collection with a structured navigation workspace while retaining the existing dynamic page runtime and page-level authorization model.

## User experience

- A global collapsible navigation drawer is available from the shared toolbar on every authenticated page.
- Quick search in the global drawer filters the currently authorized page list by translated title and page key.
- Users can add or remove page Favorites.
- Recent Pages are recorded when an authenticated user enters a dynamic page, including authorized subpages opened through Context Panels.
- Dashboard opens with a compact, animated PULSAR hero: a luminous pulsar, spiral-galaxy arms, star field, and cyan/violet nebula gradients. Its orbital artwork advances to a slightly different angle whenever the Dashboard is entered. Available-page, Favorite, and Recent counts are compact glass-style metric chips inside the hero rather than large standalone cards.
- The hero tagline is resolved through the translation dictionary; the PULSAR brand wordmark remains left-anchored and untranslated in every locale.
- The hero respects the operating system's reduced-motion preference; the orbital rotation transition and ambient twinkle animations are disabled when requested.
- Pages not explicitly assigned to a navigation group remain visible in the General group.

The shared toolbar opens the navigation drawer from both the Dashboard and dynamic pages. The Dashboard remains the workspace for personal shortcuts and recent activity. Navigation metadata does not replace the existing Dashboard route or dynamic page runtime.

## Data model

SQL/navigation_metadata.sql creates:

- pulsar.t_navigation_group: hierarchical group definitions, title, icon, order, and state.
- pulsar.t_navigation_item: page placement, optional display title/icon, order, and state.
- pulsar.t_user_navigation_favorite: user-specific Favorites.
- pulsar.t_user_navigation_recent: user-specific last-visited time and visit count.

The migration seeds Business, Artificial Intelligence, Data Management, Administration, Development & Documentation, and General groups. Initial page placement uses page-key patterns as a one-time metadata seed. Subsequent placement is controlled by rows in t_navigation_item, not frontend conditionals.

A page without an active placement is placed in General by the API. Multiple active placements are resolved deterministically to the first configured item by order and identity.

## Runtime flow

1. GET /navigation loads active groups and only the pages the authenticated user can currently view.
2. The API filters using t_page_usracc, active state, page-view permission, page type, and access validity dates.
3. The Dashboard renders the returned metadata and localizes UI labels through the translation runtime.
4. PUT /navigation/favorites/{page_key} persists a Favorite after rechecking page-view access for top-level and Report Generator pages.
5. POST /navigation/recent/{page_key} records a visit after rechecking active page-view access. Recent tracking also accepts subpage types when the user has a direct active page-view grant.
6. The Recent query independently revalidates the page grant and returns metadata for authorized subpages, without exposing those subpages as top-level navigation entries.

## Security boundary

- The API derives the user identity from the authenticated JWT dependency; it does not trust a client-supplied user ID.
- Top-level navigation entries are filtered by current page-view authorization and supported top-level page types. Recent entries independently require an active, currently valid page-view grant, including for subpages.
- Favorite and Recent writes independently revalidate access.
- Navigation visibility is not an authorization grant. Existing backend page/runtime permission checks remain authoritative.
- The migration does not insert or modify t_page_usracc grants.

## Localization

The migration registers English and Persian labels for the Dashboard workspace, navigation hero tagline, navigation groups, Favorites, Recent Pages, and search controls. The PULSAR wordmark is a fixed brand label and is intentionally not translated. Dynamic page titles use the existing translation dictionary where available and fall back to page metadata.

## Operational steps

Run SQL/navigation_metadata.sql once against the PULSAR PostgreSQL database, then restart the backend and rebuild the frontend.

To move a page to another group, update its t_navigation_item metadata. Do not add page-specific group logic to Vue components.

## Verification boundary

Source changes are committed, but no local database migration, API integration test, or frontend build has been executed by the assistant in the user's environment. Verify:

- The migration completes on the target database.
- /navigation returns only active, currently viewable pages.
- Favorite add/remove persists across sessions.
- Opening a dynamic page updates Recent Pages.
- Revoking page-view access removes the page from navigation and blocks Favorite/Recent writes; authorized subpages opened through Context Panels appear in Recent without being added to the top-level menu.
- English and Persian labels resolve through the translation dictionary.


## Dashboard page-type boundary

The dashboard is a curated launch surface, not a list of every internal page. Every page link returned for dashboard groups, action links, favorites, and recent pages must satisfy:

```sql
pulsar.get_page_type(page_key) IN ('O', 'RG')
```

Intermediate pages must not be emitted as dashboard links, even when the user has direct page-view access or a navigation metadata row exists. The restriction is enforced in `backend/navigation/routes.py` for the main page query, action entries, and recent-page query. Favorite entries are derived only from the already-filtered dashboard page set. Favorite mutation and recent tracking use the same strict `_ensure_page_access` check; recent tracking no longer has a subpage bypass.

This is a dashboard-link restriction. It does not replace authorization in the dynamic page runtime: backend page access checks remain authoritative for every page request.
