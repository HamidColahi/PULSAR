# Panel Function Configuration Guide

This guide describes how to register, authorize, bind, and run a PostgreSQL Function from a PULSAR Cartable Panel.

## 1. Runtime requirements

A Panel Function requires all of the following:

- A PostgreSQL Function registered in `pulsar.t_function_definition`.
- An active FUNCTION entry in `pulsar.t_cartable_panel`.
- An active user grant in `pulsar.t_function_usracc`.
- View access to the host page through `pulsar.t_page_usracc`.
- One active parameter binding for every required input parameter.
- At least one active output configuration in `pulsar.t_function_output_config`.

The Panel key (`c_panel_key`) must exactly match the registered `function_name`.

## 2. Register the PostgreSQL Function

1. Create and test the PostgreSQL Function in its target schema.
2. Register its definition in `pulsar.t_function_definition`, including the exact source code, schema, call template, description, and documentation.
3. Ensure the metadata synchronization trigger is installed and has populated `parameter_definition` from `source_code`.
4. Set `state = 'ACTIVE'` and `is_active = TRUE` only after validation.

Inspect the registered contract:

```sql
SELECT
    function_name,
    schema_name,
    return_type,
    parameter_definition,
    state,
    is_active
FROM pulsar.t_function_definition
WHERE function_name = '<function_name>';
```

The parameter contract must contain valid entries with at least `name`, `type`, `mode`, and `required`. Parameter names and types must match the actual PostgreSQL signature. Do not manually guess or rename parameters.

> The current registry identifies a Function by `function_name` only. Do not register overloaded Functions or rely on schema-based duplicate names.

## 3. Add the Function to a Cartable

Create or configure the corresponding row in `pulsar.t_cartable_panel`:

- `c_cartable_key`: the host page/Cartable key.
- `c_panel_key`: the exact registered Function name.
- `c_panel_type`: `FUNCTION`.
- `c_panel_state`: `active`.

The panel must belong to the Cartable that hosts the Grid context from which the Function is launched.

## 4. Grant access

For every permitted user, configure:

- An active `pulsar.t_function_usracc` row for the Function.
- `c_func_renderer = TRUE`.
- A valid access interval: current time must be between `c_func_acc_start` and `c_func_acc_end`.
- Active page-view access in `pulsar.t_page_usracc` for the host Cartable, also with a valid access interval.

Set both start and end times explicitly. Do not rely on the table's default end time for a long-lived grant.

The backend rechecks these permissions for both metadata retrieval and execution. Hiding a Panel in the UI is not an authorization mechanism.

## 5. Configure parameter bindings

Apply the migration:

```text
SQL/pulsar.t_cartable_panel_function_parameter.sql
```

Each row in `pulsar.t_cartable_panel_function_parameter` maps one exact Function parameter to one source for one Cartable Panel.

Supported source types:

| Source | Value is read from | `source_path` |
|---|---|---|
| `SELECTED_RECORD` | Selected Grid row | Required; e.g. `c_project_id` |
| `PARENT_RECORD` | Parent component record context | Required; e.g. `dw_parent_form.c_project_id` |
| `RUNTIME_CONTEXT` | Runtime context object | Required; dot-separated path |
| `PROFILE` | Authenticated user profile | `user_id`, `email`, or `profile_id` |
| `STATIC` | Configured JSON value | Not required; set `static_value` |
| `USER_INPUT` | Value entered in the runtime dialog | Not required |

Paths are explicit and case-sensitive. They are data paths, not SQL or executable expressions. There is no implicit parameter-name matching or `p_` prefix fallback.

### Examples

Bind a parameter to the selected Grid row:

```sql
INSERT INTO pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key, c_panel_key, parameter_name,
    source_type, source_path
)
VALUES
(
    '<cartable_key>', '<function_name>', 'p_project_id',
    'SELECTED_RECORD', 'c_project_id'
);
```

Bind a parameter to a fixed JSON value:

```sql
INSERT INTO pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key, c_panel_key, parameter_name,
    source_type, static_value
)
VALUES
(
    '<cartable_key>', '<function_name>', 'p_operation',
    'STATIC', '"RECALCULATE"'::jsonb
);
```

Request a value from the user:

```sql
INSERT INTO pulsar.t_cartable_panel_function_parameter
(
    c_cartable_key, c_panel_key, parameter_name,
    source_type, binding_options
)
VALUES
(
    '<cartable_key>', '<function_name>', 'p_reason',
    'USER_INPUT',
    '{"label_code":"function.reason","control":"text"}'::jsonb
);
```

Use the exact keys from the live Cartable, Function contract, and source payload. These examples are templates, not deployable values.

### Binding rules

- Every required input parameter must have an active binding.
- Each parameter can have only one binding per Cartable Panel.
- A binding parameter must exist in the registered Function contract.
- `STATIC` requires a non-NULL `static_value`.
- Field-based sources require a valid `source_path`.
- `USER_INPUT` values are sent by the frontend under the exact parameter name.
- Optional parameters may be left unbound or omitted when no value is supplied; PostgreSQL defaults can then apply.
- Use `is_active = FALSE` to disable a binding without deleting its configuration.

For `PARENT_RECORD`, a path may be `component_name.field_name`. A field-only path searches the available parent record values.

## 6. Configure output presentation

Add at least one active row in `pulsar.t_function_output_config` for the Function's exact `schema_name` and `function_name`.

Configure the output using registered PULSAR values:

- `output_type_code`
- `renderer_key`
- `presentation_code`
- `display_options`
- `config_group`, `priority`, and `is_default`
- Optional `label_code` and `c_avatar_manager_id`

The renderer and presentation identifiers must be supported by the deployed frontend. Follow an existing working output configuration with a compatible result shape; do not invent renderer keys.

## 7. Runtime behavior

When a user launches the Function from the Panel:

1. PULSAR requests authorized USER_INPUT metadata.
2. If USER_INPUT parameters exist, the UI displays a metadata-driven dialog.
3. The frontend submits the Function name, Cartable key, selected record, runtime context, and entered values.
4. The backend rechecks user, page, Cartable Panel, Function grant, and Function active state.
5. The backend resolves each argument only from its configured binding.
6. Values are passed as bound SQL parameters with validated PostgreSQL type metadata.
7. The result is formatted using the active output configuration.

A selected Grid record is currently required by the frontend invocation flow.

## 8. Supported scope and limitations

- Supported input controls currently include basic `text`, `number`, `date`, and `checkbox` controls.
- Rich select/autocomplete controls and full field-level validation are not currently implemented.
- `OUT` parameters are not passed as inputs.
- `INOUT` parameters are unsupported.
- A `VARIADIC` parameter is supported only when it is the sole input argument.
- Function identity is currently based on `function_name`; PostgreSQL overload disambiguation is not supported.
- `call_template` is stored metadata but is not used by the current executor to build the invocation.

Design Functions around the supported contract until these limitations are addressed.

## 9. Verification checklist

Before enabling the Panel for users, verify:

- [ ] The PostgreSQL Function executes correctly in the database.
- [ ] Its registry row is `ACTIVE` and `is_active = TRUE`.
- [ ] `parameter_definition` accurately describes every input parameter.
- [ ] The Cartable Panel is active, has type `FUNCTION`, and uses the exact Function name as its key.
- [ ] The user has active Function renderer access and active host-page view access.
- [ ] Every required parameter has exactly one valid binding.
- [ ] Every configured source path exists in the actual runtime payload.
- [ ] USER_INPUT controls and translation codes are valid.
- [ ] An active output configuration exists and its renderer supports the returned data.
- [ ] The Function has been tested from the actual Panel with a representative selected Grid row.

Run the backend test suite and frontend production build after code or migration changes. Finally, test both an authorized execution and a denied execution with a user who has no grant.
