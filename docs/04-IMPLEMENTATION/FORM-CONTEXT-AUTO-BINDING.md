# PULSAR Form Context Auto-Binding and Primary-Key Protection

**Status:** Implemented in the feature branch; local build, automated tests, and end-to-end verification pending.  
**Scope:** Metadata-driven INSERT/UPDATE form initialization and immutable primary-key behavior.  
**Branch:** `feature/colony-deterministic-guidance`

## 1. Purpose

Forms opened from a Grid or a parent/child navigation context should receive values that can be determined from the current record context. Primary-key fields must remain read-only even when their field presentation metadata is mistakenly configured as editable.

The implementation reuses the existing PULSAR metadata contracts. It does not introduce table-specific field mappings or a second form-binding configuration model.

## 2. Context sources and precedence

The form source record is assembled in this order:

1. Parent-record context values, from the navigation chain.
2. The current navigation record (`selected_record`).
3. The currently selected record in the target Grid.

Later sources override earlier values when field names match.

For every field configured on the target Form, an initial value is copied when the source record contains the same field name and the value is not `null` or `undefined`.

The target component's existing `components_base.where_clause` is then resolved through `component_where.py`. Resolved filter values override same-name copied values for matching configured Form fields. This preserves the existing `parm[n]` contract and makes explicit component scope bindings authoritative.

For a new sibling record, the selected row's own primary-key value is deliberately not copied into the new record. Parent/navigation values may initialize matching primary-key fields, and explicit resolved bindings may supply a composite child key. This avoids duplicate primary keys when INSERT is opened while a row in the same Grid is selected.

The normal `components_config.default_value` behavior remains the fallback: defaults are applied only when the initialized field is empty.

## 3. INSERT behavior

- The current Grid selection is captured before the Form model is initialized.
- Parent/navigation context and the selected Grid record are combined into a source record.
- When the parent context does not provide a target primary-key value, a same-name primary key found only on the current Grid row is not copied into the new record.
- Matching target Form fields are initialized automatically.
- Explicit `where_clause` bindings are resolved and applied to matching Form fields.
- The same source record is retained for resolving context while the form is initialized.
- INSERT does not send existing-record scope filters to the data endpoint; unresolved optional parent parameters do not prevent opening a standalone INSERT form.
- Database-generated primary keys remain unset when no source value exists; database defaults continue to own their generation.

## 4. UPDATE behavior

- The selected Grid record remains the Form model.
- The same merged context is retained for `where_clause` parameter resolution.
- The Form receives primary-key field metadata from the centralized component-key resolver.
- Primary-key controls are rendered read-only regardless of `components_config.is_readonly` or the editable field mode.

## 5. Primary-key protection

Primary-key semantics remain centralized in `backend/core/component_key.py`.

The new endpoint:

- `POST /runtime/resolve_component_key_fields`
- Input: `component_name`
- Output: canonical `primary_key` and its field-name array.

The frontend transports this metadata through `useComponentKey.getKeyFields()`; it does not parse the `primary_key` string itself.

The dynamic Form receives `primary_key_fields` as runtime metadata and treats every listed field as read-only in INSERT, UPDATE, and VIEW modes. This rule takes precedence over editable field configuration and also applies to expanded-field editing.

The Backend independently protects UPDATE operations. Before building the update statement, `component_data.py` removes every primary-key field from the submitted update payload using `exclude_primary_key_fields()`. The target identity remains supplied separately through the existing record-identity route parameter. Composite primary keys are handled by the same centralized analyzer.

INSERT payloads retain automatically populated key values when the target schema requires a supplied key (including composite parent/child keys). When a key is database-generated and no context value exists, the field remains empty/read-only and the database default is responsible for generation.

## 6. Editable and read-only field presentation

The dynamic Form provides a consistent visual distinction between fields users can change and fields they can only inspect.

- Editable controls use the standard input surface and solid border.
- Read-only controls use a muted panel surface and dashed border while retaining readable text contrast.
- Disabled Select, File, and Checkbox controls retain sufficient opacity and contrast to remain legible.
- Editable checkboxes show an interactive cursor; read-only checkboxes show a non-interactive cursor.
- The distinction applies to Text, Date, URL, Select, Checkbox, Textarea, and File controls.
- Primary-key fields inherit the read-only presentation because the visual state is derived from the same centralized isFieldReadonly() rule that enforces their immutability.
- Read-only text values remain selectable and copyable; visual styling does not replace the frontend access rule or backend UPDATE protection.

The styles use the existing PULSAR theme variables and preserve the current focus treatment for editable controls in both light and dark themes.

## 7. Architecture trace

| Layer | Responsibility |
|---|---|
| `generic_page.vue` | Assemble parent, navigation, and selected-Grid context; initialize Form values; retain context for query parameters. |
| `useComponentWhere.js` / `component_where.py` | Resolve the target component's existing `where_clause` and `parm[n]` bindings. |
| `useComponentKey.js` / `component_key.py` | Expose primary-key field names and preserve canonical single/composite-key semantics. |
| `dynamic_dw_form.vue` | Apply automatic values and enforce primary-key read-only presentation. |
| `component_data.py` | Reject primary-key mutation in UPDATE payloads, independently of frontend behavior. |

## 8. Changed files

- `backend/core/component_key.py`
- `backend/core/component_data.py`
- `backend/tests/test_component_key.py`
- `frontend/src/composables/useComponentKey.js`
- `frontend/src/components/pages/generic_page.vue`
- `frontend/src/components/forms/dynamic_dw_form.vue`

No database migration is required. No new persistent metadata table or field has been introduced.

## 9. Verification

Automated tests added in `backend/tests/test_component_key.py`:

- Single-column and composite primary-key metadata parsing.
- Removal of a single primary-key field from UPDATE payloads.
- Removal of every field in a composite primary key from UPDATE payloads.
- Preservation of non-key update fields.
- Rejection of invalid primary-key metadata.

Run the focused backend tests from `backend/`:

```bash
./venv/bin/python -m pytest tests/test_component_key.py -q
```

Run the frontend production build from `frontend/`:

```bash
yarn build
```

**Not yet verified in the local environment:** pytest execution, frontend production build, and end-to-end INSERT/UPDATE flows. These must be completed before marking the behavior as runtime-verified.

## 10. Design constraints

- No table or field names are hard-coded.
- `components_base.primary_key` remains the only source of primary-key field definitions.
- `components_base.where_clause` remains the source of field-to-context bindings.
- Parent navigation context, current navigation record, and current Grid selection remain distinct sources until the form-context merge.
- Frontend read-only behavior is a usability safeguard; Backend UPDATE filtering is the authoritative mutation safeguard.
- Existing Form defaults, file handling, validation, Grid selection, and opaque record identity transport remain in place.
