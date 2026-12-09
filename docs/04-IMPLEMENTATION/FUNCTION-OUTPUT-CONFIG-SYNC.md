# Function Output Configuration Synchronizer

- Component: `pulsar.fn_sync_function_output_config(text)`
- Status: Implemented in repository; database deployment and runtime verification pending.
- Branch: `feature/colony-deterministic-guidance`
- Date: 2026-12-09
- Governing standards: PULSAR Golden Basics GB-01–GB-24, PULSAR Development Manifest, NewFunc lifecycle.

## 1. Responsibility

This Function provisions a deterministic default row in `pulsar.t_function_output_config` from the registered `pulsar.t_function_definition.output_definition`.

It is deliberately separate from `fn_sync_function_output_definition`:

- `fn_sync_function_output_definition` extracts and synchronizes the PostgreSQL return contract.
- `fn_sync_function_output_config` maps an already registered return contract to a supported renderer and presentation configuration.

The synchronizer does not execute the target Function, activate it, change its lifecycle state, grant permissions, create Panel placements, or overwrite existing output configurations.

## 2. Input and output

Signature:

```sql
pulsar.fn_sync_function_output_config(p_function_name text) RETURNS jsonb
```

The function locks the selected registry row while resolving and provisioning its configuration. It returns one of:

- `CREATED`: a new deterministic active default configuration was inserted.
- `UNCHANGED`: an active default already exists, or the deterministic row already exists and matches the expected profile.
- `UNRESOLVED`: the output contract is unsupported/ambiguous, or a conflict prevented safe insertion.

An unknown registry function name raises an exception. An unsupported output contract is a normal `UNRESOLVED` result and does not create a configuration.

## 3. Deterministic output profiles

| Registered output contract | Output type | Renderer | Presentation | Display options |
|---|---|---|---|---|
| `kind=document`, `data_type=json/jsonb` | `json` | `json-view` | `json` | `{"pretty": true}` |
| `kind=collection`, `data_type=record/table` | `table` | `data-grid` | `table` | `{}` |
| `kind=collection`, known PostgreSQL scalar type | `json` | `json-view` | `json` | `{"pretty": true}` |
| `kind=scalar` | `value` | `json-view` | `value` | `{}` |

PostgreSQL aliases and type modifiers are normalized before profile resolution. The known scalar collection types match the current Function Onboarding profile registry. Unknown collection element types, unknown kinds, invalid document types, and `void` outputs are not guessed.

## 4. Preservation and idempotency

1. An existing active default for the Function is returned as `UNCHANGED`; it is not modified.
2. Existing non-default active or inactive configurations are preserved.
3. When no active default exists, a function-scoped deterministic `config_code` and `config_group` are generated.
4. The insert omits `output_config_id`, which is `GENERATED ALWAYS AS IDENTITY`.
5. `ON CONFLICT DO NOTHING` protects both the unique config code and the active-default-per-group index.
6. After a conflict, the deterministic row is inspected. A matching row is `UNCHANGED`; a mismatch is `UNRESOLVED`. No conflicting row is overwritten.

The registry row lock serializes calls for the same Function definition. The unique constraints remain the final concurrency guard.

## 5. Function Onboarding integration

`POST /functions/onboarding/provision` now delegates Output Configuration provisioning to this SQL Function. Python remains responsible for authorization, PostgreSQL contract verification, and explicit Panel Binding provisioning. This avoids maintaining two independent profile-to-configuration implementations.

The validation endpoint remains read-only. The provisioning endpoint remains an explicit mutation action.

## 6. NewFunc registration and operational setup

The SQL deployment file:

- Creates the function and adds a meaningful English `COMMENT ON FUNCTION`.
- Registers its installed source using `pg_get_functiondef`.
- Inserts the registry entry as `DRAFT` and `is_active = FALSE` when it does not already exist.
- Relies on the existing metadata trigger to synchronize its parameter and output contract.
- Seeds an active JSON output configuration for the synchronizer itself.
- Adds the `p_function_name` binding to the existing active Function Definitions Panel only when that Panel placement already exists.
- Does not create a Panel placement, permission, or activation.

Apply:

1. Prerequisite Function registry, output configuration, Panel binding, and metadata synchronization objects.
2. `SQL/pulsar.fn_sync_function_output_config.sql`.
3. `SQL/function_output_config_sync_translations.sql`.

The translation seed uses `ON CONFLICT (item_code, language_code) DO NOTHING`.

## 7. Verification checklist

Run after SQL deployment in a development database:

```sql
-- Confirm the registered lifecycle state.
SELECT function_name, schema_name, return_type, state, is_active,
       parameter_definition, output_definition
FROM pulsar.t_function_definition
WHERE function_name = 'fn_sync_function_output_config';

-- Confirm the English database comment.
SELECT obj_description(
    'pulsar.fn_sync_function_output_config(text)'::regprocedure,
    'pg_proc'
) AS function_comment;

-- Confirm the self-output configuration.
SELECT config_code, config_group, output_type_code, renderer_key,
       presentation_code, is_default, is_active
FROM pulsar.t_function_output_config
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_sync_function_output_config';

-- Inspect an existing Function's current active defaults before testing.
SELECT config_code, config_group, output_type_code, renderer_key,
       presentation_code, is_default, is_active
FROM pulsar.t_function_output_config
WHERE schema_name = 'pulsar'
  AND function_name = 'fn_build_component'
ORDER BY priority, config_code;

-- Invoke twice; the first result may be CREATED or UNCHANGED,
-- and the second must be UNCHANGED when the active default is present.
SELECT pulsar.fn_sync_function_output_config('fn_build_component');
SELECT pulsar.fn_sync_function_output_config('fn_build_component');
```

Acceptance conditions:

- The function registry row remains `DRAFT` and inactive until explicitly reviewed and activated.
- The function comment and source registration match the installed definition.
- The self-output configuration exists and is the active default in its own group.
- A supported Function with no active default receives one deterministic default.
- Repeating the call does not add another configuration.
- Existing custom configurations remain unchanged.
- Unsupported and void output contracts return `UNRESOLVED` without insertion.
- The Function Onboarding provisioning endpoint reports the SQL function's result.
- Relevant backend tests and frontend build pass.

## 8. Verification status

Repository implementation and documentation are committed. No claim is made that the SQL has been applied to the user's database, that PostgreSQL runtime behavior has been exercised, or that local backend/frontend tests have passed. Those checks remain pending developer execution.
