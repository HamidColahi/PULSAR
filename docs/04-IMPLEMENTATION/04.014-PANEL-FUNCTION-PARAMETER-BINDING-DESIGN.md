# Panel Function Parameter Binding — Architecture Audit

- Status: Initial implementation committed; integration validation against the target database is pending.
- Repository: `HamidColahi/PULSAR`
- Working branch: `feature/colony-deterministic-guidance`
- Audited revision: `12253a52db7730dd7fec543728bd36a40056bd17`
- Date: 2026-12-03
- Scope: Existing Function registry, Cartable authorization, runtime invocation, and the proposed per-Panel parameter binding layer.

## 1. Executive decision

Extend the existing Function and Cartable metadata model. Do not create a parallel Function registry.

The intended responsibilities are:

1. `t_function_definition`: canonical Function identity, PostgreSQL signature, parameter contract, lifecycle state, and return metadata.
2. `t_cartable_panel`: placement of a Function in a Cartable.
3. `t_function_usracc`: user-level authorization to expose/use a Function, as already referenced by the Cartable access query.
4. A new per-Panel binding relation (proposed name: `t_cartable_panel_function_parameter`): maps each Function input parameter to a value source for that specific Cartable Panel.

The Function contract is global to the Function. The binding is contextual to a particular Cartable Panel.

The initial implementation adds one binding table and extends the existing runtime; it does not create a parallel Function registry.

## 2. Existing Function registry

The repository defines `pulsar.t_function_definition` with these relevant columns:

- `function_name` — primary key.
- `schema_name` — PostgreSQL schema.
- `source_code` — stored CREATE OR REPLACE FUNCTION source.
- `call_template` — stored invocation template.
- `parameter_definition JSONB` — parameter metadata.
- `return_type`, `output_definition`, `state`, `version`, `is_active`.

The table has an AFTER INSERT OR UPDATE OF `source_code` trigger named `trg_sync_function_definition_metadata`, invoking `pulsar.trg_sync_function_definition_metadata()`.

### Important limitations

- The table primary key is only `function_name`. It does not support two PostgreSQL functions with the same name in different schemas or overloads with different signatures.
- The output configuration table also references the Function by `function_name` alone.
- The executor currently selects by `function_name` alone, without schema or signature disambiguation.
- Therefore, the current registry must be treated as supporting one registered Function identity per name. Overload support requires a coordinated identity migration, not an isolated change to the executor.

## 3. Trigger and parameter metadata findings

The trigger declaration is present in `SQL/pulsar.t_function_definition.sql`, but the repository does not contain the implementation of `pulsar.trg_sync_function_definition_metadata()`.

The recursive repository tree also contains no SQL file defining that trigger function. Consequently, its exact parsing rules, type normalization, default detection, mode handling, and error behavior cannot be verified from the current Git revision.

Some registration SQL files still contain explicit `parameter_definition` values. The AFTER trigger is intended to refresh these values whenever `source_code` is inserted or changed. Before relying on existing rows, verify representative registrations in the target database because rows created before the trigger was installed may not have been synchronized.

### Live database verification

Capture these definitions from the target database:

```sql
SELECT pg_get_functiondef(
    'pulsar.trg_sync_function_definition_metadata()'::regprocedure
);

SELECT
    function_name,
    schema_name,
    call_template,
    return_type,
    parameter_definition,
    state,
    is_active,
    version
FROM pulsar.t_function_definition
ORDER BY schema_name, function_name;
```

The DDL for `pulsar.t_function_usracc` is now versioned at `SQL/t_function_usracc.sql`. Representative live Function rows and grants should still be inspected during deployment validation.

## 4. Existing invocation flow

The current flow is:

1. `context_panel.vue` loads Cartable entries through `GET /access/cartable_panels`.
2. The selected FUNCTION entry emits its `panelKey` as `functionName`, together with `cartableKey`, context, and selected record.
3. `usePanelFunction.js` posts to `POST /functions/execute`.
4. The executor reads `parameter_definition` from `t_function_definition`.
5. Parameter values are resolved from explicit request parameters, selected-record fields, and selected context containers.
6. Values are bound as SQL parameters; identifiers are quoted/validated before the SQL call is built.
7. The result is formatted using the Function output configuration.

### Current parameter resolution limitations

- There is no per-Panel mapping from a Function parameter to a source field.
- Matching is based on parameter name, with a fallback that strips a leading `p_`.
- Request context and selected-record dictionaries are searched implicitly.
- The frontend now sends explicit `parameters` values for configured `USER_INPUT` bindings and displays a basic metadata-driven input dialog.
- The executor reads `name`, `mode`, and `required`; it does not enforce the declared PostgreSQL parameter type.
- Only `IN` and `VARIADIC` modes are supported.
- Optional-argument omission is constrained by positional order.
- The current executor does not use `call_template` to construct the invocation.

The existing behavior is therefore partially metadata-driven, but not deterministically bound.

## 5. Existing Cartable authorization and security gap

The Cartable panel query in `backend/datawindows/common/utils/datawindow.py` is authenticated with `get_current_user`. The execution endpoint now also requires `get_current_user` and re-checks the exact user, Cartable, and Function relationship against `t_cartable_panel`, `t_function_usracc`, and the host page's `t_page_usracc` grant immediately before execution.

For FUNCTION entries, it checks:

- `t_cartable_panel` entry is active.
- `t_function_usracc` has an active row for the current user and Function.
- `c_func_state = 'active'`.
- `c_func_renderer = TRUE`.
- The current time falls within the Function access interval.

The frontend uses the authenticated Axios instance. This does not replace backend authorization.

### Critical execution endpoint gap

`POST /functions/execute` currently depends on `get_async_session` only. It does not declare `get_current_user`, and it does not re-check:

- the user's Function grant in `t_function_usracc`;
- the active FUNCTION row in `t_cartable_panel` for the supplied Cartable;
- the Cartable-to-Function relationship;
- the Function's current active lifecycle state together with the caller's access grant.

Thus, the access-list endpoint is authenticated, but a direct request to the execution endpoint can bypass that access-list decision unless an external deployment layer blocks it. The endpoint must be secured before expanding parameter execution.

The authorization check should be centralized in a reusable backend service and invoked both when listing Cartable Functions and immediately before execution. Execution must authorize the exact tuple (authenticated user, Cartable key, Function key) using current database state. Do not trust frontend visibility, a cached access list, or the submitted selected-record payload as authorization.

The current Cartable query's docstring says FUNCTION panels are authorized against the host Cartable page, but the FUNCTION branch shown in the SQL checks `t_function_usracc`; it does not itself join `t_page_usracc` for the host Cartable. The intended policy for host-page access should be made explicit and applied consistently.

## 6. Proposed metadata model

### 6.1 Function-level parameter contract

Keep the parameter contract in `t_function_definition.parameter_definition` initially, provided the trigger audit confirms that it is stable and complete.

Each parameter entry should have a deterministic structure equivalent to:

```json
{
  "name": "p_c_project_id",
  "sequence": 1,
  "db_type": "bigint",
  "mode": "IN",
  "required": true,
  "has_default": false,
  "default_value": null,
  "input": {
    "enabled": false,
    "control": null,
    "label_code": null,
    "validation": {}
  }
}
```

For a parameter with a PostgreSQL default, `has_default` must be true and `required` false unless a higher-level contract explicitly requires user input. PostgreSQL type identity and default semantics must come from the authoritative catalog/trigger implementation, not from parsing assumptions in the frontend.

Input UI metadata belongs to the Function contract only when it is intrinsic to the parameter. Labels should use PULSAR translation codes; no literal UI text should be embedded as the only label source.

### 6.2 Per-Panel binding relation

Proposed relation: `pulsar.t_cartable_panel_function_parameter`.

One row represents the source mapping for one parameter in one Cartable Function Panel.

Proposed logical key:

`(c_cartable_key, c_panel_key, parameter_name)`

Required attributes:

- `c_cartable_key`, `c_panel_key`: identify the owning `t_cartable_panel` row.
- `parameter_name`: exact name from the Function parameter contract.
- `source_type`: one of `SELECTED_RECORD`, `PARENT_RECORD`, `RUNTIME_CONTEXT`, `PROFILE`, `STATIC`, `USER_INPUT`.
- `source_path`: explicit key/path within the selected source, where applicable.
- `static_value JSONB`: literal value for `STATIC` bindings.
- `binding_options JSONB`: source-specific, declarative options only; never executable SQL or code.
- `is_active`, audit columns: follow existing PULSAR conventions.

Constraints and invariants:

- Foreign key `(c_cartable_key, c_panel_key)` references `t_cartable_panel(c_cartable_key, c_panel_key)`, preferably with cascade on deletion of the owning panel row.
- A uniqueness constraint prevents duplicate active definitions for the same panel parameter.
- The backend verifies that the panel is of type FUNCTION and that `c_panel_key` matches the registered Function.
- Every binding parameter must exist in the Function's current parameter contract.
- Required IN parameters must have exactly one effective source or be explicitly configured for USER_INPUT.
- `STATIC` requires `static_value`; field-based sources require `source_path`; USER_INPUT requires a compatible input definition.
- Binding values are data only. No binding may contain SQL fragments, Python expressions, JavaScript expressions, or arbitrary callable names.

The Function definition remains reusable in multiple Cartables, while each Cartable Panel may map the same parameter to a different source.

### 6.3 Runtime resolution order

After authentication and authorization, the runtime should resolve parameters strictly from the binding rows:

1. `SELECTED_RECORD`
2. `PARENT_RECORD`
3. `RUNTIME_CONTEXT`
4. `PROFILE`
5. `STATIC`
6. `USER_INPUT`

This is not a fallback precedence list. Each parameter has one configured source; the list only documents supported source kinds. Missing values must not silently fall back to another dictionary or same-named field.

The backend should validate type/nullability/required rules against the Function parameter contract, then bind values using SQLAlchemy parameters. Function/schema/parameter identifiers must come from validated registered metadata, never arbitrary client SQL.

## 7. Recommended implementation sequence

1. Obtain and commit the missing trigger function DDL and `t_function_usracc` table DDL into the repository's SQL source of truth.
2. Verify trigger output against representative live Function definitions, including defaults and PostgreSQL types.
3. Correct the executor authentication and authorization gap; add tests proving unauthenticated and unauthorized callers cannot execute Functions.
4. Introduce the per-Panel binding table and idempotent migration SQL.
5. Add a backend metadata endpoint that returns the authorized Function contract plus its Panel bindings.
6. Add a metadata-driven parameter prompt only for `USER_INPUT` parameters.
7. Replace implicit name matching with deterministic binding resolution.
8. Add type validation and tests for each source type, missing/NULL values, defaults, and stale metadata.
9. Consider overload support only as a separate registry-identity migration.

## 8. Acceptance criteria

- A Function cannot execute without a valid authenticated user.
- A user cannot execute a Function without an active grant and active Cartable Panel mapping.
- The backend independently verifies the submitted Cartable/Function pair.
- The same Function can use different parameter sources in different Cartables.
- Parameter resolution is deterministic and has no implicit same-name fallback.
- Function metadata, not frontend code, defines parameter order, type, mode, nullability, defaults, and user-input schema.
- All SQL values are bound; identifiers are derived from validated metadata.
- No existing Function registry or output configuration is duplicated.
- Existing PAGE panels and current Function output rendering remain compatible.

## 9. Current audit conclusion

The three-part separation is consistent with the existing architecture. The trigger implementation and user-grant DDL are now versioned in the repository, and the initial runtime/migration implementation is committed. Remaining work is deployment validation against the live PostgreSQL database and expansion of the input controls.

## 10. Initial implementation delivered

The following changes are now committed to `feature/colony-deterministic-guidance`:

- `SQL/pulsar.t_cartable_panel_function_parameter.sql`: idempotent per-Panel binding table with a composite FK to `t_cartable_panel`, source-type checks, JSON object validation, and source-specific required data.
- `backend/general/functions/function_executor.py`: JWT authentication, exact Cartable/Function/user authorization, active metadata checks, deterministic binding lookup, source-path resolution, and PostgreSQL parameter casts based on validated type metadata.
- `GET /functions/metadata`: returns only the USER_INPUT parameter definitions for an already authorized Panel.
- `frontend/src/components/pages/generic_page.vue`: presents a metadata-driven input dialog and submits entered values.
- `frontend/src/composables/usePanelFunction.js`: includes explicit user parameters in the execution request.
- `backend/tests/test_panel_function_bindings.py`: covers supported binding sources, exact path behavior, and PostgreSQL type metadata validation.

### Binding configuration examples

Selected record:

```sql
INSERT INTO pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key, c_panel_key, parameter_name,
    source_type, source_path
)
VALUES
(
    'page_t_cln_project_grid', 'fn_example', 'p_project_id',
    'SELECTED_RECORD', 'c_project_id'
);
```

User input:

```sql
INSERT INTO pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key, c_panel_key, parameter_name,
    source_type, binding_options
)
VALUES
(
    'page_t_cln_project_grid', 'fn_example', 'p_reason',
    'USER_INPUT',
    '{"label_code":"function.reason","control":"text"}'::jsonb
);
```

The example keys above are illustrative only; actual Cartable keys, Function names, parameter names, and source paths must match live metadata.

### Runtime behavior and remaining validation

- No same-name or `p_`-stripping fallback is used by the new binding resolver.
- Each required IN parameter must have an active binding.
- Optional parameters without a supplied value are omitted, allowing PostgreSQL defaults to apply.
- Values are always bound; the PostgreSQL type is validated against a restrictive type grammar before being used in a CAST expression.
- `OUT` parameters are not passed as inputs; `INOUT` remains unsupported.
- The frontend currently uses basic text, number, date, and checkbox controls. Rich select/autocomplete controls and field-level validation rules remain future extensions.
- The implementation has not yet been executed against the live PostgreSQL schema or a representative set of registered Functions. Apply the SQL migration first, then run backend tests and frontend build, followed by authorization and end-to-end binding tests.


## 11. Function Onboarding integration update — 2026-12-09

This addendum supersedes earlier audit statements in this document where they describe the Function metadata synchronization trigger as absent or Panel parameter mapping as requiring implicit name matching. Those statements describe the earlier audited revision, not the current branch state.

### 11.1 Current source-of-truth boundary

- `t_function_definition.parameter_definition` remains the canonical Function parameter contract.
- Each parameter may optionally carry a developer-authored `panel_binding` object.
- `t_cartable_panel_function_parameter` remains the persisted per-Cartable binding used by the runtime.
- The Function parameter name is never used to infer a source field.
- A binding is provisioned automatically only when its source is explicitly declared in `parameter_definition[].panel_binding`.
- Required parameters without a declaration are reported as unresolved. Optional parameters without a declaration remain unbound so PostgreSQL defaults can apply.

Example metadata:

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

Supported source types are `SELECTED_RECORD`, `PARENT_RECORD`, `RUNTIME_CONTEXT`, `PROFILE`, `STATIC`, and `USER_INPUT`. Source metadata is validated before any row is inserted.

### 11.2 Metadata synchronization preservation

`SQL/pulsar.trg_sync_function_definition_metadata.sql` defines the source synchronization trigger. The trigger delegates parameter and output contract extraction to the synchronization functions.

`SQL/pulsar.fn_sync_function_parameters.sql` now preserves the existing `panel_binding` object for a parameter with the same exact name while rebuilding the database signature metadata. This is necessary because source parsing owns the PostgreSQL contract, whereas the binding declaration is developer-authored policy. A source synchronization must not erase that policy.

### 11.3 Onboarding provisioning operation

`POST /functions/onboarding/provision` is the explicit, permission-checked provisioning operation. The validation endpoint remains read-only. Provisioning first checks that the registered function resolves to exactly one normal PostgreSQL function and that its stored contract matches `pg_catalog`.

It then:

1. Creates a deterministic active default Output Configuration when no active default exists and the output contract maps to a supported profile.
2. Creates missing Panel binding rows only from explicit `panel_binding` declarations.
3. Reports identical existing rows as unchanged.
4. Preserves conflicting, inactive, or manually configured rows and reports them as unresolved.
5. Returns separate `created`, `unchanged`, and `unresolved` collections for output configurations and bindings.

The deterministic output profiles currently cover JSON/JSONB documents, row collections (`record`/`TABLE`), known scalar-element SETOF collections (JSON presentation), and scalar outputs. Unknown custom collection types and void outputs are not guessed.

The operation is transactional and idempotent. It does not create Panel placements, grant permissions, activate a Function, replace existing metadata, or execute the Function.

### 11.4 Verification status

The implementation and focused unit tests are committed to `feature/colony-deterministic-guidance`. Repository source inspection confirms the route, metadata preservation, UI action, translation seed, and tests are present. Runtime verification against the user's PostgreSQL database, backend test execution, and frontend build remain deployment tasks and must not be inferred from the source commit alone.


## 12. Just-in-time Panel Binding Provisioning — 2026-12-10

### Decision

Panel Function preparation now provisions a missing per-Panel parameter binding only when the corresponding Function parameter contains an explicit, valid `panel_binding` declaration. Parameter names are never used to infer source fields.

### Runtime flow

1. The frontend calls `POST /functions/prepare` before requesting USER_INPUT metadata.
2. The endpoint independently verifies the authenticated user's active Function grant, active Cartable Panel placement, and host-page access.
3. The backend reads the registered Function parameter contract.
4. For each IN/VARIADIC parameter with explicit `panel_binding` metadata:
   - An identical active binding is preserved.
   - A missing binding is inserted idempotently.
   - An inactive or conflicting row is preserved and causes a conflict response.
   - Invalid or unsupported declarations are rejected; no guessed binding is created.
5. The frontend then calls `GET /functions/metadata`, which remains read-only and can expose newly provisioned USER_INPUT controls.
6. The execution endpoint repeats the provisioning check as a defensive safeguard before loading bindings and resolving values.

### Supported declaration

```json
{
  "name": "p_function_name",
  "type": "text",
  "mode": "IN",
  "required": true,
  "panel_binding": {
    "source_type": "SELECTED_RECORD",
    "source_path": "function_name",
    "binding_options": {}
  }
}
```

Supported source types remain `SELECTED_RECORD`, `PARENT_RECORD`, `RUNTIME_CONTEXT`, `PROFILE`, `STATIC`, and `USER_INPUT`. PROFILE paths are restricted to `user_id`, `email`, and `profile_id`. STATIC requires a non-NULL JSON value. Field-based sources require a validated explicit path.

### Safety and transaction behavior

- Provisioning runs only after backend authorization; frontend visibility is not trusted.
- Database writes use bound values and a transaction-local `pulsar.log_user` audit context.
- The composite Panel/parameter key and `ON CONFLICT DO NOTHING` protect concurrent preparation requests.
- Insertions are verified against the persisted row before the operation succeeds.
- Existing custom or inactive rows are never overwritten or reactivated.
- Parameters without explicit declarations remain unresolved when required; optional parameters remain eligible for PostgreSQL defaults.
- Preparation commits only the binding metadata changes. It does not activate Functions, grant access, alter Panel placement, or execute the Function.
- `GET /functions/metadata` remains read-only; the mutating preparation step uses POST.

### Verification status

Source changes and focused unit tests have been added to the implementation branch. Runtime verification against the target PostgreSQL database, backend test execution, and frontend build are pending deployment validation.


## 13. Colony Guidance: Dynamic Project Context on Sprint Backlog Panels — 2026-12-11

`p_c_project_id` is bound per Cartable Panel rather than through one Function-level `panel_binding` declaration. The same Function is opened from both Product Backlog and Sprint Backlog contexts, so a single global source declaration would be incorrect.

The binding migration classifies each Function Panel from registered component metadata:

- If the Cartable page contains a component whose `components_base` metadata maps to `pulsar.t_cln_sprint_backlog`, `p_c_project_id` uses `PARENT_RECORD.c_project_id`.
- Otherwise, `p_c_project_id` uses `SELECTED_RECORD.c_project_id`.
- `p_c_pb_id` remains `SELECTED_RECORD.c_pb_id` for both contexts.

This is dynamic with respect to page and component names: it does not hard-code a Cartable page key. On an SB page, the parent PB identity is supplied by the existing navigation chain and its component primary-key metadata; the parent context already contains the project and PB key values. No `c_project_id` column is added to the Sprint Backlog table.

The SQL migration removes the global `p_c_project_id.panel_binding` declaration and writes the effective source into `t_cartable_panel_function_parameter` for each existing Function Panel placement. Re-run the migration after adding a new Colony Guidance Panel placement so that its per-Panel bindings are provisioned.

A focused executor test verifies that the project identifier resolves from Parent Record even when the selected SB record contains only `c_pb_id`.
