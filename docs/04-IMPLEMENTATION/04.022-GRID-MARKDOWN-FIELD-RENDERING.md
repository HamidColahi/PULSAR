# Grid Markdown Field Rendering

## Status

Implemented in the Dynamic Grid expanded-field workflow and Dynamic Form controls/expanded-field workflow. Local frontend build and browser verification remain pending.

## Purpose

Allow selected text fields to be stored as ordinary text while being rendered as Markdown when users open the existing expanded-field dialog from a Grid cell.

The implementation reuses:

- `dynamic_dw_grid.vue` for the existing double-click interaction.
- `field_expander.vue` as the shared large-field viewer.
- The existing `marked` and `DOMPurify` frontend dependencies.

No new editor or parallel modal workflow is introduced.

## Field configuration

Rendering format is field metadata, not a database column type. The default is `TEXT`.

The setting is stored in `pulsar.components_config.content_format`, scoped by the existing composite key `(component_name, field_name, field_mode)`. Run `SQL/grid_content_format.sql` once to add the column and its default. Then update only the target Grid/list field row. For example:

```sql
UPDATE pulsar.components_config
SET content_format = 'MARKDOWN'
WHERE component_name = 'page_t_example_grid'
  AND field_name = 'c_description'
  AND field_mode = 'list';
```

Replace the component and field names with the actual Grid component and database field. The backend field-configuration API exposes this value as `config.fields[field].content_format`. Text direction is configured independently in `pulsar.components_config.is_rtl` and exposed as `config.fields[field].is_rtl`.

Supported values:

| Value | Behavior |
|---|---|
| `TEXT` | Existing plain-text display; line breaks and whitespace are preserved. |
| `MARKDOWN` | Render Markdown in the expanded viewer. |

Unknown or missing values safely fall back to `TEXT`. The setting is per component field, so the same physical `TEXT` column can be rendered differently in different components without changing stored data.

## Text direction

The direction is explicit per component field and independent of the current UI language:

| `is_rtl` | Behavior |
|---|---|
| `TRUE` | RTL direction and start-aligned text. |
| `FALSE` | LTR direction and start-aligned text. |

The database column is `BOOLEAN NOT NULL DEFAULT FALSE`. The backend exposes it as a non-null boolean. The Grid and Dynamic Form pass the configured value to the shared field expander. Dynamic Form also applies the field direction to its text, URL, date, textarea, and select controls. The form configuration is loaded separately for `insert`, `view`, `update`, and `delete`, so the setting is resolved from the active mode's component metadata. Direction is not inferred from content or the user's interface language. Code blocks remain LTR for source readability.

Example:

```sql
UPDATE pulsar.components_config
SET is_rtl = TRUE
WHERE component_name = 'page_t_example_grid'
  AND field_name = 'c_description'
  AND field_mode = 'list';
```

Set `is_rtl = FALSE` to restore LTR.

## Dynamic Form behavior

The same `is_rtl` metadata is applied in all four Dynamic Form modes:

| Form mode | Behavior |
|---|---|
| `view` | Read-only controls and expanded values use the configured direction. |
| `insert` | Editable controls and expanded editor use the configured direction. |
| `update` | Editable controls and expanded editor use the configured direction. |
| `delete` | Read-only controls and expanded values use the configured direction. |

The Form loads field configuration for the active mode. Therefore, the metadata key remains scoped to the existing component/field/mode identity. No separate Form-specific direction setting is introduced.

A direction-toggle icon is also available in the Dynamic Form header. It switches the text direction of every field in the currently open form between RTL and LTR, including the expanded-field dialog, without mirroring the form's overall layout. This is a temporary runtime override: it does not update `components_config.is_rtl` or persist after the form mode/component changes. When no override is active, each field uses its own `is_rtl` metadata value.

The shared `field_expander.vue` also provides its own direction toggle. This covers expanded Developer-form fields and Markdown field editing/preview, with the initial direction inherited from the calling field's metadata. The Documentation Manager Markdown source editor and preview have a page-level toggle as well. These overrides affect presentation only and never modify the saved Markdown or field metadata.

## Runtime behavior

1. A user double-clicks a Grid cell.
2. The compact Grid cell remains a single-line value; the Grid passes the formatted field value, label, current mode, `content_format`, and `is_rtl` to the existing field expander on double-click.
3. For `TEXT`, the existing plain-text viewer/editor is retained.
4. For `MARKDOWN`, the expanded dialog renders headings, paragraphs, lists, links, tables, blockquotes, and code blocks.
5. In an editable mode, Markdown offers Preview and Edit Markdown tabs. The existing mode-based editability rule is preserved.
6. Escape, close, and the existing save event behavior remain unchanged.

This implementation covers Dynamic Grid and Dynamic Form. Report Generator has a separate rendering path and is not changed by this feature.

## Security

- Markdown is parsed with `marked`.
- Generated HTML is sanitized with `DOMPurify` before it is inserted into the DOM.
- Raw HTML in Markdown is not trusted.
- The implementation does not execute scripts or introduce a server-side Markdown rendering path.

## Data and architecture boundaries

- Database storage remains plain `TEXT`; no HTML is stored or generated during persistence.
- `content_format` and `is_rtl` are presentation metadata and do not change SQL types, query semantics, search, sorting, or export behavior.
- The Grid's existing double-click behavior remains universal and does not require field-specific event handlers.
- Dynamic Form reuses the same field expander and applies the same per-field direction to its ordinary controls.
- The Dynamic Form header toggle temporarily overrides field-level direction for the current form only; it never mutates developer metadata.
- The shared field expander and Documentation Manager Markdown editor expose matching temporary RTL/LTR controls for source editing and preview.
- Existing Grid/list read-only behavior and mode-based editor rules are not redefined by this feature.
- The one-time migration `SQL/grid_content_format.sql` adds the dedicated metadata column; no business-table alteration is required.

## Verification boundary

Source changes are committed to the active PULSAR development branch. A local `yarn build` and browser checks for TEXT/MARKDOWN, explicit RTL/LTR, and editable/read-only modes are still required before marking the feature locally verified.
