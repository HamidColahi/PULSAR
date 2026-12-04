# PULSAR Function Onboarding Manager

- Component: PULSAR Function Onboarding Manager (P-FOM)
- Status: Read-only validation, Support & Feedback developer handoff, and reviewed transactional insertion of missing required Panel parameter bindings implemented. Automated metadata generation, structured developer-response application, binding replacement, and P-FOM checkpoints are not yet implemented.
- Branch: `feature/colony-deterministic-guidance`
- Date: 2026-12-04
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

The validation endpoint is read-only. The separate binding-application endpoint performs only the explicitly reviewed inserts described below. Neither endpoint executes the selected PostgreSQL Function.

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

1. Deploy the backend code.
2. Apply `SQL/function_onboarding_permission.sql`.
3. Grant `FUNCTION.ONBOARDING.MANAGE` to trusted developers through the existing Permission Manager.
4. Ensure the developer has active view access to the page hosting the Function Definitions Grid.
5. Pull the branch and build the frontend.
6. Select a Function row and run validation.

## 6. Parameter Binding application

The validation response includes `binding_targets` for existing Panel placements. Each target identifies the Cartable, Panel type/state, and required input parameters that lack an active binding.

The Function Onboarding dialog lets the authorized user select a target Cartable, configure every missing required binding, and optionally add bindings for optional parameters when desired. The initial editor supports all six existing source types: `SELECTED_RECORD`, `PARENT_RECORD`, `RUNTIME_CONTEXT`, `PROFILE`, `STATIC`, and `USER_INPUT`. Source paths are explicit; the system does not infer a field from the Function parameter name. Optional parameters may remain unbound so PostgreSQL defaults can apply.

The apply endpoint is `POST /functions/onboarding/bindings/apply`. It is insert-only by design: identical active records are idempotently reported as unchanged, while conflicting or inactive existing records require manual review. A successful apply is followed by a fresh validation run. No Function execution is performed.

## 7. Validation response

The validation response includes:

- `status`: `INVALID`, `NEEDS_DEVELOPER_INPUT`, or `READY_FOR_REVIEW`.
- `checks`: machine-readable validation results.
- `developer_questions`: explicit unresolved decisions.
- `execution_performed`: always `false`.
- `database_mutations_performed`: always `false` for validation. The separate apply endpoint reports whether it inserted binding rows.

## 8. Next implementation stages

1. Define a structured developer response contract and validate responses received through Support & Feedback.
2. Generate a proposed Cartable Panel configuration from approved developer decisions when no Panel placement exists.
3. Add controlled, explicitly approved replacement/deactivation of existing parameter bindings.
4. Generate output configuration proposals from approved developer decisions.
5. Add P-FOM-specific workflow checkpoints and structured developer-response application.
6. Run non-executing runtime readiness checks.
7. Add controlled test execution only where the Function's side-effect contract and environment permit it.
8. Produce a final evidence-backed readiness report.

## 9. English–Persian glossary

- Function Onboarding — آماده‌سازی فانکشن
- Contract Validation — اعتبارسنجی قرارداد
- Developer Input — اطلاعات موردنیاز از تیم توسعه
- Parameter Binding — اتصال پارامتر به منبع داده
- Read-only Validation — اعتبارسنجی فقط‌خواندنی
- Readiness Report — گزارش آمادگی
