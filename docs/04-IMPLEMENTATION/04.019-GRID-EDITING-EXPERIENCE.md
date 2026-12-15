# Grid Editing Experience

## Status

Quick Edit is implemented in the Grid frontend and dynamic component API. The existing per-cell editor and its pencil/save controls remain available.

## Editing modes

### Cell Edit

The existing controlled editor remains unchanged: the user activates a cell with its pencil icon and saves that cell independently.

### Quick Edit

Quick Edit displays compact editors directly inside every field eligible under the existing Grid metadata. No per-cell pencil or save icon is required.

A field is eligible only when the user has page UPDATE access, its components_config.grid_editable is true, is_readonly is not true, and it is not an aggregate, primary-key, generated, or binary field.

Changes remain in the frontend as pending cell drafts. A small amber marker identifies changed cells, and the toolbar displays the number of pending cell changes. Saving sends all pending changes in one request. Discard removes all local drafts without changing database values.

### Bulk Edit

Users can select rows using the existing Ctrl/Cmd-click and Shift-click behavior. After editing a value in a cell, Apply to Selected Rows copies that value to the same field on every selected row. The resulting cell changes join the pending-draft collection and are saved together.

The operation is limited to rows currently loaded in the Grid. It does not silently expand selection across server-side pages.

## Keyboard interaction

The Grid uses a two-step application shortcut chord rather than common browser shortcuts such as Ctrl/Cmd+S, Ctrl/Cmd+R, Ctrl/Cmd+A, F5, or F2.

Prefix:
- Windows/Linux: Ctrl + Alt + G
- macOS: Command + Option + G

After the prefix, press one command key within 1.5 seconds:

| Key | Action |
|---|---|
| Q | Toggle Quick Edit |
| S | Save all pending Grid changes |
| A | Apply the active cell value to selected rows |
| R | Refresh the Grid (prompts before discarding pending changes) |
| H or ? | Toggle shortcut help |

Within Quick Edit, Arrow Up/Down moves within the active column; Enter moves to the same column in the next row; Tab/Shift+Tab uses normal browser focus order; Esc discards pending Grid drafts.

The prefix is scoped to the Grid, expires after 1.5 seconds, and is not registered globally on the document. The application does not bind common browser-reserved shortcuts. Browser extensions, operating-system hotkeys, and user-defined browser shortcuts can still intercept arbitrary combinations; the compact toolbar controls remain available as an alternative.

## API

### Atomic bulk update

POST /dw/{component_name}/grid/bulk-update?page_key={page_key}

Payload:

    {
      "changes": [
        { "identity": "record-identity", "field": "status", "value": "ACTIVE", "original": "PENDING" }
      ]
    }

The endpoint confirms Grid registration on the page, authenticated page UPDATE access, per-field Grid metadata, canonical primary-key identity, and current component where_clause scope. It converts values using reflected database column types and rejects primary-key, generated, binary, duplicate, or out-of-scope changes. The original value of every cell is included for optimistic concurrency validation, preventing silent overwrites when another user has changed that cell. All changes run in one transaction; any failed record or conflict rolls back the complete batch.

A request is limited to 1,000 cell changes. No new permission code is introduced: existing page UPDATE access and field metadata remain authoritative.

## Toolbar and translations

A compact Help icon opens the shortcut reference without taking persistent Grid space. Quick Edit, Save, Discard, Apply to Selected Rows, and Refresh use small icon controls. New UI labels are seeded in English and Persian by SQL/grid_quick_edit.sql.

Apply the translation seed after deploying the code:

    psql -d <database> -f SQL/grid_quick_edit.sql

## Limitations

- Bulk selection applies to rows currently loaded in the Grid.
- The current batch API accepts up to 1,000 cell changes.
- Paste-from-Excel and cross-page selection are future enhancements.
- The two-step shortcut chord avoids standard browser shortcuts, but cannot override operating-system hotkeys, extensions, or user-customized browser bindings.
