# Grid Inline Editing and Bulk Delete

## Purpose

This capability improves high-volume cartable workflows by allowing authorized users to update eligible fields directly in a metadata-driven Grid and remove multiple selected records in one transaction.

## Governance

The implementation follows these rules:

1. A field is editable in the Grid only when `components_config.grid_editable = TRUE`.
2. The field must not be read-only (`is_readonly IS NOT TRUE`) and must not be an aggregate.
3. The authenticated user must have active page `UPDATE` access (`t_page_usracc.c_page_update`).
4. The Grid component must be registered against the supplied page in `dynamic_components`.
5. The Backend revalidates every condition. Frontend visibility is not an authorization boundary.
6. Bulk deletion requires both page `DELETE` access and the page-scoped `GRID.BULK_DELETE` permission.
7. Bulk deletion is atomic. If any selected record is outside the current component scope, has child records, or cannot be deleted, the entire operation is rolled back.
8. The existing `pulsar.fn_has_child` guard is applied to every selected record.

## Database Configuration

The permission-model migration `003` is a one-time upgrade. If it has not yet been applied, run it once first; never rerun it on the redesigned schema. Then apply the Grid configuration:

```bash
psql -d <database> -f SQL/grid_inline_edit_and_bulk_delete.sql
```

The migration adds:

- `pulsar.components_config.grid_editable BOOLEAN NOT NULL DEFAULT FALSE`
- One unique `GRID.BULK_DELETE` catalog definition. The page scope is selected on each user grant in `t_permit_usracc`.
- English and Persian dictionary entries for the new metadata, permission, and Grid actions.

Enable inline editing for a field explicitly:

```sql
UPDATE pulsar.components_config
SET grid_editable = TRUE,
    is_readonly = FALSE
WHERE component_name = '<grid_component_name>'
  AND field_name = '<field_name>'
  AND field_mode = 'list';
```

The default remains read-only. Only the list-mode metadata controls Grid inline editing.

## API

### Inline update

`PUT /dw/{component_name}/grid/inline-update/{primary_key_identity}?page_key={page_key}`

Payload:

```json
{
  "field": "field_name",
  "value": "new value"
}
```

The endpoint validates page membership, page UPDATE access, field metadata, primary-key immutability, current `where_clause` scope, and database type conversion.

### Bulk delete

`POST /dw/{component_name}/grid/bulk-delete?page_key={page_key}`

Payload:

```json
{
  "identities": ["identity-1", "identity-2"]
}
```

A request may contain at most 200 unique identities. Composite primary-key identities use the existing canonical identity representation. All records are validated and deleted in one database transaction.

## User Experience

- An edit control appears only for eligible fields when page UPDATE access is present.
- The cell editor exposes a save icon while editing.
- The Grid updates the in-memory row from the Backend response after a successful save.
- The bulk-delete action appears only when the user has page DELETE access, the page-scoped bulk-delete grant, and at least one selected row.
- A confirmation is required before bulk deletion.
- A successful bulk deletion refreshes the Grid using the existing Auto Retrieve behavior.

## Operational Notes

- Grant the unique `GRID.BULK_DELETE` permission through Permission Management and choose the required `page_key` for each user assignment. A GLOBAL assignment requires the additional explicit confirmation.
- Also grant ordinary page DELETE access; the new permission does not replace CRUD.
- Existing fields remain non-editable until `grid_editable` is enabled.
- Binary fields and primary-key fields cannot be edited inline.
- The API caps bulk operations at 200 records per request.
