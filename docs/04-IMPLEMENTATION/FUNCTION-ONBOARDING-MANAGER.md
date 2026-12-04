# PULSAR Function Onboarding Manager

- Component: PULSAR Function Onboarding Manager (P-FOM)
- Status: Initial read-only validation stage implemented; metadata generation and developer-request persistence are not yet implemented.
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
- Current user's Function renderer grant status.
- Structured validation checks and developer questions.

The endpoint requires authenticated page-view access and the system permission `FUNCTION.ONBOARDING.MANAGE`.

## 3. Safety boundary

The validation endpoint is read-only. It does not:

- Execute the selected PostgreSQL Function.
- Create or update Cartable Panel rows.
- Create or update parameter bindings.
- Create or update output configurations.
- Grant Function or page permissions.
- Change Function lifecycle state or activation.

A Function with missing or ambiguous catalog identity is blocked. PostgreSQL overloads are not supported by the current Function registry identity model.

## 4. Developer input

The initial report identifies decisions that cannot be safely inferred from catalog metadata, including:

- The target host Cartable page.
- Parameter source mappings for each Panel context.
- Output presentation choices when no compatible output configuration exists.
- Missing Function comment, description, or documentation.

These questions are returned as structured `developer_questions`. Durable request/response sessions and resumable workflow checkpoints are a subsequent implementation stage.

## 5. Deployment

1. Deploy the backend code.
2. Apply `SQL/function_onboarding_permission.sql`.
3. Grant `FUNCTION.ONBOARDING.MANAGE` to trusted developers through the existing Permission Manager.
4. Ensure the developer has active view access to the page hosting the Function Definitions Grid.
5. Pull the branch and build the frontend.
6. Select a Function row and run validation.

## 6. Validation response

The response includes:

- `status`: `INVALID`, `NEEDS_DEVELOPER_INPUT`, or `READY_FOR_REVIEW`.
- `checks`: machine-readable validation results.
- `developer_questions`: explicit unresolved decisions.
- `execution_performed`: always `false`.
- `database_mutations_performed`: always `false`.

## 7. Next implementation stages

1. Persist developer requests and responses with ownership, audit, and resumable checkpoints.
2. Generate a proposed Panel configuration from approved developer decisions.
3. Validate generated metadata before any write.
4. Apply changes transactionally with explicit review/approval.
5. Run non-executing runtime readiness checks.
6. Add controlled test execution only where the Function's side-effect contract and environment permit it.
7. Produce a final evidence-backed readiness report.

## 8. English–Persian glossary

- Function Onboarding — آماده‌سازی فانکشن
- Contract Validation — اعتبارسنجی قرارداد
- Developer Input — اطلاعات موردنیاز از تیم توسعه
- Parameter Binding — اتصال پارامتر به منبع داده
- Read-only Validation — اعتبارسنجی فقط‌خواندنی
- Readiness Report — گزارش آمادگی
