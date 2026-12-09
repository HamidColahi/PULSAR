# PULSAR Function Onboarding Manager

- Component: PULSAR Function Onboarding Manager (P-FOM)
- Status: Read-only validation, deterministic SQL-backed Output Configuration synchronization, explicit-metadata Panel Binding provisioning, reviewed manual binding application, and Support & Feedback developer handoff implemented. Database deployment and runtime verification of `fn_sync_function_output_config` remain pending. Structured developer-response application, binding replacement, and P-FOM checkpoints are not yet implemented.
- Branch: `feature/colony-deterministic-guidance`
- Date: 2026-12-09
- Governing standards: PULSAR Golden Basics GB-01–GB-24 and PULSAR Development Manifest.

## 1. Purpose

P-FOM is an engineering workflow for preparing registered PostgreSQL Functions for use through PULSAR Cartable Panels. It is not a Panel Function and must not execute the selected Function as part of discovery or validation.

The initial entry point is the Function Onboarding action in the generic page toolbar. It becomes available after a selected Grid row exposes the registered Function identity and Product Backlog ID. The action is available only to users with the system-scoped `FUNCTION.ONBOARDING.MANAGE` permission. It reuses `generic_page.vue` and does not add a page-specific Grid or hard-coded page key.

## 2. Initial implementation

The first stage exposes:

- `POST /functions/onboarding/validate`
- Registry inspection from `pulsar.t_function_definition`.
- PostgreSQL catalog inspection from `pg_catalog.pg_proc`.
- Contract comparison for parameter names, types, defaults, and return type.
- Function comment validation in accordance with the NewFunc lifecycle.
- Registry description/documentation checks.
- Active output configuration inspection.
- Existing Cartable Panel and parameter binding inspection.
- Missing required binding discovery for each existing Panel placement.
- A reviewed binding editor for explicit source selection and insertion into `t_cartable_panel_function_parameter`.
- Current user's Function renderer grant status.
- Structured validation checks and developer questions.

The endpoint requires authenticated page-view access and the system permission `FUNCTION.ONBOARDING.MANAGE`.

## 3. Safety boundary

The validation endpoint is read-only. The separate provisioning endpoint creates only deterministic output configurations and bindings whose source is explicitly declared in parameter metadata. The reviewed binding-application endpoint remains available for developer-approved mappings not yet declared in metadata. No endpoint executes the selected PostgreSQL Function.

The binding-application endpoint:

- Requires the source-page view access, target Cartable view access, and `FUNCTION.ONBOARDING.MANAGE` permission.
- Requires an existing active `FUNCTION` Panel entry; it does not create a Panel entry.
- Accepts only declared `IN` or supported `VARIADIC` parameters and validates each explicit source type/path.
- Requires all missing required parameters to be configured before applying.
- Inserts missing rows into `t_cartable_panel_function_parameter` in one database transaction.
- Treats an identical active binding as unchanged and refuses to overwrite a different or inactive existing binding.
- Records `log_user`, `log_ip`, and `log_state` audit values.
- Does not create or update Cartable Panel rows or output configurations.
- Does not grant Function or page permissions.
- Does not change Function lifecycle state or activation.

A Function with missing or ambiguous catalog identity is blocked. PostgreSQL overloads are not supported by the current Function registry identity model.

## 4. Developer input

The initial report identifies decisions that cannot be safely inferred from catalog metadata, including:

- The target host Cartable page.
- Parameter source mappings for each Panel context.
- Output presentation choices when no compatible output configuration exists.
- Missing Function comment, description, or documentation.

These questions are returned as structured `developer_questions`. The user can submit them through the existing Support & Feedback workflow. P-FOM stores its workflow identity and compact validation context in `t_support_request.page_context`, then retrieves the formal response through the existing support request detail API. The existing support tables and inbox are reused; no parallel developer-request tables are introduced.

Support requests are asynchronous formal reports, not chat sessions. The current support model allows one formal response per request. A new request can be created after the previous request is closed. Durable P-FOM-specific checkpoints and automated interpretation/application of developer responses remain future stages.

## 5. Deployment

1. Apply prerequisite Function registry, output configuration, Panel binding, and metadata synchronization SQL objects.
2. Apply `SQL/pulsar.fn_sync_function_output_config.sql`; it installs and registers the synchronizer as `DRAFT`/inactive, seeds its own JSON output configuration, and adds its parameter binding only when the existing active Function Definitions Panel is present. It does not create a Panel or grant permissions.
3. Apply `SQL/function_output_config_sync_translations.sql`.
4. Apply `SQL/function_onboarding_permission.sql` and `SQL/function_onboarding_translations.sql`.
5. Grant `FUNCTION.ONBOARDING.MANAGE` to trusted developers through the existing Permission Manager.
6. Ensure the developer has active view access to the page hosting the Function Definitions Grid.
7. Pull the branch and build the frontend.
8. Select a Function row and run validation.

## 6. Parameter Binding application

The validation response includes `binding_targets` for existing Panel placements. Each target identifies the Cartable, Panel type/state, and required input parameters that lack an active binding.

The Function Onboarding dialog lets the authorized user select a target Cartable, configure every missing required binding, and optionally add bindings for optional parameters when desired. The initial editor supports all six existing source types: `SELECTED_RECORD`, `PARENT_RECORD`, `RUNTIME_CONTEXT`, `PROFILE`, `STATIC`, and `USER_INPUT`. Source paths are explicit; the system does not infer a field from the Function parameter name. Optional parameters may remain unbound so PostgreSQL defaults can apply.

The apply endpoint is `POST /functions/onboarding/bindings/apply`. It is insert-only by design: identical active records are idempotently reported as unchanged, while conflicting or inactive existing records require manual review. A successful apply is followed by a fresh validation run. No Function execution is performed.

## 7. Automatic provisioning

The provisioning endpoint is `POST /functions/onboarding/provision`. It is a separate, permission-checked operation; validation itself remains read-only. The Function Onboarding dialog exposes an explicit **Apply automatic setup** action and refreshes validation after provisioning.

### Output Configuration rules

Provisioning reads `t_function_definition.output_definition` and creates a single active default configuration only when the output can be mapped deterministically:

| Output contract | Output type | Renderer | Presentation |
|---|---|---|---|
| `kind=document`, `data_type=json/jsonb` | `json` | `json-view` | `json` |
| `kind=collection`, `data_type=record/table` | `table` | `data-grid` | `table` |
| `kind=collection`, known PostgreSQL scalar element type | `json` | `json-view` | `json` |
| `kind=scalar` | `value` | `json-view` | `value` |

The generated `config_code` and `config_group` are deterministic and function-scoped. Existing active default configurations are preserved. When active configurations exist but none is default, provisioning creates a separate default configuration rather than modifying existing rows. Unknown custom collection types, unsupported, or void output contracts are reported as unresolved and are not guessed. Scalar `SETOF` outputs use JSON presentation because the table renderer requires object rows. A conflicting existing deterministic code is preserved and reported.

### Canonical SQL Output Configuration synchronization

`pulsar.fn_sync_function_output_config(text)` is the canonical database implementation for deterministic Output Configuration provisioning. It reads the registered `output_definition`, resolves only the supported profiles in the table above, and returns `CREATED`, `UNCHANGED`, or `UNRESOLVED` with structured details. It does not execute the target Function, modify its lifecycle state, or overwrite existing configurations.

`POST /functions/onboarding/provision` delegates its Output Configuration stage to this SQL function; the Python endpoint no longer maintains a second independent profile-to-configuration insert path. The endpoint retains responsibility for permission checks, contract verification, and explicit Panel Binding provisioning.

The SQL deployment file also registers its own source from `pg_get_functiondef`, adds an English `COMMENT ON FUNCTION`, and starts the registry entry in `DRAFT` with `is_active = FALSE`. A self-output configuration is seeded so the synchronizer can render its own JSON result. Its Panel parameter binding is inserted only if the existing active `page_t_function_definition_grid` Function Panel is already present. No Panel, access grant, or Function activation is created.

See [Function Output Configuration Synchronizer](./FUNCTION-OUTPUT-CONFIG-SYNC.md) for the implementation trace and verification checklist.

### Explicit Panel Binding metadata

A parameter may declare a `panel_binding` object inside its `parameter_definition` entry. `fn_sync_function_parameters` preserves this developer-authored object by parameter name when it refreshes the database signature metadata, so a source-code synchronization does not silently erase the binding policy. For example:

```json
{
  "name": "p_project_id",
  "type": "bigint",
  "mode": "IN",
  "required": true,
  "panel_binding": {
    "source_type": "SELECTED_RECORD",
    "source_path": "c_project_id",
    "binding_options": {}
  }
}
```

Supported source types are `SELECTED_RECORD`, `PARENT_RECORD`, `RUNTIME_CONTEXT`, `PROFILE`, `STATIC`, and `USER_INPUT`. `STATIC` declarations use `static_value` instead of `source_path`. Profile paths are restricted to the supported profile fields. The Function parameter name is never used to infer a source path.

For each existing active `FUNCTION` Panel placement, provisioning inserts only declared bindings. Required input parameters without declarations or an existing active binding are returned in `panel_bindings.unresolved`; an existing active binding without a metadata declaration is preserved and reported as unchanged. Optional parameters without a declaration or existing binding remain unbound so PostgreSQL defaults can apply. Existing identical active rows are reported as unchanged. Different or inactive existing rows are never overwritten and are reported for manual review. Non-FUNCTION and inactive Panel entries are not modified.

### Idempotency and transaction boundary

Provisioning uses deterministic configuration identifiers, conflict-safe inserts, post-insert verification, and one transaction. Repeating the operation does not create duplicate configurations or bindings, change valid existing rows, replace conflicting values, activate the Function, or execute it. The response separately reports `created`, `unchanged`, and `unresolved` items for output configurations and Panel bindings.

## 8. Validation response

The validation response includes:

- `status`: `INVALID`, `NEEDS_DEVELOPER_INPUT`, or `READY_FOR_REVIEW`.
- `checks`: machine-readable validation results.
- `developer_questions`: explicit unresolved decisions.
- `execution_performed`: always `false`.
- `database_mutations_performed`: always `false` for validation. The separate `/provision` and `/bindings/apply` endpoints report their own mutations.

## 9. Next implementation stages

1. Define a structured developer response contract and validate responses received through Support & Feedback.
2. Generate a proposed Cartable Panel configuration from approved developer decisions when no Panel placement exists.
3. Add controlled, explicitly approved replacement/deactivation of existing parameter bindings.
4. Extend deterministic profiles only for additional renderers and presentation contracts that have explicit runtime support.
5. Add P-FOM-specific workflow checkpoints and structured developer-response application.
6. Run non-executing runtime readiness checks.
7. Add controlled test execution only where the Function's side-effect contract and environment permit it.
8. Produce a final evidence-backed readiness report.

## 10. English–Persian glossary

- Function Onboarding — آماده‌سازی فانکشن
- Contract Validation — اعتبارسنجی قرارداد
- Developer Input — اطلاعات موردنیاز از تیم توسعه
- Parameter Binding — اتصال پارامتر به منبع داده
- Read-only Validation — اعتبارسنجی فقط‌خواندنی
- Readiness Report — گزارش آمادگی


## Runtime Panel Binding Provisioning — 2026-12-10

Function Onboarding's explicit `panel_binding` metadata is now consumed by Panel runtime preparation.

- `POST /functions/prepare` runs after a Function Panel is opened and before USER_INPUT metadata is loaded.
- The endpoint rechecks the authenticated user's active Function grant, active Cartable Panel placement, and host-page access.
- Missing bindings are inserted only when the Function parameter explicitly declares a valid `panel_binding`.
- Identical active bindings remain unchanged. Inactive or conflicting rows are never overwritten or reactivated.
- `GET /functions/metadata` remains read-only.
- `POST /functions/execute` repeats the provisioning check defensively before resolving parameter values.
- Required parameters without explicit declarations remain unresolved. Optional parameters remain eligible for PostgreSQL defaults.

Provisioning is idempotent and uses the existing composite key, conflict-safe insertion, persisted-row verification, and transaction-local audit user context. It does not create Panel placements, grant permissions, activate Functions, or execute a Function during preparation.
