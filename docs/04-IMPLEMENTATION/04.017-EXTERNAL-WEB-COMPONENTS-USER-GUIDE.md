# External Web Components in PULSAR

**Document ID:** PULSAR-IMPL-EWC-001  
**Version:** 1.1  
**Date:** 2026-12-10  
**Status:** Runtime implemented; Context Panel smoke test verified; placement manager implemented and awaiting local verification  
**Scope:** Architecture, registration, configuration, integration, and operation of external Web Components  
**Governing standards:** PULSAR Golden Basics (GB-01–GB-24) and PULSAR Development Manifest  
**Canonical language:** English  
**Related implementation:** [External Web Component Runtime](./EXTERNAL-WEB-COMPONENT-RUNTIME.md)  
**Persian companion:** [کامپوننت‌های وب خارجی در پالسار](./../fa/04-پیاده‌سازی/کامپوننت‌های-وب-خارجی.md)

## 1. Purpose

PULSAR supports independently developed browser components through the standard **Web Components / Custom Elements** platform. A component can be deployed as a JavaScript ES module and integrated into PULSAR through metadata. The host application does not need a dedicated Vue component or a page-specific implementation for each external component.

This capability allows teams to build and evolve isolated UI features using their preferred browser-compatible technology while PULSAR retains responsibility for placement, runtime resolution, trusted module registration, and host integration.

This document describes the implemented contract and the operational steps required to use it. It does not define a privileged backend action bridge or a sandbox for third-party code.

## 2. Capability and implementation status

The runtime currently supports these placement values:

| Placement | Host location | Resolution source |
|---|---|---|
| `PAGE` | Dynamic page content | The page's `pulsar.dynamic_page.c_external_components` metadata |
| `PANEL` | The page's Context Panel | The same page metadata; rendered by `context_panel.vue` |
| `DASHBOARD` | Authenticated workspace dashboard | The `dashboard_page` metadata row |

The following behavior is implemented:

- Registry-based component identity and module URL resolution.
- Page-level placement metadata, including enabled state, order, slot, attributes, properties, events, and optional dimensions.
- ES module loading with Subresource Integrity (SRI).
- Custom Element registration verification.
- Assignment of configured JavaScript properties and PULSAR runtime/page context.
- Forwarding of explicitly configured Custom DOM events to the Vue host.
- Page runtime resolution behind authenticated page access checks.
- Dashboard runtime resolution for authenticated users.

**Verified evidence:** The independent `PULSAR_HELLO_CARD` component was moved off the Dashboard and configured in the Context Panel of `page_t_cln_project_grid`. The user opened the Project page, displayed the Context Panel, activated the card, and observed the `pulsar-action` event in the browser console:

```text
ContextPanel: external component event
{
  componentKey: 'PULSAR_HELLO_CARD',
  eventName: 'pulsar-action',
  detail: { ... }
}
```

This confirms the tested PANEL path, module loading, component mounting, and event forwarding in the user's environment. It does not imply that every possible external module or placement has been independently tested.

## 3. Architectural model

The capability has four distinct responsibilities:

1. **External module:** Implements the UI using the browser's Custom Elements API. It does not need to import Vue or PULSAR frontend internals.
2. **Component registry:** `pulsar.external_component_registry` is the trusted catalog of component keys, tag names, module URLs, integrity hashes, and activation state.
3. **Page placement metadata:** `pulsar.dynamic_page.c_external_components` declares where and how a registered component is used.
4. **PULSAR runtime host:** The backend resolves active registry entries for the requested page. The Vue host loads the module, mounts the Custom Element, supplies context, and forwards configured events.

The registry is the authority for executable module identity and location. A page placement references a `component_key`; it does not supply an arbitrary executable URL.

### 3.1 Runtime trace

For a page placement, the runtime flow is:

1. The user opens a dynamic page.
2. The frontend requests the page runtime for its `page_key`.
3. The backend authenticates the user and checks active page access in `pulsar.t_page_usracc`.
4. The backend reads the page's external placement metadata and joins each enabled placement to an active registry entry.
5. The frontend routes `PAGE` placements to the page content host and `PANEL` placements to the Context Panel host.
6. The host validates the module URL and SRI metadata, loads the ES module, and verifies that the expected Custom Element has been registered.
7. The host creates the element, applies configured attributes and properties, supplies `runtimeContext` and `pageContext`, and subscribes to configured events.
8. The Custom Element dispatches a DOM event; the host emits a Vue component event for diagnostics or application-level integration.

The Dashboard uses the authenticated `/dashboard-runtime` resolver and the `dashboard_page` metadata row.

## 4. Register an external component

Every component must be registered before it can be placed on a page.

The registry is:

`pulsar.external_component_registry`

Its key fields are:

| Field | Responsibility |
|---|---|
| `component_key` | Stable metadata identifier referenced by page placements |
| `tag_name` | Custom Element name, for example `sales-kpi-widget` |
| `module_url` | Approved HTTPS or safe same-origin root-relative ES module URL |
| `integrity` | SRI digest for the deployed module |
| `c_state` | Registry activation state; only `active` entries are resolved |
| `c_description` | Human-readable component description |

Example:

```sql
INSERT INTO pulsar.external_component_registry
    (component_key, tag_name, module_url, integrity, c_state, c_description)
VALUES
    (
        'SALES_KPI_WIDGET',
        'sales-kpi-widget',
        '/external-components/sales-kpi-widget.js',
        'sha384-REPLACE_WITH_REAL_BASE64_DIGEST',
        'active',
        'Sales KPI Web Component'
    )
ON CONFLICT (component_key) DO UPDATE
SET
    tag_name = EXCLUDED.tag_name,
    module_url = EXCLUDED.module_url,
    integrity = EXCLUDED.integrity,
    c_state = EXCLUDED.c_state,
    c_description = EXCLUDED.c_description;
```

Replace the example key, tag, URL, and digest with the values for the deployed component. Use a digest calculated from the exact deployed JavaScript file.

### 4.1 Module URL rules

The runtime accepts:

- An HTTPS URL; or
- A safe same-origin root-relative path, such as `/external-components/sales-kpi-widget.js`.

Unsafe forms such as protocol-relative URLs, dot-traversal paths, and root-relative URLs with query strings or fragments are rejected by the URL validation contract. Do not use HTTP URLs.

### 4.2 Generate the SRI digest

For a SHA-384 digest on macOS:

```bash
openssl dgst -sha384 -binary path/to/component.js | openssl base64 -A
```

Store the result with the algorithm prefix:

```text
sha384-<BASE64_DIGEST>
```

The digest must match the exact deployed file bytes. Recalculate it whenever the module changes. A stale digest prevents successful module loading.

## 5. Implement the Custom Element

A component must register its tag synchronously while its ES module is evaluated. The tag must match the registry's `tag_name`.

Minimal example:

```javascript
class SalesKpiWidget extends HTMLElement {
  connectedCallback() {
    this.render()
  }

  set runtimeContext(value) {
    this._runtimeContext = value
    this.render()
  }

  set pageContext(value) {
    this._pageContext = value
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

The example is intentionally small. Production components should manage their own rendering lifecycle, accessibility, responsive behavior, cleanup, and internal state. Shadow DOM may be used to isolate component styles, but it does not provide a security boundary.

### 5.1 Component input contract

The host supplies values through JavaScript properties:

- Every entry in placement `properties` is assigned to the element when its property name matches the host's accepted identifier format.
- `runtimeContext` receives a shallow copy of the runtime context passed by the PULSAR host.
- `pageContext` currently contains:
  - `pageKey`: the page key associated with the placement.
  - `placement`: the placement value, such as `PANEL`.

Do not assume that every page-specific business record is included in `runtimeContext`. Only consume context fields that the host actually supplies and that the component is authorized to use.

### 5.2 Custom DOM events

A component can dispatch a configured event:

```javascript
this.dispatchEvent(new CustomEvent('refresh-requested', {
  bubbles: true,
  composed: true,
  detail: {
    reason: 'user-action'
  }
}))
```

The event name must be included in the placement's `events` array. The host forwards it as a Vue event with this payload shape:

```javascript
{
  componentKey: 'SALES_KPI_WIDGET',
  eventName: 'refresh-requested',
  detail: {
    reason: 'user-action'
  }
}
```

Events currently provide an observable integration signal. They do **not** automatically execute SQL, call privileged backend functions, bypass authorization, or grant access to data. Any future action bridge must be an explicit, separately authorized PULSAR API contract.

## 6. Configure a placement

Placements are stored in the JSONB column:

`pulsar.dynamic_page.c_external_components`

A placement references a registered `component_key`.

Example PANEL placement:

```sql
UPDATE pulsar.dynamic_page
SET c_external_components = COALESCE(c_external_components, '[]'::jsonb)
    || jsonb_build_array(
        jsonb_build_object(
            'component_key', 'SALES_KPI_WIDGET',
            'placement', 'PANEL',
            'slot', 'sales-kpi-panel',
            'ordering_index', 20,
            'enabled', true,
            'attributes', jsonb_build_object(
                'aria-label', 'Sales KPI'
            ),
            'properties', jsonb_build_object(
                'period', 'month'
            ),
            'events', jsonb_build_array('refresh-requested'),
            'min_height', '180px'
        )
    )
WHERE page_key = 'page_sales_dashboard';
```

This is an illustrative insert-by-append example. Before applying it, check whether the same component/slot placement already exists. For repeatable deployment scripts, remove or replace only the intended placement and preserve all unrelated entries. Do not overwrite the complete JSON array when other placements must remain.

### 6.1 Placement fields

| Field | Required | Meaning |
|---|---:|---|
| `component_key` | Yes | Registered component identity |
| `placement` | Yes | `PAGE`, `PANEL`, or `DASHBOARD` |
| `slot` | Recommended | Stable identity for this placement |
| `ordering_index` | No | Display order; defaults to 1000 |
| `enabled` | No | Whether the placement is active; defaults to true |
| `attributes` | No | Primitive HTML attributes |
| `properties` | No | JavaScript properties assigned to the element |
| `events` | No | Custom DOM events subscribed to by the host |
| `height` | No | Optional host height |
| `min_height` | No | Optional host minimum height |

For Dashboard placement, configure the `dashboard_page` row and use `DASHBOARD`. For page content use `PAGE`. For the page's Context Panel use `PANEL`.

## 7. Context Panel usage

To display a component in a page's Context Panel:

1. Register the module in `pulsar.external_component_registry`.
2. Add an enabled placement with `placement = 'PANEL'` to the target page's `c_external_components`.
3. Confirm the target page has a valid `page_key` and the user has page-view access.
4. Open the page and open or pin its Context Panel.
5. Confirm that the component appears below the Cartable Panel entries.
6. Activate the component's test interaction and inspect the browser console for the forwarded event.

The Context Panel can contain the external component independently of a selected Grid record. This does not imply that the component has access to a selected record; such data must be explicitly supplied through an approved context contract.

### 7.1 Verified PULSAR smoke test

The repository smoke-test script is:

`SQL/seed_external_component_smoke_test.sql`

It registers `PULSAR_HELLO_CARD`, removes that component's previous Dashboard placement, and places it in the Context Panel of:

`page_t_cln_project_grid`

After applying the script, open the Project page and its Context Panel. Clicking the card button dispatches `pulsar-action`. The host logs the event with the prefix:

```text
ContextPanel: external component event
```

The script preserves unrelated placements. It is a test fixture, not a production component deployment template.

## 8. Security and authorization boundaries

The following boundaries are mandatory:

- **Trusted code only:** A Web Component executes JavaScript in the PULSAR browser origin. It is not a sandbox and can access browser capabilities available to same-origin code.
- **Registry-controlled executable source:** Page metadata references a registry key. It must not be used to inject arbitrary module URLs.
- **SRI:** The host requires an integrity value and loads the module with Subresource Integrity.
- **Authenticated page runtime:** The page runtime checks the authenticated user and active page access in `pulsar.t_page_usracc` before returning page runtime metadata.
- **No permission inheritance:** A placement does not grant page, data, or Function permissions. Backend APIs must enforce their own authorization for every protected operation.
- **No implicit action bridge:** Forwarded DOM events are notifications, not authorization tokens or privileged commands.
- **No secrets in metadata:** Do not put credentials, private tokens, or sensitive server-side configuration in attributes or properties.
- **Review deployment changes:** Treat registry URL, integrity, tag, and activation changes as executable-code deployment changes.

If a hard isolation boundary is required for untrusted code, use a separately designed and sandboxed iframe integration rather than this same-origin Custom Element runtime.

## 9. Troubleshooting

| Symptom | Likely area to inspect |
|---|---|
| Component does not appear | Confirm the page key, placement value, `enabled`, registry key, and Context Panel visibility. |
| Page runtime returns 403 | Confirm authenticated user access to the target page in `t_page_usracc`. |
| Page runtime returns 404 | Confirm that the page has standard components or at least one valid enabled external placement. |
| Module loading/integrity error | Confirm the URL is allowed, the file is reachable, and the SRI digest matches the deployed bytes. |
| Custom Element registration error | Confirm the module calls `customElements.define()` synchronously and uses the exact registered tag name. |
| Properties are missing | Confirm property names and values in placement metadata and implement matching setters/properties in the Custom Element. |
| Event is not forwarded | Confirm the event name is in the placement's `events` array and the dispatched event bubbles and is composed where required. |
| Event arrives but no backend action occurs | This is expected: event forwarding alone does not invoke privileged backend actions. Implement a separately authorized API integration if required. |

Use the browser console and the Network panel to distinguish metadata resolution, module loading, element registration, and event-forwarding failures. Record the exact error and page key before changing configuration.

## 10. Operational lifecycle

A repeatable component lifecycle is:

1. Develop and review the standalone Custom Element.
2. Deploy the immutable or versioned JavaScript module.
3. Calculate the SRI digest from the deployed file.
4. Register or update the trusted component registry entry.
5. Configure the placement on the intended page.
6. Verify authenticated page access and placement visibility.
7. Test rendering, properties, context, events, and failure behavior.
8. Update the documentation and deployment record.
9. To retire a component, disable its placements and then deactivate the registry entry when no active placement requires it.

When changing module content, publish the matching SRI digest. Avoid replacing a deployed file in place while retaining an old integrity value.

## 11. Limitations and future work

The current implementation does not provide:

- A sandbox for external JavaScript.
- Automatic access to arbitrary selected Grid records or business data.
- A privileged event-to-backend-action bridge.
- A component marketplace or automatic version negotiation.
- Automatic version negotiation or dependency isolation between modules.

These are future capabilities and must not be treated as implemented behavior. Any extension must preserve the registry trust boundary, explicit authorization, metadata-driven placement, and existing PULSAR responsibilities.

## 12. English–Persian glossary

| English term | Persian equivalent |
|---|---|
| Web Component | کامپوننت وب |
| Custom Element | عنصر سفارشی |
| External Component | کامپوننت خارجی |
| Component Registry | رجیستری کامپوننت |
| Placement | محل استقرار |
| Context Panel | پنل زمینه |
| Runtime | محیط اجرا |
| Runtime Context | زمینه زمان اجرا |
| Page Context | زمینه صفحه |
| ES Module | ماژول ES |
| Subresource Integrity (SRI) | یکپارچگی منبع فرعی |
| Custom DOM Event | رویداد سفارشی DOM |
| Same-origin | هم‌مبدأ |
| Trust Boundary | مرز اعتماد |
| Authorization | مجوزدهی |
| Smoke Test | آزمون اولیه عملیاتی |

## 13. Related source files

- `SQL/pulsar.external_component_runtime.sql` — database migration and registry.
- `SQL/seed_external_component_smoke_test.sql` — verified Context Panel smoke-test configuration.
- `backend/core/page_runtime.py` — authenticated page and Dashboard runtime resolution.
- `frontend/src/components/common/ExternalWebComponent.vue` — generic Custom Element host.
- `frontend/src/components/panels/context_panel.vue` — PANEL placement host.
- `frontend/src/components/pages/dynamic_page.vue` — dynamic page integration.
- `frontend/src/components/pages/generic_page.vue` — Context Panel integration.
- `frontend/src/pages/dashboard_page.vue` — Dashboard integration.
- `backend/external_components/routes.py` — authenticated placement manager API.
- `frontend/src/pages/external_component_manager_page.vue` — metadata-driven placement editor.
- `frontend/src/router/index.js` — authenticated manager route.
- `docs/04-IMPLEMENTATION/EXTERNAL-WEB-COMPONENT-RUNTIME.md` — runtime implementation details.

---

**Documentation status:** The Context Panel smoke test described in this document was executed successfully in the user's environment on 2026-12-10. Other integrations and future capabilities are not implied to have the same verification status.


## 14. Manage placements through the PULSAR UI

Use the External Component Manager instead of editing `c_external_components` manually:

1. Open `/external-components` while signed in.
2. Select the target page. The `dashboard_page` entry represents the workspace dashboard.
3. Select **Add Placement**, or edit an existing placement.
4. Choose an active registered component and its placement type:
   - `PAGE` — dynamic page content.
   - `PANEL` — Context Panel.
   - `DASHBOARD` — workspace dashboard; available only for `dashboard_page`.
5. Configure the slot identity, display order, enabled state, attributes, properties, events, and optional height values.
6. Save. The manager validates the metadata and updates the selected page.

The manager supports editing, enabling/disabling, and removing placement entries. It does not register JavaScript modules or edit registry security fields. Registering a new component, changing its module URL or SRI, and activating/deactivating its registry entry remain controlled deployment tasks.

### 14.1 Access control

The SQL migration registers the internal page `page_external_component_manager` with page type `S`, so it is not listed as an ordinary dynamic page in workspace navigation. The Dashboard shows the manager shortcut only to users with update access.

Grant the intended administrators active page access through PULSAR's existing page-access management:

- View access (`c_page_view`) is required to open and read the manager.
- Update access (`c_page_update`) is required to save changes.

The backend enforces these grants independently of the frontend route. Authentication alone does not grant management access.

### 14.2 Concurrent updates

The manager uses a revision hash for the placement array. If another administrator changes the same page after it has been loaded, the save is rejected with HTTP 409. Reload the selected page and reapply the intended change; do not retry using the stale revision.

### 14.3 Placement validation

The API rejects unknown or inactive registry keys, invalid placement values, duplicate component/placement/slot identities, invalid order values, malformed attributes/properties objects, and invalid event names. `DASHBOARD` is accepted only for `dashboard_page`; the dashboard metadata row accepts only `DASHBOARD` entries.

## 15. Updated implementation status

The placement manager API, authenticated frontend route, UI editor, manager metadata page, and documentation are implemented in the repository. The previously recorded Context Panel smoke test remains verified. The new manager UI/API workflow still requires execution of the updated SQL migration, assignment of manager page permissions, and local end-to-end testing before it can be marked verified.
