# PULSAR Testing and Verification

**Document ID:** PULSAR-QA-001  
**Version:** 1.0  
**Date:** 2026-12-03  
**Status:** Repository test procedure

## 1. Purpose

This document defines the current test entry points and a practical verification sequence for PULSAR. It distinguishes automated tests from checks that require a running database, browser, or manually configured user access.

A successful unit-test run does not prove that the complete application, database schema, permissions, or every dynamic page works.

## 2. Test locations

The reviewed repository contains:

- `backend/tests/`: backend-focused tests for areas such as grid personalization, panel function parameter binding, and report filter SQL grammar.
- `tests/`: repository-level tests, including Colony development guidance tests.

Test files should remain close to the subsystem they verify unless they require repository-level imports or integration context.

## 3. Backend test suite

From the repository's `backend/` directory, with the backend virtual environment active:

```bash
cd backend
./venv/bin/python -m pytest tests -v
```

This command runs tests under `backend/tests/`.

If pytest is not installed in the virtual environment, install the test tools there:

```bash
./venv/bin/python -m pip install pytest pytest-asyncio
```

Do not add test-only packages to the runtime dependency manifest unless the project explicitly adopts that policy. A dedicated development requirements file may be introduced in a separate change.

## 4. Repository-level tests

From the repository root:

```bash
./backend/venv/bin/python -m pytest tests -v
```

This runs repository-level tests under the root `tests/` directory, using the backend virtual environment.

## 5. Frontend verification

From `frontend/`:

```bash
npm install
npm run build
```

The build verifies frontend compilation and bundling. It is not a substitute for browser-based functional testing.

Start the development server for manual UI verification:

```bash
npm run dev
```

## 6. Runtime smoke checks

After PostgreSQL, backend, and frontend are running:

1. Confirm the backend health endpoint responds.
2. Confirm there are no backend startup exceptions.
3. Confirm dynamic route registration completes.
4. Sign in with a development account.
5. Open a page for which the account has access.
6. Verify page runtime and component configuration load.
7. Verify grid list/view operations.
8. Verify form insert/update operations.
9. Verify file upload only on a configured binary field.
10. Verify panel function execution only for an authorized function and valid parameter bindings.
11. Verify denied access is rejected by the backend, not merely hidden by the UI.

## 7. Targeted verification: multipart forms

Multipart requests require `python-multipart` in the exact Python environment running Uvicorn.

Check:

```bash
cd backend
./venv/bin/python -m pip show python-multipart
./venv/bin/python -c "import sys, multipart; print(sys.executable); print(multipart.__file__)"
```

After installing a missing package, restart Uvicorn and test a form update that uses the multipart request path. Confirm both the HTTP response and the persisted database record.

If parsing still fails, inspect the complete backend traceback and confirm that the backend process uses the same interpreter shown by the verification command.

## 8. Database verification

Database-dependent verification must use a development/test database, not production data.

For each database change:

- Confirm the target schema and object names.
- Review prerequisites and the current database state.
- Apply only the required SQL script.
- Verify object definitions and metadata after execution.
- Test both expected success and relevant failure paths.
- Record whether the operation was run against a disposable test database or a shared development database.

The repository currently does not declare a unified migration runner or a single all-in-one schema bootstrap. SQL scripts must therefore be applied deliberately.

## 9. Evidence reporting

A verification report should include:

| Item | Required evidence |
|---|---|
| Source | Branch and relevant file paths. |
| Environment | Python interpreter/virtual environment, Node version, and database target class (local/test/shared); never disclose credentials. |
| Change | Behavior changed and behavior intentionally preserved. |
| Automated tests | Exact command and pass/fail summary. |
| Manual tests | Page/component, operation, and observed result. |
| Database | Scripts applied and object/data checks performed. |
| Limitations | Tests not run, missing setup, and unresolved assumptions. |

Never state that a test passed unless it was actually executed and its result observed. Source inspection, compilation, unit tests, integration tests, and manual verification are different evidence levels.

## 10. GB verification cycle

Apply the GB-22 cycle:

1. **Principle:** identify the rule or requirement.
2. **Test:** define a reproducible check.
3. **Observation:** capture the actual result.
4. **Correction:** change only what the evidence justifies.
5. **Re-test:** verify the correction and relevant regression paths.

This procedure also enforces GB-07, GB-08, GB-09, GB-17, and GB-20.
