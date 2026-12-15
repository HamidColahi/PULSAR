# Golden Basics for PULSAR

**Document ID:** PULSAR-GB-001  
**Version:** 1.0  
**Date:** 2026-12-02  
**Status:** Adopted working adaptation  
**Historical source provenance:** PULSAR-COLONY, `01-FOUNDATION/01-METHODOLOGY/Golden Basics(GB)/GB.pdf` (archived; no longer maintained)  
**Source principles:** GB-01 through GB-24

This is the maintained PULSAR Golden Basics reference. It preserves the 24 Golden Basics identifiers and defines their practical application to PULSAR engineering. PULSAR is the sole active documentation source; PULSAR-COLONY is a read-only historical archive.

| ID | Principle | PULSAR application |
|---|---|---|
| GB-01 | Build First | Report only capabilities that are actually implemented; distinguish plans from working behavior. |
| GB-02 | Minimality | Make the smallest sufficient change and avoid unnecessary complexity. |
| GB-03 | Define First | Define concepts, responsibilities, contracts, and acceptance conditions before implementation. |
| GB-04 | Operationality | Ensure a capability can be invoked, configured, authorized, observed, and used. |
| GB-05 | Separation | Preserve clear boundaries between UI, API, services, domain logic, data access, and infrastructure. |
| GB-06 | Traceability | Trace behavior from its initiating caller through routing, services, persistence, and outcome. |
| GB-07 | Test Early | Add or update tests during implementation, not only after it. |
| GB-08 | Evidence First | Base conclusions on source, runtime, database, logs, and test evidence. |
| GB-09 | Observe Before Conclude | Inspect the actual state before diagnosing or recommending a change. |
| GB-10 | No Duplication | Reuse existing shared logic and avoid duplicate rules or mechanisms. |
| GB-11 | Single Source | Maintain one authoritative definition for each rule, configuration, and shared concept. |
| GB-12 | Minimal Change | Limit modifications to the required scope and avoid unrelated refactoring. |
| GB-13 | Preserve State | Protect existing data, behavior, and user state unless a change is explicitly required. |
| GB-14 | Failure as Evidence | Treat errors and failures as diagnostic evidence; do not conceal or dismiss them. |
| GB-15 | Controlled Evolution | Evolve the platform incrementally with explicit compatibility and migration considerations. |
| GB-16 | Stage Isolation | Keep development stages and environments isolated and controlled. |
| GB-17 | Reproducibility | Record enough context to reproduce implementation, tests, and observed results. |
| GB-18 | Explicitness | Make assumptions, constraints, dependencies, permissions, and limitations explicit. |
| GB-19 | Concept Before Prose | Establish the underlying concept and its relationships before writing explanatory documentation. |
| GB-20 | Document Reality | Document actual implemented behavior; label proposals and incomplete work accurately. |
| GB-21 | No Unnecessary Complexity | Prefer straightforward solutions over needless abstractions and indirection. |
| GB-22 | Principle → Test → Observation → Correction | Apply a disciplined cycle: derive a test, observe the result, and correct based on evidence. |
| GB-23 | Technical Documentation in English | Maintain canonical technical documentation in English for consistency and collaboration. |
| GB-24 | English-First Glossary | Define technical terms in English first, followed by a concise Persian equivalent where useful. |

## Application rules

1. Apply these principles to source code, database changes, APIs, UI behavior, tests, and technical documentation.
2. When principles appear to conflict, preserve correctness, security, traceability, and existing validated behavior; record the trade-off.
3. Do not use a principle as a substitute for inspecting the actual system.
4. For Colony-related functionality, apply these principles together with the authoritative Colony methodology and Table 1.
5. Update this document only through a deliberate, reviewed change. Do not silently change the meaning of an existing GB identifier.

## Historical source provenance

- Archived repository: [PULSAR-COLONY](https://github.com/HamidColahi/PULSAR-COLONY)
- Historical source directory: `01-FOUNDATION/01-METHODOLOGY/Golden Basics(GB)/`
- Historical source file: `GB.pdf`
- Archive status: read-only; no future maintenance or implementation updates are to be made there.
- Active maintained reference: this file in `PULSAR/docs/01-FOUNDATION/GOLDEN-BASICS.md`.
