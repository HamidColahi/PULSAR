# Missing Translation Runtime Warnings

**Status:** Implemented in the feature branch; local test and runtime verification pending.  
**Scope:** Detect missing page and field translations and register WARNING-level events through the existing Runtime Error Log.  
**Branch:** `feature/colony-deterministic-guidance`

## 1. Purpose

A missing translation must remain non-fatal to page rendering while becoming visible to the development team through the existing Runtime Error Log.

The translation dictionary remains the single source of truth. This feature does not create a second translation registry or alter translation item-code conventions.

## 2. Runtime behavior

The translation lookup contract remains `item_code + language_code`.

When a dictionary row is found:
- The stored `translated_text` is returned.
- No Runtime Error Log event is created.

When a dictionary row is not found:
- The API returns `item_code` as the existing safe fallback.
- The backend calls the shared `log_runtime_error` service.
- A `WARNING` event is inserted into `pulsar.t_error_log`.
- The canonical error definition is registered in `pulsar.t_error_message` using the existing logger behavior.

Runtime error metadata:

| Field | Value |
|---|---|
| `error_code` | `TRANSLATION_NOT_FOUND` |
| `severity` | `WARNING` |
| `error_type` | `MISSING_TRANSLATION` |
| `module_name` | `TRANSLATION` |
| `component_name` | `translation_dictionary` |
| `schema_name` | `pulsar` |
| `table_name` | `translation_dictionary` |
| `operation_name` | `LOOKUP` |

The `parameters` JSONB value contains the exact `item_code` and `language_code`. Developers can use these values to add the missing row to `pulsar.translation_dictionary`.

The warning is diagnostic only. Failure of the logging service must not interrupt translation lookup or page rendering; this guarantee is provided by the shared `log_runtime_error` implementation, which uses an independent session and contains its own failures.

## 3. Duplicate request control

The frontend translation composable caches both found translations and missing-key fallbacks by the pair `[language_code, item_code]` for the lifetime of the application session. Concurrent lookups for the same pair share one in-flight request.

Consequences:
- Repeated use of the same label during one session does not repeatedly call the translation endpoint.
- Switching language creates a distinct lookup.
- A network/API failure is not cached, so a later call can retry.
- A dictionary change made while the application is already open is reflected after the page/application reloads.

Each actual missing-translation API lookup creates one event row. Separate users, browser sessions, or backend requests can therefore create separate occurrences; this preserves the Runtime Error Log's occurrence-based model.

## 4. Architecture trace

| Layer | Responsibility | Source |
|---|---|---|
| UI translation caller | Requests a translation by item code and active language | Existing components using `useTranslation` |
| Frontend composable | Cache results and coalesce concurrent lookups | `frontend/src/composables/useTranslation.js` |
| Translation API | Query the dictionary and preserve item-code fallback | `backend/general/translation/routes.py` |
| Runtime logging service | Register canonical warning and occurrence | `backend/core/error_logging.py` |
| Persistent dictionary | Authoritative translated text | `pulsar.translation_dictionary` |
| Runtime diagnostics | Warning occurrence and lifecycle | `pulsar.t_error_message`, `pulsar.t_error_log` |

## 5. Verification

Automated tests cover:
- A missing translation returns the original item code and invokes the logger once with WARNING severity and the correct key/language metadata.
- An existing translation returns its translated text and does not invoke the logger.

Run from `backend/`:

```bash
./venv/bin/python -m pytest tests/test_translation_missing.py -q
```

Run the frontend production build from `frontend/`:

```bash
yarn build
```

**Evidence boundary:** Source changes and automated test definitions are committed. The test command, frontend build, and end-to-end insertion into the live Runtime Error Log have not yet been executed in the user's environment.

## 6. Design constraints

- Do not create a separate missing-translation table.
- Do not change the existing dictionary uniqueness contract `(item_code, language_code)`.
- Do not fail a page because a translation is missing.
- Do not log successful dictionary lookups.
- Keep diagnostic logging behind the shared Runtime Error Log service.
- Keep this document aligned with the PULSAR Golden Basics and Development Manifest: minimal change, shared mechanisms, end-to-end traceability, tests, and evidence-based status.
