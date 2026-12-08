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

Set `content_format` in the relevant field entry under the component's field configuration (the field metadata delivered through `config.fields`):

```json
{
  "fields": {
    "c_description": {
      "content_format": "MARKDOWN"
    },
    "c_internal_note": {
      "content_format": "TEXT"
    }
  }
}
```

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
- No database migration is required when the field configuration is already stored in the component metadata payload.

## Verification boundary

Source changes are committed to the active PULSAR development branch. A local `yarn build` and browser checks for TEXT/MARKDOWN, RTL/LTR, and editable/read-only modes are still required before marking the feature locally verified.
