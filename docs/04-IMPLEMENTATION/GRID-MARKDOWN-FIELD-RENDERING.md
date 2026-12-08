# Grid Markdown Field Rendering

## Status

Implemented in the shared Grid field-expansion workflow. Local frontend build and browser verification remain pending.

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

Replace the component and field names with the actual Grid component and database field. The backend field-configuration API exposes this value as `config.fields[field].content_format`.

Supported values:

| Value | Behavior |
|---|---|
| `TEXT` | Existing plain-text display; line breaks and whitespace are preserved. |
| `MARKDOWN` | Render Markdown in the expanded viewer. |

Unknown or missing values safely fall back to `TEXT`. The setting is per component field, so the same physical `TEXT` column can be rendered differently in different components without changing stored data.

## Runtime behavior

1. A user double-clicks a Grid cell.
2. The compact Grid cell remains a single-line value; the Grid passes the formatted field value, label, current mode, and `content_format` to the existing field expander on double-click.
3. For `TEXT`, the existing plain-text viewer/editor is retained.
4. For `MARKDOWN`, the expanded dialog renders headings, paragraphs, lists, links, tables, blockquotes, and code blocks.
5. In an editable mode, Markdown offers Preview and Edit Markdown tabs. The existing mode-based editability rule is preserved.
6. Escape, close, and the existing save event behavior remain unchanged.

This implementation is scoped to the Dynamic Grid's existing expanded-field workflow. Report Generator has a separate rendering path and is not changed by this feature.

## Security

- Markdown is parsed with `marked`.
- Generated HTML is sanitized with `DOMPurify` before it is inserted into the DOM.
- Raw HTML in Markdown is not trusted.
- The implementation does not execute scripts or introduce a server-side Markdown rendering path.

## Data and architecture boundaries

- Database storage remains plain `TEXT`; no HTML is stored or generated during persistence.
- `content_format` is presentation metadata and does not change SQL types, query semantics, search, sorting, or export behavior.
- The Grid's existing double-click behavior remains universal and does not require field-specific event handlers.
- Existing Grid/list read-only behavior and mode-based editor rules are not redefined by this feature.
- The one-time migration `SQL/grid_content_format.sql` adds the dedicated metadata column; no business-table alteration is required.

## Verification boundary

Source changes are committed to the active PULSAR development branch. A local `yarn build` and browser checks for TEXT/MARKDOWN, RTL/LTR, and editable/read-only modes are still required before marking the feature locally verified.
