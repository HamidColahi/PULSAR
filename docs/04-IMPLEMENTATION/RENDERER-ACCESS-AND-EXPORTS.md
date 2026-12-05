# Renderer Access Management and Multi-Format Export

**Status:** Implemented in the development branch; local build, database migration, and end-to-end verification are pending.

## Purpose

Renderer converts the complete result set of the current Grid or Report Generator into a registered file format. The same authorization contract applies to both execution paths.

## Registry and access model

- `pulsar.t_renderer_type` is the format registry.
- `pulsar.t_renderer_usracc` grants a specific user a specific Renderer type on a specific page.
- `pulsar.t_page_usracc.c_page_renderer` is the page-level Renderer capability.
- The user must also have active page view access.
- The Renderer type must have `c_state = 'active'`.
- The exact `(c_user_id, page_key, c_renderer_type)` grant must exist.

The availability query and every export request enforce these conditions on the backend. A hidden or disabled menu item is not treated as an authorization boundary.

### Renderer menu

The toolbar loads `GET /renderer/types?page_key=...` and displays only supported, active formats explicitly granted to the authenticated user for the current page. Selecting an item starts a file download.

The toolbar remains available on Report Generator pages. The same menu is used for both page modes.

### Grant management

Users with effective `SECURITY.PERMISSION.GRANT` can open **Renderer Access** from the page toolbar. The page-scoped matrix lists active page users against registered Renderer types and allows grants to be added or revoked.

Backend management endpoints:

- `GET /renderer/admin/access?page_key=...`
- `PUT /renderer/admin/access` with `c_user_id`, `page_key`, `c_renderer_type`, and `enabled`.

Renderer type activation/deactivation is protected by the system-scoped `SECURITY.PERMISSION.GRANT` permission:

- `PATCH /renderer/admin/types/{renderer_type}/state` with `{"c_state":"active"}` or `{"c_state":"inactive"}`.

The administration API does not permit arbitrary handler names. A handler must first be implemented and added to the backend allow-list.

## Supported formats

| Registry code | Handler | File |
|---|---|---|
| `pdf` | `renderer_pdf` | PDF |
| `xlsx` | `renderer_xlsx` | Excel workbook |
| `csv` | `renderer_csv` | CSV |
| `md` | `renderer_md` | Markdown |
| `docx` | `renderer_docx` | Word document |

The existing PDF registry row is preserved. Additional formats are seeded idempotently by:

- `SQL/renderer_format_registry.sql`

English and Persian interface translations are seeded by:

- `SQL/renderer_translations.sql`

Neither script creates user grants. Administrators assign grants through the page's Renderer Access manager.

## Export behavior

### Dynamic Grid

Endpoint: `POST /renderer/export/grid`

The export includes all rows matching:

1. The component's metadata-driven `where_clause` scope and current navigation context.
2. The current Grid search ranges.
3. The current persisted user sort preference and Developer-forced sort rules.

The export is not limited by the Grid's currently loaded row set or pagination. It uses the current visible column order and visibility supplied by the Grid component. Binary/file columns are excluded from tabular output. When aggregate-enabled columns are present, the all-rows aggregate footer is included as a final row.

The Grid must have been retrieved at least once in the current page session before the toolbar initiates export. This prevents exporting a stale or unreviewed Grid state when Auto Retrieve is disabled.

### Report Generator

Endpoint: `POST /renderer/export/report`

The export uses the active Report Generator definition, including the selected report identity, visible columns, filter tree, selected parent context, runtime context, and report sort rules. It requests the complete matching result set rather than the current 100-row preview page and includes the all-rows aggregate footer for aggregate-enabled columns.

For saved reports, the backend revalidates the report's page and sharing access. For unsaved report designs, the normal Report Generator page and filter permissions are revalidated.

### Safety and resource limits

- Maximum export size: **50,000 rows** and **1,000,000 cells** per request. The effective row limit is reduced for wide exports and reserves space for the aggregate footer.
- Exceeding either limit returns HTTP 413; the user must narrow the filters or reduce visible columns.
- Handler dispatch uses a fixed backend allow-list. Database values are never imported or executed as Python code.
- Field names are checked against component metadata and reflected table columns.
- Downloads use attachment disposition, no-store caching, and nosniff headers.
- CSV is emitted as UTF-8 with BOM for spreadsheet compatibility.
- CSV and XLSX neutralize formula-like text values and headers to prevent spreadsheet formula injection.
- XLSX, DOCX, and PDF follow the active UI language direction; RTL document output is enabled for Persian/Arabic sessions.
- PDF uses a Unicode font when a supported system font is available and applies Arabic/Persian shaping when the optional shaping libraries are installed. If no suitable font exists on the host, PDF falls back to Helvetica; Persian glyph coverage then depends on the runtime font environment.
- Unicode report titles are preserved in download filenames using RFC 5987 filename encoding.
- DOCX and PDF are generated server-side. Very large or unusually wide documents may require narrower filters or fewer visible columns.

## Dependencies

The following dependencies are added to `backend/requirements_pulsar.txt`:

- `openpyxl` — XLSX
- `python-docx` — DOCX
- `reportlab` — PDF
- `arabic-reshaper` and `python-bidi` — Arabic/Persian shaping and bidirectional text in PDF

The repository-level `requirements.txt` already includes the backend dependency file.

Install/update with:

```bash
cd /Users/pc012/Documents/projects/Pulsar
./backend/venv/bin/python -m pip install -r requirements.txt
```

## Verification

Automated service tests:

```bash
cd /Users/pc012/Documents/projects/Pulsar/backend
./venv/bin/python -m pytest tests/test_renderer_service.py -q
```

Frontend build:

```bash
cd /Users/pc012/Documents/projects/Pulsar/frontend
yarn build
```

Manual integration checks:

1. Execute `SQL/renderer_format_registry.sql` and `SQL/renderer_translations.sql`.
2. Ensure the existing PDF row has handler `renderer_pdf` and active state.
3. Grant at least one format to a user/page pair in the Renderer Access manager.
4. Confirm a user without a grant does not see that format in the menu.
5. Confirm an inactive Renderer type is not listed and direct export requests are rejected.
6. Export a filtered Grid containing more rows than the current Grid page; verify all matching rows are present and sort order matches the Grid.
7. Export each supported format and open the resulting file.
8. Repeat on a Report Generator page with a saved report and with an unsaved design.
9. Confirm an export above 50,000 rows returns HTTP 413.
10. Confirm users without `SECURITY.PERMISSION.GRANT` cannot open or call the grant-management endpoints.

## Architecture trace

- Toolbar: `frontend/src/components/dw_toolbar.vue`
- Page orchestration and downloads: `frontend/src/components/pages/generic_page.vue`
- Grid layout projection: `frontend/src/components/grids/dynamic_dw_grid.vue`
- Report definition export contract: `frontend/src/components/reporting/ReportGenerator.vue`
- Page-scoped grant UI: `frontend/src/components/renderer/RendererAccessPanel.vue`
- Authorization and export APIs: `backend/renderer/routes.py`
- Fixed format handlers: `backend/renderer/service.py`
- Legacy renderer type lookup aligned to the actual schema: `backend/datawindows/common/utils/datawindow.py`
- API registration: `backend/main.py`
- Registry and translations: `SQL/renderer_format_registry.sql`, `SQL/renderer_translations.sql`

## Governance

The implementation follows Golden Basics and the PULSAR Development Manifest:

- Database registry and access grants remain the source of truth.
- Authorization is enforced at the server boundary.
- Renderer implementations are explicit and allow-listed.
- Grid and Report Generator share the same file-generation layer while retaining their own query semantics.
- Documentation is Markdown-first and records pending verification separately from implemented behavior.
