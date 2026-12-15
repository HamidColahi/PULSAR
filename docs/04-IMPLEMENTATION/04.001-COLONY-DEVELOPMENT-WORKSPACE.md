# Colony Guidance Entry Point

- **Status:** Dedicated Colony workspace retired.
- **Current approach:** Execute `pulsar.fn_colony_guidance` directly from its registered Context Panel entry on the relevant Colony Cartable.

## Architecture Decision

The dedicated Colony Development Guidance toolbar button and modal workspace were removed. They duplicated the standard Panel Function entry point and introduced a separate permission and execution path without adding sufficient value.

The Context Panel is now the sole UI entry point for this function:

1. The function remains registered as a standard Panel Function against its Cartable.
2. The Context Panel displays it according to the existing panel registration and access metadata.
3. Selecting the function uses the standard `/functions/prepare`, `/functions/metadata`, and `/functions/execute` workflow.
4. Parameter binding, function authorization, and output configuration remain governed by the existing Panel Function infrastructure.
5. The configured output renderer and Pali Analyst remain capabilities of the standard function-result experience; they are not implemented by a Colony-specific workspace.

## Development Boundary

Colony methodology rules, analysis, development options, recommendations, and evidence assessment should be evolved in the database function `pulsar.fn_colony_guidance` and its database metadata. The frontend should remain a generic Panel Function client and should not contain Colony-specific decision logic.

## Verification Status

- The dedicated workspace component and toolbar entry have been removed from the frontend.
- The Colony function is no longer intercepted or hidden by special Context Panel logic.
- Local frontend build, browser execution, and end-to-end verification must be completed in the target PULSAR environment.
