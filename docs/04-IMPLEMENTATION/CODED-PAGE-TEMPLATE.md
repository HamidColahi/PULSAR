# PULSAR Coded Page Template

**Document ID:** PULSAR-IMPL-CODED-PAGE-001  
**Version:** 1.0  
**Date:** 2026-12-12  
**Status:** Source implementation committed; deployment and local verification pending  
**Scope:** A reusable pattern for pages that require code-owned frontend and backend behavior  
**Governing standards:** PULSAR Golden Basics and PULSAR Development Manifest

## 1. Purpose

Metadata-driven pages remain the default PULSAR implementation model. A coded page is a controlled extension point for workflows whose UI or backend orchestration cannot reasonably be represented by the dynamic Grid/Form runtime.

The Template Workbench is the reference implementation. It manages `pulsar.t_template` records through a dedicated Vue page and authenticated FastAPI endpoints.

## 2. Source layout

- `frontend/src/template/TemplateWorkbenchPage.vue` — dedicated page UI.
- `backend/template/routes.py` — authenticated HTTP boundary and page-level authorization.
- `backend/template/service.py` — SQL/data access operations.
- `backend/template/schemas.py` — request contracts.
- `SQL/template_page_runtime.sql` — table, route metadata, Panel entry, Dashboard navigation, and translations.

The module follows the PULSAR request path: frontend → API route → service → PostgreSQL.

## 3. Execution paths

### 3.1 Direct Dashboard launch

The migration registers a Navigation Action with route `/template/workbench` and access page key `page_template_workbench`. The Navigation API returns it only when the authenticated user has active view access to that page. Dashboard renders route-backed navigation actions as specialized workspace shortcuts. The frontend route requires authentication; the backend independently checks page access on every request.

### 3.2 Context Panel launch

The migration registers the coded page as a standard `PAGE` entry in `t_cartable_panel`. The Panel row retains the normal page access model and adds:

- `c_panel_route_path` — the dedicated frontend route.
- `c_panel_parameters` — JSON object of launch parameters.

The Context Panel transports its selected record and parent/runtime context without interpreting business fields. A configured route path is used instead of the default `/pages/{page_key}` route. The target page receives `parameters`, `selected_record`, and `context` as route query values.

## 4. Launch parameters

The reference page accepts these optional parameters:

- `template_id` — focuses the workbench on one template record; can be supplied in Panel parameters or derived from `selected_record.c_template_id` / `selected_record.template_id`.
- `template_type` — filters the list by template type.
- `search` — initial search value.

Selected-record and context payloads are transport context only. They are never authorization evidence. The backend derives the user from the authenticated token and enforces `t_page_usracc` for every operation.

A Panel configuration can supply static values through `c_panel_parameters`, for example:

```sql
UPDATE pulsar.t_cartable_panel
SET c_panel_parameters = '{"template_type":"DOCUMENT"}'::jsonb
WHERE c_cartable_key = 'page_t_example_grid'
  AND c_panel_key = 'page_template_workbench';
```

## 5. Authorization

The page key is `page_template_workbench`. Grant access through the existing Page Access Management workflow. The migration deliberately does not grant the page to all users.

- `c_page_view` is required for reading.
- `c_page_insert` is required for creating.
- `c_page_update` is required for updating.
- `c_page_delete` is required for deactivation.

The Context Panel item appears only for users who have access to the target subpage and the source Cartable. The Dashboard navigation action is also filtered by target page access.

## 6. Sample data model

`pulsar.t_template` demonstrates a real business table with code, name, type, description, body, JSONB parameters, activation state, and audit fields. The sample seed inserts `WELCOME_NOTE` and `APPROVAL_CHECKLIST` idempotently.

## 7. Extension contract

When creating another coded page:

1. Add a dedicated frontend module under `frontend/src/<domain>/`.
2. Add backend routes, schemas, and service/data-access modules under `backend/<domain>/`.
3. Register the router in `backend/main.py`.
4. Add an authenticated Vue route.
5. Reuse `t_page_usracc` and existing Navigation/Panel metadata rather than creating a parallel access model.
6. Use `c_panel_route_path` and `c_panel_parameters` when the page is launched from a Context Panel.
7. Keep page-specific UI and business orchestration in code; keep labels, access, launch placement, and user-facing navigation metadata in PULSAR metadata.
8. Add tests, translations, documentation, and migration verification before marking the page production-verified.

## 8. Verification status

Source implementation and metadata migration are committed. The migration has not been run against the user's database, and no local frontend build, backend test, browser test, or authorization test has been executed by the assistant. These checks must be completed in the target environment before the template is considered verified.
