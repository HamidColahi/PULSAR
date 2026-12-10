# Colony Development Workspace

- **Status:** Implemented in the frontend; local runtime verification pending.
- **Scope:** One authorized entry point for Colony development guidance, Product Backlog (PB) guidance execution, and the configured Pali Analyst experience.

## User Experience

The Colony toolbar action opens a full-screen modal workspace with two sections:

1. **Development Guidance**
   - Loads the existing read-only project/PB/SB development options.
   - Shows the current assessment, backlog summary, warnings, and recommended actions.
   - Allows the developer to inspect a PB and refresh its guidance.
   - Keeps existing explicit Colony action confirmation and execution behavior.

2. **PB Analysis & Pali**
   - Runs the registered `pulsar.fn_colony_guidance` Panel Function for the selected PB.
   - Uses the existing `/functions/prepare`, `/functions/metadata`, and `/functions/execute` workflow.
   - Renders the function's configured output through `FunctionResultViewer`.
   - The Pali Analyst control remains governed by the output metadata (avatar manager and output configuration IDs); it is not hard-coded into the workspace.
   - If the function metadata declares user-input parameters, the inputs are rendered inside this workspace and submitted through the existing Panel Function handler.

## Context and Routing

- The workspace context is derived from the current Colony page, selected Grid record, navigation record, runtime context, and parent-record context.
- PB selection in the guidance section supplies the selected PB ID to the function execution context.
- For users with effective `COLONY.GUIDANCE.VIEW`, the duplicate `pulsar.fn_colony_guidance` Context Panel entry is hidden because the toolbar workspace is the unified entry point. If the function is invoked through a stale panel state, it is routed into **PB Analysis & Pali**. Users who have the Panel Function grant but not the workspace permission retain the normal generic Panel Function dialog.
- Other Panel Functions continue to use the generic Panel Function dialog.
- The function identity and Cartable key are supplied by the authorized Context Panel metadata event; the workspace does not synthesize a function name or guess its Cartable mapping.
- If no authorized Panel Function registration is returned for the current Cartable, execution is disabled with an explanatory message rather than attempting an unauthorized call.
- The Colony workspace automatically opens the configured Pali Analyst when the output metadata contains both an Avatar Manager ID and an Output Configuration ID.

## Security

- The toolbar entry is shown only when the effective `COLONY.GUIDANCE.VIEW` permission is present on a Colony page and a valid project context exists.
- Existing Colony API authorization remains authoritative.
- Panel Function authorization and parameter-binding validation remain server-side. The workspace does not bypass the registered Panel Function workflow.

## Deployment

Run the translation migration after pulling the branch:

```bash
psql -d <database> -f SQL/colony_development_workspace_translations.sql
```

The migration is idempotent and upserts English and Persian labels.

## Verification Status

- GitHub source updates committed.
- No local frontend build, browser test, backend execution, or SQL migration was run by the assistant.
- End-to-end verification is pending in the user's PULSAR environment.
