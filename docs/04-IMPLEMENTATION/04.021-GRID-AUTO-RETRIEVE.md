# Grid Auto Retrieve and Server-Side Search

**Status:** Implemented in the feature branch; local runtime verification pending.  
**Scope:** Dynamic Grid and Report Generator automatic execution, per-user preference, and metadata-authorized search execution.  
**Branch:** `feature/colony-deterministic-guidance`

## 1. Purpose

Prevent dynamic pages from retrieving every Grid record automatically when the developer or user has disabled Auto Retrieve. Keep the Grid structure and search controls available so users can define filters before explicitly selecting Refresh.

Search criteria must reduce the database result set. Filtering only in the browser is not sufficient because it still transfers and materializes the complete result set.

## 2. Governing behavior

The effective Auto Retrieve value is resolved in this order:

1. An explicit per-user preference for the Grid.
2. The developer default on `pulsar.dynamic_page.c_auto_retrieve_default`.
3. `TRUE` as the compatibility fallback when a page default is unavailable.

The developer default is page-scoped. The user override is stored per authenticated user, component, and field mode in the existing Grid preference record.

### Enabled

- The Grid loads its saved layout and search filters first.
- The initial data request is issued only after the effective preference and saved filters are available.
- Refresh remains available for an explicit re-query.
- Turning Auto Retrieve on immediately saves the preference and retrieves records using the current filters.

### Disabled

- The Grid columns, search panel, layout controls, and toolbar remain available.
- No initial record-list request is issued.
- The empty Grid explains that the user should set filters and select Refresh.
- Refresh explicitly retrieves records using the current filters.
- Turning Auto Retrieve off saves the preference and clears existing Grid rows and selection, preventing stale rows from appearing to represent the current filter.

Auto Retrieve governs automatic retrieval; it does not disable manual Refresh or explicit Report Generator execution.

### Report Generator

Report Generator pages reuse the same developer default and per-user preference as their source Grid component, scoped by page key and `list` field mode.

- The Auto Retrieve control is available in the Report Generator toolbar.
- When OFF, initial preview, automatic re-execution after selecting a saved report, and automatic re-execution after parent-record context changes are suppressed.
- Report design, saved report selection, filter editing, and sorting configuration remain available.
- Explicit Run, Apply Filters, and page Refresh execute the report even when Auto Retrieve is OFF.
- Turning Auto Retrieve OFF clears current report rows, aggregates, total count, and row selection.
- Turning it ON persists the preference and immediately executes the current report.
- Pagination remains available as an explicit action after a report has been executed.

## 3. Server-side search contract

The Grid sends its search ranges separately from the component's metadata `where_clause`:

- `where_clause[field]` remains reserved for the existing component scope resolver.
- `grid_search` carries the user's Grid search ranges as JSON.
- Both scopes are combined in the database query using AND semantics.

The list endpoint validates every search field against `pulsar.components_config` for the component's `list` mode and `visible_in_search` metadata. The field must also exist in the reflected table model. Values are converted using the reflected SQLAlchemy column type and are bound through SQLAlchemy expressions; the search payload is never interpreted as SQL.

Current search behavior:

- Text fields with only a From value use case-insensitive contains matching.
- DDLB fields with only a From value use exact matching.
- Numeric, date, and timestamp fields use inclusive From/To bounds.
- Timestamp To values supplied as a date include the complete selected day.
- Multiple search fields are combined with AND.
- Invalid, hidden, unknown, or malformed search fields are rejected.

The current implementation does not add pagination or a maximum result-row limit. Those are separate controls and must be designed explicitly before being introduced.

## 4. Persistence and API

### Database

- `pulsar.dynamic_page.c_auto_retrieve_default BOOLEAN NOT NULL DEFAULT TRUE`
- `pulsar.t_user_grid_preference.auto_retrieve BOOLEAN NULL`

A NULL user value means inherit the developer default. Existing layout and search preferences remain in the same preference row and are preserved.

Auto Retrieve changes are recorded in `pulsar.t_grid_personalization_event` as `AUTO_RETRIEVE_CHANGED`. Search values are not copied into behavioral events or query-error metadata; query errors retain only the search field names.

### API

- `GET /config/grid_preferences?component_name=...&field_mode=list&page_key=...`
  - Returns layout/search preferences, the page default, any user override, and the effective Auto Retrieve value.
  - The page default is resolved only when the page/component relationship and the authenticated user's page-view access match.
- `PATCH /config/grid_preferences/auto_retrieve`
  - Persists the authenticated user's explicit Boolean choice.
- `GET /dw/{component_name}/list/data?grid_search=...`
  - Applies validated Grid search filters in the database query.

## 5. Implementation trace

| Layer | Responsibility | Source |
|---|---|---|
| Developer metadata | Page-level default | `SQL/pulsar.dynamic_page.sql` |
| User preference schema | Nullable override and event type | `SQL/grid_personalization.sql`, `SQL/grid_auto_retrieve.sql` |
| Preference API | Effective value and persistence | `backend/general/config/routes.py` |
| Search execution | Metadata validation, type conversion, SQL predicates | `backend/core/component_data.py` |
| Page orchestration | Resolve shared preference; delay initial Grid/Report execution; explicit Refresh | `frontend/src/components/pages/generic_page.vue` |
| Grid presentation | Auto Retrieve control, saved filters, empty state | `frontend/src/components/grids/dynamic_dw_grid.vue` |
| Report execution | Auto Retrieve control and automatic-preview gating | `frontend/src/components/reporting/ReportGenerator.vue` |
| Search controls | User toggle and filter editing | `frontend/src/components/grids/dynamic_dw_search.vue` |

## 6. Database deployment

Apply the migration after the existing Grid Personalization schema:

```bash
psql -v ON_ERROR_STOP=1 -d <database_name> -f SQL/grid_auto_retrieve.sql
```

The migration is idempotent and preserves existing personal layouts and search filters. The canonical bootstrap scripts were also updated for fresh installations.

Developers can set the default for an individual page through `pulsar.dynamic_page.c_auto_retrieve_default`. For example:

```sql
UPDATE pulsar.dynamic_page
SET c_auto_retrieve_default = FALSE
WHERE page_key = 'page_example';
```

Replace the example page key with the actual page key. This is developer-controlled metadata, not a user preference.

## 7. Verification

Automated tests added/extended:

- Grid search JSON parsing accepts a valid bounded object.
- Invalid JSON, non-object payloads, malformed ranges, non-scalar values, and oversized payloads are rejected.
- Explicit user overrides are verified to take precedence over the developer default.
- Existing Grid personalization validation tests remain in the same test module.

Run from `backend/`:

```bash
./venv/bin/python -m pytest tests/test_grid_personalization.py -q
```

Run the frontend production build from `frontend/`:

```bash
yarn build
```

**Evidence boundary:** The Grid implementation and its test definitions are committed. The Report Generator extension is source-implemented in this change; frontend build and end-to-end verification for both Grid and Report Generator remain pending. No new SQL migration is required because the existing page default and per-user preference API are reused. Do not mark the feature verified until those checks pass.

## 8. Acceptance checks

1. With developer default OFF and no user override, opening a Grid issues no list-data request.
2. The Grid structure and search controls remain visible while no records are loaded.
3. Refresh retrieves records; the database query includes the current search ranges.
4. An invalid or non-searchable field cannot be used to construct a Grid search.
5. The user can turn Auto Retrieve ON/OFF and the choice survives navigation and a new session.
6. A user's explicit choice overrides the page default.
7. With no user override, changing the developer default changes the effective value.
8. Turning Auto Retrieve OFF clears previously retrieved rows and selection.
9. Turning Auto Retrieve ON saves the choice and retrieves with the saved filters.
10. Existing component `where_clause`, selected-record navigation, layout preferences, and sorting behavior remain intact.
11. Report Generator with Auto Retrieve OFF performs no initial preview request.
12. Report Generator OFF still supports explicit Run, Apply Filters, Refresh, and pagination after a manual execution.
13. Parent-record context changes do not trigger automatic preview while OFF.
14. Turning Report Generator Auto Retrieve OFF clears previously displayed rows and aggregates.

## 9. Engineering governance

This implementation follows the PULSAR adaptations of:

- GB-04 Operationality and GB-05 Separation.
- GB-06 Traceability and GB-07 Test Early.
- GB-08 Evidence First, GB-10 No Duplication, and GB-11 Single Source.
- GB-13 Preserve State, GB-15 Controlled Evolution, and GB-18 Explicitness.
- GB-20 Document Reality and GB-23 Technical Documentation in English.

The implementation and verification status must remain aligned with the [PULSAR Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md) and [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md).
