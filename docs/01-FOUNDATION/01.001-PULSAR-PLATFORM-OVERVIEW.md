# PULSAR Platform Overview

**Document ID:** PULSAR-OVW-001  
**Version:** 1.0  
**Date:** 2026-12-03  
**Status:** Implementation-oriented overview  
**Repository:** [HamidColahi/PULSAR](https://github.com/HamidColahi/PULSAR)  
**Baseline branch:** `feature/colony-deterministic-guidance`

## 1. What PULSAR is

PULSAR is a metadata-driven business application platform. It combines a Vue 3 user interface, a FastAPI application backend, and PostgreSQL metadata and business data. Pages and reusable components are resolved from database metadata rather than being implemented as one hard-coded frontend page for every business table.

The platform provides shared runtime capabilities for dynamic pages, DataWindow-style forms and grids, CRUD operations, user access, translations, configurable components, and database function execution from panels. Additional subsystems include reporting, Source Trace engineering tools, AI Avatar services, and Colony development guidance.

PULSAR is both an application platform and an engineering environment. Its implementation is expected to remain traceable, metadata-driven, testable, and governed by the PULSAR adaptation of Golden Basics.

## 2. Main capabilities

| Capability | Responsibility |
|---|---|
| Dynamic pages | Resolve page structure, component membership, page level, and access from metadata. |
| Dynamic components | Render reusable forms and grids from component and field configuration. |
| Data access | Provide shared CRUD and query operations against reflected PostgreSQL tables. |
| Runtime metadata | Resolve component configuration, keys, filters, and page composition. |
| User access | Authenticate users and resolve page/function permissions. |
| Panel functions | Execute registered PostgreSQL functions with metadata-defined parameter bindings. |
| Translations | Resolve UI text from the shared translation dictionary. |
| Reporting | Provide report generation and validated filter functionality. |
| Source Trace | Support source and architecture tracing. |
| AI Avatar | Provide AI-assisted application capabilities through dedicated backend services. |
| Colony | Integrate Colony development guidance and scoring workflows while retaining the methodology's authoritative rules. |

A capability must be described as implemented only to the extent supported by source code and verification evidence. A module's presence does not imply that every planned workflow is complete.

## 3. Technology baseline

- **Frontend:** Vue 3, JavaScript ES modules, Vue Router, Pinia, Axios, Tailwind CSS, and Vite.
- **Backend:** Python, FastAPI, Pydantic, SQLAlchemy async, and Uvicorn.
- **Database:** PostgreSQL, accessed asynchronously by the application.
- **Metadata:** PostgreSQL tables and functions define page, component, field, permission, function, translation, and other runtime configuration.

The exact dependency versions are maintained in the repository dependency manifests. See [Local Installation and Setup](../06-OPERATIONS/LOCAL-INSTALLATION-AND-SETUP.md) and [Configuration and Dependencies](../06-OPERATIONS/CONFIGURATION-AND-DEPENDENCIES.md).

## 4. Architectural principle

The database is the source of truth for runtime metadata. The frontend requests page and component metadata and renders the resulting configuration through shared components. The backend resolves metadata and applies authentication, authorization, validation, data conversion, and persistence.

The architecture avoids duplicating table-specific rules in the frontend or in generic routing code. Shared responsibilities have explicit owners; for example:

- `component_key.py` owns primary-key identity resolution.
- `component_where.py` owns `where_clause` semantics and `${parm[n]}` resolution.
- `component_data.py` owns dynamic CRUD and query execution.
- `component_base.py` owns basic component metadata access.

See [PULSAR Platform Architecture](../02-ARCHITECTURE/PULSAR-PLATFORM-ARCHITECTURE.md) for the end-to-end flows and module boundaries.

## 5. Engineering governance

PULSAR engineering follows the adopted GB-01 through GB-24 adaptation documented in [Golden Basics for PULSAR](GOLDEN-BASICS.md), together with the [PULSAR Development Manifest](PULSAR-DEVELOPMENT-MANIFEST.md).

The practical commitments include:

1. Build and report only what exists.
2. Prefer the smallest correct change.
3. Define responsibilities and contracts before implementation.
4. Preserve separation of concerns and end-to-end traceability.
5. Test early and report evidence rather than assumptions.
6. Maintain one authoritative source for each shared rule.
7. Preserve existing state and evolve the platform in controlled stages.
8. Keep technical documentation in English and aligned with actual behavior.

Every material implementation change must update the relevant documentation and verification evidence.

## 6. Documentation map

- [Documentation index](../README.md)
- [Golden Basics](GOLDEN-BASICS.md)
- [Development Manifest](PULSAR-DEVELOPMENT-MANIFEST.md)
- [Platform Architecture](../02-ARCHITECTURE/PULSAR-PLATFORM-ARCHITECTURE.md)
- [Local Installation and Setup](../06-OPERATIONS/LOCAL-INSTALLATION-AND-SETUP.md)
- [Configuration and Dependencies](../06-OPERATIONS/CONFIGURATION-AND-DEPENDENCIES.md)
- [Testing and Verification](../05-VERIFICATION/TESTING-AND-VERIFICATION.md)
- [Git Workflow](../GIT-WORKFLOW.md)

## 7. Scope and limitations

This overview describes the repository baseline, not a production deployment guarantee. Production topology, secrets management, database backup/restore, reverse proxy, TLS termination, and deployment automation must be specified and verified separately before production use.
