# PULSAR Coded Pages — Introduction and Developer Guide

**Document ID:** PULSAR-IMPL-CODED-PAGES-001  
**Version:** 1.1  
**Date:** 2026-12-12  
**Status:** Reference implementation deployed and partially verified in the user's environment  
**Scope:** Architecture, invocation, authorization, implementation structure, and extension guidance for coded pages  
**Governing standards:** PULSAR Golden Basics (GB-01–GB-24) and PULSAR Development Manifest  
**Canonical language:** English  
**Persian companion:** [صفحات کدنویسی‌شده در پالسار — معرفی و راهنمای توسعه](./../fa/04-پیاده‌سازی/صفحات-کدنویسی‌شده.md)

## 1. Purpose

PULSAR uses metadata-driven pages as its default approach. This keeps ordinary business pages configurable, consistent, and maintainable through shared Grid, Form, and metadata runtimes.

Some requirements need a dedicated user interface, specialized client-side behavior, or backend orchestration that does not fit naturally into the metadata-driven page model. **Coded Pages** provide a controlled way to implement those exceptional pages with dedicated frontend and backend code while continuing to use PULSAR's shared authentication, authorization, navigation, Panel, and infrastructure.

The Template Workbench is the reference example. It is a real data-backed page, not a mockup: it reads and manages records in `pulsar.t_template` through its own FastAPI endpoints and service layer.

A Coded Page is an extension point inside PULSAR, not a separate application framework or an authorization bypass.

## 2. PULSAR page implementation models

PULSAR supports three complementary implementation models:

| Model | Primary responsibility | Appropriate use |
|---|---|---|
| Metadata-Driven Pages | Page structure and standard behavior are defined by PULSAR metadata and shared runtimes. | Standard business Grids, Forms, and data-entry workflows. |
| External Web Components | Independently deployed browser Custom Elements are registered and placed through metadata. | Reusable, isolated UI widgets that can be embedded in supported PULSAR locations. |
| Coded Pages | Dedicated frontend and backend modules implement page-specific behavior. | Specialized workflows, complex interactions, and orchestration that do not fit the standard metadata model. |

These models are complementary. A requirement should use the simplest model that satisfies it. Coded Pages are an exception mechanism, not a reason to move ordinary metadata-driven pages into custom code.

## 3. Reference implementation: Template Workbench

The reference implementation provides a dedicated page for browsing, searching, creating, updating, and deactivating reusable templates.

### 3.1 Source layout

| File | Responsibility |
|---|---|
| `frontend/src/template/TemplateWorkbenchPage.vue` | Dedicated Vue page, UI state, translation, launch context, and API calls. |
| `backend/template/routes.py` | FastAPI endpoints, authenticated user resolution, and page permission enforcement. |
| `backend/template/service.py` | Database queries and persistence operations. |
| `backend/template/schemas.py` | Pydantic request contracts and input validation. |
| `backend/main.py` | Registers the coded-page API router with the application. |
| `SQL/template_page_runtime.sql` | Creates the example table, page metadata, Panel route configuration, Dashboard navigation, and translations. |

The request path is explicit:

`Vue Page → FastAPI Router → Service/Data Access → PostgreSQL`

Presentation, HTTP handling and authorization, request validation, and database access remain separate responsibilities (GB-05).

### 3.2 Example data model

The migration creates `pulsar.t_template`, with fields for:

- Template identity: `c_template_id`, `c_template_code`.
- Display and classification: `c_template_name`, `c_template_type`, `c_description`.
- Content: `c_template_body`.
- Structured parameters: `c_parameters` (JSONB object).
- Lifecycle: `c_is_active`, `c_state`.
- Audit information: creation/update timestamps and user IDs.

The migration inserts two sample records: `WELCOME_NOTE` and `APPROVAL_CHECKLIST`.

**Important:** `t_template` is the sample page's business table. It is not a mandatory shared table for every future Coded Page. Each coded feature should use the appropriate existing domain tables or introduce its own reviewed migration when needed.

## 4. How a Coded Page is opened

The Template Workbench is available through two standard PULSAR entry points.

### 4.1 Dashboard

The migration registers the `TEMPLATE_WORKBENCH` Navigation Action in the `DEVELOPMENT` navigation group:

- Route: `/template/workbench`
- Target access page: `page_template_workbench`

The Dashboard opens the dedicated Vue route. The backend still performs authorization for every API operation; hiding a navigation item is not a substitute for backend access control.

### 4.2 Context Panel

The migration adds two optional configuration fields to `pulsar.t_cartable_panel`:

| Field | Purpose |
|---|---|
| `c_panel_route_path` | Dedicated frontend route for a coded page opened from a Panel. |
| `c_panel_parameters` | JSONB object containing launch parameters. |

The reference Panel entry points to `/template/workbench` and supplies `{"template_type":"DOCUMENT"}` as its initial parameter set.

The standard Panel mechanism remains responsible for determining whether the user can see and invoke the Panel entry. The coded page then uses its own authenticated API and checks the target page permission again.

### 4.3 Launch context

The page reads optional route query values:

- `parameters`: configured launch parameters.
- `selected_record`: selected source-record data, when provided by the caller.
- `context`: additional Panel/runtime context, when provided.

The reference page uses these values as follows:

1. `parameters.template_id` can focus the page on a particular template.
2. If no explicit ID is supplied, the page can read `selected_record.c_template_id` or `selected_record.template_id`.
3. `parameters.template_type` filters the list.
4. `parameters.search` can initialize the search text.
5. The launch context is displayed for inspection in the reference workbench.

These values are navigation context only. They are client-supplied input and must never be treated as proof of identity, permission, or trusted business state. The backend derives the user from the authenticated token and independently validates all protected operations.

## 5. Runtime request flow

When the user opens the Template Workbench:

1. The Vue page registers its page identity with the shared page-navigation mechanism and loads translations.
2. It calls `GET /template/access`.
3. FastAPI resolves the authenticated user through the shared `get_current_user` dependency.
4. The route checks the user's active page-access row for `page_template_workbench` in `pulsar.t_page_usracc`.
5. If view access is allowed, the frontend calls `GET /template/records`.
6. The route checks page access again, then delegates to `list_templates()` in the service layer.
7. The service executes a parameterized query against `pulsar.t_template` and returns JSON-compatible records.
8. The Vue page renders the returned records.

The access check and the records endpoint are separate requests. A successful access response does not itself prove that the data query succeeded.

## 6. API contract

All endpoints are under `/template` and use the shared Axios instance, which attaches the authentication token.

| Method | Endpoint | Purpose | Required page permission |
|---|---|---|---|
| GET | `/template/access` | Return the page's view/insert/update/delete flags. | View |
| GET | `/template/records` | List records, with optional filters. | View |
| POST | `/template/records` | Create a template. | Insert |
| PUT | `/template/records/{template_id}` | Update a template. | Update |
| DELETE | `/template/records/{template_id}` | Deactivate a template. | Delete |

The list endpoint supports:

- `search`: searches code, name, and description.
- `template_type`: filters by template type.
- `template_id`: selects a specific template.

The service uses bound parameters and explicit SQL types for optional list filters. Request bodies are validated through Pydantic schemas. Template parameters are stored as a JSONB object.

The DELETE operation is a logical deactivation: it changes `c_state` to `inactive`; it does not physically delete the row. The `c_is_active` business flag is a separate field and should not be confused with the record lifecycle state.

## 7. Authorization and security

The reference page reuses PULSAR's existing page-access model. Its page key is `page_template_workbench`.

| Permission | Allowed operation |
|---|---|
| `c_page_view` | Open and read the page. |
| `c_page_insert` | Create a template. |
| `c_page_update` | Update a template. |
| `c_page_delete` | Deactivate a template. |

The backend checks that the access row is active and within its configured access dates. CRUD endpoints enforce their corresponding permission independently.

The migration intentionally does **not** grant access to every user. Assign permissions through the existing PULSAR Page Access Management workflow.

Security rules for future Coded Pages:

- Resolve the current user from the shared authentication dependency; never trust a user ID supplied by the browser.
- Enforce authorization in the backend for every protected operation. Frontend button visibility is usability behavior, not a security boundary.
- Treat Panel parameters, route query values, selected records, and browser state as untrusted input.
- Validate and constrain request data with explicit schemas.
- Use parameterized SQL. Do not concatenate user input into SQL statements.
- Keep secrets and privileged configuration out of frontend code and launch metadata.
- Reuse shared PULSAR authentication and authorization rather than introducing a parallel access-control table.

## 8. Creating another Coded Page

Use this sequence for a new coded feature.

### Step 1 — Confirm that code is justified

First determine whether the requirement can be implemented with the existing metadata-driven page runtime or an External Web Component. Choose a Coded Page only when dedicated page behavior or backend orchestration materially requires it.

### Step 2 — Define the contract

Before implementation, define:

- Page key and purpose.
- Dashboard and/or Panel entry points.
- Route path and launch parameters.
- Required page permissions.
- API methods, request/response schemas, and error behavior.
- Domain data ownership and persistence.
- Translation keys and observable verification conditions.

### Step 3 — Create the frontend module

Create a dedicated module under `frontend/src/<domain>/`. Use the shared router, authentication-aware Axios instance, translation mechanism, UI stores, and page-navigation mechanisms. Avoid duplicating global controls or shared platform behavior.

### Step 4 — Create backend modules

Create a domain package under `backend/<domain>/`, normally separating:

- `routes.py` — HTTP endpoints and authorization.
- `schemas.py` — request/response contracts and validation.
- `service.py` — application/domain operations and data access.

Keep route handlers thin. Register the router in `backend/main.py`. Follow the existing async database session and transaction conventions.

### Step 5 — Register the authenticated frontend route

Add the dedicated route to the existing Vue router. It must remain inside PULSAR's authenticated application flow. A custom route does not create an exemption from backend authorization.

### Step 6 — Add metadata and migration

Maintain database and navigation changes in the PULSAR repository under `SQL/`. Register the page in the appropriate metadata, configure Dashboard navigation and/or Panel placement, add launch parameters where required, and add translations. Use the existing page-access workflow; do not grant broad access from a feature migration.

For Panel invocation, configure `c_panel_route_path` and `c_panel_parameters` on the intended Panel entry. Preserve unrelated Panel metadata and existing data.

### Step 7 — Add tests and documentation

Add schema tests, service/API tests where practical, and update the relevant implementation guide. Record migration requirements and exact verification commands. Do not mark the page verified based only on successful code creation.

## 9. Testing and verification

Verification should cover each layer separately:

| Layer | Minimum verification |
|---|---|
| Schema | Valid and invalid payload tests. |
| Service | Filtering, persistence, lifecycle behavior, and error cases. |
| API | Authentication, each permission boundary, status codes, and response contracts. |
| Frontend | Route loading, translations, empty/loading/error states, and CRUD interactions. |
| Dashboard | Navigation visibility and direct launch. |
| Context Panel | Route launch, parameter transfer, selected-record handling, and access enforcement. |
| Database | Migration repeatability, constraints, indexes, and preservation of existing metadata. |

### 9.1 Current Template Workbench evidence

The following checks have been reported by the user in the development environment:

- `SQL/template_page_runtime.sql` was applied successfully.
- The Template Workbench opens from both Dashboard and Context Panel.
- Backend schema tests: `pytest tests/test_template_schemas.py -v` — 3 passed.
- Frontend production build: `yarn build` — succeeded.
- `GET /template/access` — HTTP 200.
- `GET /template/records?search=&template_type=DOCUMENT` — returned the expected `WELCOME_NOTE` JSON record, including its JSONB parameters.

Create, update, and deactivate interactions have not yet been confirmed in the recorded evidence. They remain to be tested before declaring the complete CRUD workflow verified. These are user-reported environment results, not tests executed by the documentation author.

## 10. Troubleshooting

| Symptom | First checks |
|---|---|
| Page does not appear in Dashboard | Confirm navigation migration, active navigation group/item, target access page key, and user's page-view grant. |
| Panel entry does not appear | Confirm the source Cartable, active Panel row, target page access, Panel type, and route path. |
| Page opens but shows access denied | Inspect the authenticated user's ID and active `t_page_usracc` row, including access dates and the required permission flag. |
| Access endpoint succeeds but records endpoint fails | Inspect the records request status and response, then the backend traceback. Check the service query and table schema. |
| Page opens but launch filters are ignored | Inspect the route query values and the shape of `parameters`, `selected_record`, and `context`. |
| Create/update/deactivate fails | Check the corresponding page permission, Pydantic validation response, database constraint, and backend log. |

Diagnose using the actual Network response, backend traceback, database state, and source. Do not weaken authorization to make a page load.

## 11. Design boundaries and limitations

Coded Pages provide code ownership of the page UI and its backend behavior. They do not automatically provide:

- A new authentication system or independent permission model.
- Automatic access to every selected Grid record or Panel context field.
- Permission inheritance from a source page or Panel.
- Automatic CRUD generation.
- A sandbox for arbitrary frontend code.
- A guarantee that every coded page can be launched from both Dashboard and Panel without metadata configuration.

Each page must explicitly implement its UI, API contract, data access, authorization checks, metadata registration, translations, tests, and operational documentation. Shared PULSAR capabilities should be reused wherever they already exist.

## 12. GB alignment

This implementation guide applies the PULSAR Golden Basics directly:

- **GB-01 / GB-20 — Build First / Document Reality:** distinguish implemented behavior from pending CRUD verification.
- **GB-02 / GB-12 / GB-21 — Minimality:** introduce a narrow extension mechanism without replacing the metadata-driven default.
- **GB-03 / GB-19 — Define First / Concept Before Prose:** define the three page models, boundaries, and request flow before implementation guidance.
- **GB-04 — Operationality:** document Dashboard and Panel invocation, configuration, access, and troubleshooting.
- **GB-05 / GB-06 — Separation / Traceability:** preserve the frontend → route → service → database path.
- **GB-07 / GB-22 — Test Early / Principle → Test → Observation → Correction:** define layered verification and report actual evidence.
- **GB-08 / GB-09 / GB-14 — Evidence First / Observe Before Conclude / Failure as Evidence:** use observed HTTP responses, tests, logs, and database state.
- **GB-10 / GB-11 — No Duplication / Single Source:** reuse shared authentication, page access, navigation, Panel, and translation infrastructure.
- **GB-13 / GB-15 / GB-16 — Preserve State / Controlled Evolution / Stage Isolation:** keep migrations scoped, preserve existing metadata, and verify in the target environment.
- **GB-17 / GB-18 — Reproducibility / Explicitness:** record paths, endpoints, permissions, parameters, and verification state.
- **GB-23 / GB-24 — English Technical Documentation / English-First Glossary:** maintain this English canonical guide and the Persian companion with technical terms retained where useful.

## 13. Related sources

- `SQL/template_page_runtime.sql` — reference page migration and sample data.
- `frontend/src/template/TemplateWorkbenchPage.vue` — reference frontend.
- `backend/template/routes.py` — reference API and authorization.
- `backend/template/service.py` — reference data access.
- `backend/template/schemas.py` — reference request schemas.
- `backend/main.py` — API router registration.
- `docs/01-FOUNDATION/GOLDEN-BASICS.md` — governing GB principles.
- `docs/01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md` — engineering governance.
- [Persian companion guide](./CODED-PAGE-TEMPLATE-FA.md).

---

**Maintenance rule:** Update this guide whenever the Coded Page invocation contract, authorization boundary, route configuration, or reference implementation changes. Keep the English guide canonical and the Persian guide synchronized.