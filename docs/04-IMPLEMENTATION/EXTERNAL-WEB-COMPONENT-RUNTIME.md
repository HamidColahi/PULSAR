# External Web Component Runtime

## Purpose

PULSAR can host independently developed browser components without adding a Vue component or a page-specific branch to the PULSAR frontend. The integration contract is the browser-standard **Web Components / Custom Elements** API.

The current runtime supports three metadata placement values:

- `PAGE`: rendered in the dynamic page content.
- `PANEL`: rendered in the page's Context Panel.
- `DASHBOARD`: rendered in the authenticated workspace dashboard.

## Trust boundary

A page definition cannot provide an arbitrary executable URL. Every component must first be registered in `pulsar.external_component_registry`. Runtime resolution joins the page metadata to an active registry entry and returns the registered tag name, approved module URL, and Subresource Integrity (SRI) hash. Module URLs may use HTTPS or a safe same-origin root-relative path (for example, `/external-components/widget.js`). Root-relative paths cannot be protocol-relative, contain dot traversal segments, or include a query string or fragment.

The module is loaded as an ES module script with SRI. The module must synchronously register its custom element using `customElements.define()`. Registry changes should be treated as code deployment and reviewed accordingly. Do not register untrusted third-party modules.

## 1. Register the component

The module URL must use HTTPS or a safe same-origin root-relative path. The integrity value must be a valid SHA-256, SHA-384, or SHA-512 SRI digest. Same-origin paths are useful for locally served assets; HTTPS remains available for separately hosted modules.

```sql
INSERT INTO pulsar.external_component_registry
    (component_key, tag_name, module_url, integrity, c_state, c_description)
VALUES
    (
        'sales-kpi',
        'sales-kpi-widget',
        '/external-components/sales-kpi-widget.js',
        'sha384-REPLACE_WITH_REAL_BASE64_DIGEST',
        'active',
        'Sales KPI widget'
    );
```

Replace the example URL and digest with the deployed module path or HTTPS URL and its actual SRI hash.

## 2. Define its placement in dynamic_page

External placements are stored in `pulsar.dynamic_page.c_external_components`. The placement refers to a registry key, not to an arbitrary script URL.

```sql
UPDATE pulsar.dynamic_page
SET c_external_components = '[
  {
    "component_key": "sales-kpi",
    "placement": "PAGE",
    "slot": "main",
    "ordering_index": 10,
    "enabled": true,
    "attributes": {
      "heading": "Sales overview"
    },
    "properties": {
      "period": "month"
    },
    "events": ["refresh-requested"]
  }
]'::jsonb
WHERE page_key = 'page_sales_dashboard';
```

Use `placement: "PANEL"` for Context Panel content. Use `placement: "DASHBOARD"` on the `dashboard_page` metadata row for workspace dashboard content.

Supported placement properties:

| Property | Meaning |
|---|---|
| `component_key` | Active registry key |
| `placement` | `PAGE`, `PANEL`, or `DASHBOARD` |
| `slot` | Stable placement identity |
| `ordering_index` | Display order |
| `enabled` | Enables or disables this placement |
| `attributes` | Primitive HTML attributes |
| `properties` | JavaScript properties assigned to the element |
| `events` | Custom DOM events forwarded by the host |
| `height`, `min_height` | Optional host sizing |

## 3. Component authoring contract

A minimal independently deployed module:

```javascript
class SalesKpiWidget extends HTMLElement {
  connectedCallback() {
    this.render()
  }

  set runtimeContext(value) {
    this._runtimeContext = value
    this.render()
  }

  set period(value) {
    this._period = value
    this.render()
  }

  render() {
    this.textContent = `Period: ${this._period || 'month'}`
  }
}

if (!customElements.get('sales-kpi-widget')) {
  customElements.define('sales-kpi-widget', SalesKpiWidget)
}
```

The host assigns configured `properties`, plus `runtimeContext` and `pageContext`, as JavaScript properties. Components may dispatch configured DOM events:

```javascript
this.dispatchEvent(new CustomEvent('refresh-requested', {
  bubbles: true,
  composed: true,
  detail: { reason: 'user-action' }
}))
```

Events are currently surfaced by the PULSAR host as component events for diagnostics/integration; they do not grant privileged backend actions. Any future action bridge must use explicit permission-checked PULSAR APIs.

## Runtime behavior and limitations

- Existing Grid/Form page rendering remains unchanged.
- A page with no `pulsar.dynamic_components` rows is valid when it has at least one enabled, active external component placement. A page with neither standard nor external components still returns 404.
- A page may be configured with external components without a Grid.
- The backend resolves the current page permissions using the authenticated user; external metadata does not grant data access.
- The browser loads only active registry entries and requires SRI.
- The Web Component runs in the same browser origin and is **not a security sandbox**. Use trusted code only. Use a separately isolated iframe when a hard isolation boundary is required.
- The dashboard uses the `dashboard_page` metadata row. The migration creates that row if it does not exist.


## Context Panel smoke test

The repository smoke-test script `SQL/seed_external_component_smoke_test.sql` registers the independent `PULSAR_HELLO_CARD` module and places it in the Context Panel of `page_t_cln_project_grid`. It also removes only this smoke-test component's previous Dashboard placement; other configured Dashboard and page placements are preserved.

Run the script after the external component runtime migration and the module deployment. Open the Project page (`page_t_cln_project_grid`), then open or pin its Context Panel. The card should render below the Cartable panel entries. Clicking its button dispatches `pulsar-action`; the Context Panel host reports the event in the browser console with the `ContextPanel: external component event` prefix.

This test exercises the page runtime resolution, PANEL placement filtering, Context Panel visibility, module loading, SRI validation, and Custom DOM event forwarding. It does not require a selected Grid record for the Web Component itself.


## Placement Manager

Placement metadata can now be maintained through the authenticated PULSAR page at `/external-components`; routine placement changes no longer require direct JSONB edits.

The manager is registered as the internal metadata page `page_external_component_manager` with page type `S`, keeping it out of ordinary `O`/`RG` navigation. The migration creates this `dynamic_page` row. The Dashboard exposes a shortcut only to users with update access. Access is controlled through the existing `pulsar.t_page_usracc` mechanism:

- `c_page_view = true` is required to read the manager catalog and placements.
- `c_page_update = true` is additionally required to save placement changes.
- Grant these permissions to the intended administrators through the existing PULSAR page-access workflow. The manager does not grant itself access.

The manager API exposes the registered component catalog and available dynamic pages, then reads or replaces the selected page's `c_external_components` array. The API validates active registry references, placement values, Dashboard/page consistency, slot uniqueness, ordering values, JSON object fields, and event names.

Each read returns a SHA-256 revision of the canonical placement array. A save must submit the revision it originally read. If another administrator has changed the metadata in the meantime, the API returns HTTP 409 instead of silently overwriting the newer configuration.

Supported operations in the manager:

1. Select a target dynamic page, including `dashboard_page`.
2. Add, edit, enable/disable, or remove a placement.
3. Choose `PAGE`, `PANEL`, or `DASHBOARD` (Dashboard is restricted to `dashboard_page`).
4. Set slot, display order, HTML attributes, JavaScript properties, subscribed DOM events, and optional dimensions.

The manager changes placement metadata only. Registration, module URL, SRI, Custom Element tag, and registry activation remain trusted deployment operations in `pulsar.external_component_registry`; they are not editable through this placement UI.

Implementation files:

- `backend/external_components/routes.py` — authenticated catalog and placement management API.
- `frontend/src/pages/external_component_manager_page.vue` — placement editor.
- `frontend/src/router/index.js` — authenticated `/external-components` route.
- `SQL/pulsar.external_component_runtime.sql` — manager metadata page registration.
