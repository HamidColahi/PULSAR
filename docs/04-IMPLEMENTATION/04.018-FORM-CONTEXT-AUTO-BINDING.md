# PULSAR Form Context Auto-Binding and Primary-Key Protection

**Status:** Implemented in the feature branch; local build, automated tests, and end-to-end verification pending.  
**Scope:** Metadata-driven INSERT/UPDATE form initialization and immutable primary-key behavior.  
**Branch:** `feature/colony-deterministic-guidance`

## 1. Purpose

Forms opened from a Grid or a parent/child navigation context should receive values that can be determined from the current record context. Primary-key fields must remain read-only even when their field presentation metadata is mistakenly configured as editable.

The implementation reuses the existing PULSAR metadata contracts. It does not introduce table-specific field mappings or a second form-binding configuration model.

## 2. Context sources and precedence

INSERT uses three distinct context sources, but they do not have equal permission to initialize Form values:

1. **Parent-key context:** values extracted from each parent component through the centralized primary-key resolver. These key values may initialize matching fields in the target Form.
2. **Navigation record:** retained as a source for parent-key extraction and explicit binding resolution. Its ordinary columns are not copied directly into the new Form.
3. **Selected Grid record:** retained only as an input for resolving the Grid/Form `where_clause`. Its ordinary columns are never copied directly into the new Form.

The target Grid's `components_base.where_clause` and the target Form's `components_base.where_clause` are both resolved through `component_where.py`. Only the resulting explicit filter fields that also exist in the target Form may initialize values. This preserves the existing `parm[n]` contract and allows runtime identity values (for example, a user identifier) only when the metadata explicitly references them.

Consequently, ordinary fields such as title, date, and description remain empty unless a developer-defined Form default supplies a value. No arbitrary same-name value is copied from the previously selected row.

For a new sibling record, the selected row's own primary-key value is deliberately not copied into the new record or reused as a binding for the target primary key. Parent-key context and explicit Grid/Form bindings may still supply a legitimate parent or composite child key.

Fields following the audit naming convention `log_*` are excluded from inherited and where-clause initialization. The dynamic Form treats them as read-only independently of field presentation metadata.

The normal `components_config.default_value` behavior remains the fallback: defaults are applied only when the initialized field is empty.

## 3. INSERT behavior

- The current Grid selection is captured before the Form model is initialized.
- Parent-key context and the selected Grid record are kept separate; the selected row is used only for explicit Grid/Form binding resolution.
- When the parent context does not provide a target primary-key value, a same-name primary key found only on the current Grid row is not copied into the new record.
- Parent-key context values are initialized only when the target Form contains the matching field.
- Explicit Grid and Form `where_clause` bindings are resolved and applied to matching Form fields; runtime identity values are eligible only when referenced by those bindings.
- The selected Grid row is never used as a general-purpose value template. Ordinary fields such as title, date, and description are not copied.
- Fields whose names begin with `log_` are excluded from inherited and where-clause initialization.
- The binding source record is retained only for resolving the declared context parameters.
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

The dynamic Form receives `primary_key_fields` as runtime metadata and treats every listed field as read-only in INSERT, UPDATE, and VIEW modes. Fields following the platform audit naming convention (`log_*`) are also read-only regardless of their editable field configuration. This rule takes precedence over editable field configuration and also applies to expanded-field editing.

The Backend independently protects UPDATE operations. Before building the update statement, `component_data.py` removes every primary-key field from the submitted update payload using `exclude_primary_key_fields()`. The target identity remains supplied separately through the existing record-identity route parameter. Composite primary keys are handled by the same centralized analyzer.

INSERT payloads retain automatically populated key values when the target schema requires a supplied key (including composite parent/child keys). When a key is database-generated and no context value exists, the field remains empty/read-only and the database default is responsible for generation.

## 6. Editable and read-only field presentation

The visual distinction is applied to the complete field card, not to the text control alone.

- Every field keeps the same outer border, border radius, and base layout.
- Read-only fields use the common neutral panel surface.
- Editable fields use a subtly lighter version of that same surface, blended with white using CSS color-mix. This remains distinguishable in both light and dark themes without introducing a separate border treatment.
- Inner text, date, URL, select, and textarea controls are transparent and do not create a second inset surface or competing border.
- Checkbox and file controls retain their native interaction affordances while the complete field card communicates editability.
- Primary-key fields use the read-only card surface because the state is derived from the centralized isFieldReadonly() rule.

The visual cue is intentionally low-noise: the card boundary remains consistent throughout the form, while only the card surface becomes brighter when the field is editable.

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
