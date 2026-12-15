# PULSAR Platform Architecture

**Document ID:** PULSAR-ARC-001  
**Version:** 1.0  
**Date:** 2026-12-03  
**Status:** Source-reviewed architecture baseline  
**Repository:** [HamidColahi/PULSAR](https://github.com/HamidColahi/PULSAR)  
**Reviewed branch:** `feature/colony-deterministic-guidance`

## 1. Architectural overview

PULSAR uses a metadata-driven, three-part application architecture:

1. **Frontend:** Vue 3 single-page application. It renders pages and reusable components using runtime metadata.
2. **Backend:** FastAPI application. It provides authentication, authorization, metadata resolution, shared business services, dynamic routes, and data operations.
3. **Database:** PostgreSQL. It stores business data, runtime metadata, permissions, translations, function definitions, and database-side business logic.

The application is not designed as a separate hard-coded page and API implementation for every business table. Shared runtime mechanisms interpret metadata and provide reusable behavior.

```mermaid
flowchart TD
    U[User] --> FE[Vue 3 Frontend]
    FE -->|HTTP / JSON / multipart| API[FastAPI Backend]
    API --> AUTH[Authentication and Access]
    API --> RT[Page and Component Runtime]
    API --> SVC[Application Services]
    RT --> META[(PostgreSQL Metadata)]
    AUTH --> META
    SVC --> DB[(PostgreSQL Business Data)]
    SVC --> FN[PostgreSQL Functions]
    FN --> DB
```

## 2. Frontend architecture

The frontend is located in `frontend/` and uses:

- Vue 3 Single File Components and JavaScript ES modules.
- Vite for development and production builds.
- Vue Router for navigation.
- Pinia for shared application state.
- Axios for backend requests.
- Tailwind CSS for styling.
- Shared composables for reusable runtime behavior.

Important source areas include:

| Path | Responsibility |
|---|---|
| `frontend/src/main.js` | Frontend application initialization. |
| `frontend/src/router/` | Client-side route definitions. |
| `frontend/src/pages/` | Application-level pages such as login and dashboard. |
| `frontend/src/components/pages/` | Generic and dynamic page containers. |
| `frontend/src/components/` | Reusable UI components, including grids, forms, panels, and tools. |
| `frontend/src/composables/` | Shared page, component, data, access, translation, and runtime logic. |
| `frontend/src/stores/` | Shared Pinia stores. |
| `frontend/src/utils/` | Shared frontend utilities. |

The generic page layer should coordinate runtime behavior rather than duplicate business-table-specific rules. Component names, field configuration, visibility, labels, and supported behaviors are resolved from metadata.

### 2.1 Frontend runtime responsibilities

- Request page runtime and component configuration.
- Render configured forms and grids.
- Maintain page and parent-record context.
- Call shared data endpoints for list, view, insert, update, and delete operations.
- Submit JSON or multipart data as required by configured fields.
- Use the shared translation mechanism for UI text.
- Apply user access and component behavior returned by the backend.

The frontend is not the authority for database primary-key or `where_clause` semantics. Those responsibilities belong to backend modules.

## 3. Backend architecture

The backend is located in `backend/`. The FastAPI application entry point is `backend/main.py`.

### 3.1 Application startup

At startup, `main.py`:

1. Loads CORS origins from `backend/shared_config/cors_origins.json`.
2. Creates the FastAPI application and middleware.
3. Registers static application routers.
4. Registers runtime and component-related routers.
5. Opens an asynchronous database session and calls `register_dynamic_routes`.
6. Disposes the shared SQLAlchemy engine during application shutdown.

Dynamic route registration therefore depends on database connectivity and the required runtime metadata being available at startup.

### 3.2 Backend responsibility map

| Area | Responsibility |
|---|---|
| `backend/main.py` | Application construction, middleware, static routers, runtime router registration, and lifecycle. |
| `backend/core/config.py` | Environment-based application settings. |
| `backend/core/database.py` | Shared asynchronous SQLAlchemy engine, session factory, and session dependency. |
| `backend/core/dynamic_routes.py` | Register routes for metadata-defined dynamic components. |
| `backend/core/page_runtime.py` | Resolve page runtime, page access, CRUD permission flags, and component membership. |
| `backend/core/component_base.py` | Resolve basic component metadata. |
| `backend/core/component_key.py` | Resolve primary-key identity and key values. |
| `backend/core/component_where.py` | Resolve request scope and `where_clause` semantics, including parameter placeholders. |
| `backend/core/component_data.py` | Execute dynamic CRUD, query, and binary-file operations. |
| `backend/general/` | Shared authentication, user, access, permissions, configuration, translations, and function execution areas. |
| `backend/reporting/` | Reporting services and filter validation. |
| `backend/source_trace/` | Source Trace backend functionality. |
| `backend/ai_avatar/` | AI Avatar backend services and routes. |
| `backend/colony/` | Colony application services and routes. |

This table identifies architectural ownership. It does not imply that every file in a package has been exhaustively documented here.

## 4. Dynamic page and component runtime

The runtime is metadata-driven. The database identifies which page exists, which components belong to it, and which component modes are available.

The page runtime endpoint resolves the authenticated user's access to a page and returns page-level information, CRUD permission flags, and component membership. Component configuration is obtained through the shared configuration mechanisms.

The dynamic route registration layer uses metadata from `pulsar.dynamic_components`. It does not own primary-key interpretation, `where_clause` interpretation, or `${parm[n]}` resolution.

### 4.1 End-to-end page flow

```mermaid
sequenceDiagram
    participant Browser
    participant Page as Generic Page
    participant API as FastAPI
    participant Runtime as Page Runtime
    participant DB as PostgreSQL
    Browser->>Page: Open page key
    Page->>API: Request page runtime
    API->>Runtime: Resolve authenticated page context
    Runtime->>DB: Read page access and component metadata
    DB-->>Runtime: Page level, permissions, components
    Runtime-->>Page: Runtime definition
    Page->>API: Request component configuration
    API->>DB: Read component and field configuration
    DB-->>API: Configured fields and controls
    API-->>Page: Component configuration
    Page-->>Browser: Render configured page
```

### 4.2 Dynamic CRUD flow

The shared CRUD layer reflects database table metadata and converts incoming values according to the reflected SQLAlchemy column types.

Ownership boundaries are deliberate:

- Primary-key identity is resolved by `component_key.py`.
- Request filtering and `where_clause` behavior are resolved by `component_where.py`.
- Basic component metadata is resolved by `component_base.py`.
- CRUD and query execution is handled by `component_data.py`.
- Query/database error handling is delegated to the shared query error handler.

Supported request body types include JSON and multipart form data. Multipart file fields are accepted only when the corresponding reflected database column is binary and the field is enabled by component metadata. File size and accepted MIME types are also validated from metadata.

## 5. Panel function execution

Panel functions are database functions made available through registered function metadata and user access controls. The function executor uses the declared parameter definitions and binding configuration to construct the call.

The binding implementation supports explicit source types such as:

- `SELECTED_RECORD`
- `PARENT_RECORD`
- `PROFILE`
- `STATIC`
- `USER_INPUT`

A binding must resolve from its declared source and path. It must not silently fall back to a parameter-name guess or arbitrary Python expression.

Function metadata is maintained in `pulsar.t_function_definition`; translations and access metadata are maintained through their corresponding database structures. New PostgreSQL functions must follow the NewFunc lifecycle in the [Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md).

For panel configuration and examples, see [Panel Function User Guide](../04-IMPLEMENTATION/PANEL-FUNCTION-USER-GUIDE.md) and [Panel Function Parameter Binding Design](../04-IMPLEMENTATION/PANEL-FUNCTION-PARAMETER-BINDING-DESIGN.md).

## 6. Database architecture

PostgreSQL has two related responsibilities:

1. Store application/business records.
2. Store the metadata and database-side logic that drive the application runtime.

The repository's `SQL/` directory contains schema definitions, function definitions, seed data, feature-specific changes, and incremental database scripts. Examples include:

- Dynamic component and page metadata.
- Function definition and function execution metadata.
- Translation dictionary.
- Grid personalization and sorting.
- Reporting and report-filter functionality.
- File upload metadata.
- Source Trace metadata.
- AI Avatar metadata.
- Colony concepts, scoring, and guidance.

There is currently no single, verified, all-in-one SQL bootstrap script or migration framework declared in the repository. Do not execute every SQL file alphabetically or assume every script is safe to re-run. Review each script's purpose, prerequisites, target schema, and current database state before applying it.

The database must be provisioned with the required PULSAR schema, application tables, roles, and metadata before the full application can run. The backend does not create the entire application schema automatically at startup.

## 7. Security and access boundaries

- Authentication identity is established by the backend authentication dependency.
- Page runtime access is resolved for the authenticated user.
- Page-level view/insert/update/delete flags are returned from access metadata.
- Data-changing endpoints must enforce their applicable authorization rules; frontend visibility is not a security boundary.
- Panel function execution must use registered function metadata and user access configuration.
- SQL filter input must be validated before it is used by reporting queries.
- Secrets and database credentials must remain outside source control.

Security behavior must be verified at the relevant endpoint and database boundary. A UI control being hidden does not prove that the corresponding backend operation is protected.

## 8. Subsystem boundaries

### 8.1 Reporting

Reporting functionality is implemented in the backend reporting area and corresponding frontend components. SQL filter expressions are validated against allowed field metadata and supported grammar. Reporting-specific rules must remain in the reporting subsystem rather than leaking into generic component CRUD.

### 8.2 Source Trace

Source Trace is a separate engineering subsystem with its own backend routes and frontend tool panel. Its access must be governed by the relevant permission metadata.

### 8.3 AI Avatar

AI Avatar has a dedicated backend package and frontend integration. AI output is an assistant capability; it must not silently replace authoritative database state, access checks, or explicit user decisions.

### 8.4 Colony

Colony integration is implemented in a dedicated backend package and associated database functions and metadata. The database-side Colony guidance function is the authoritative source for guidance decisions where that workflow is used. Application services validate the selected action and execute the corresponding database operation. Guidance and recommendation must remain distinct from mutation and persisted evidence.

The original Colony methodology remains authoritative in PULSAR-COLONY. PULSAR documentation contains only the curated material required for implementation.

## 9. Architecture change rules

For a material architecture change:

1. Identify the owning layer and the existing source of truth.
2. Trace the initiating caller through routing, authorization, service logic, data access, and persistence.
3. Reuse shared mechanisms instead of introducing a parallel implementation.
4. Define compatibility, migration, and rollback considerations.
5. Add or update tests.
6. Update the smallest relevant architecture and implementation documents.
7. Report verified behavior separately from assumptions and planned work.

These rules apply the PULSAR GB adaptation, especially GB-05, GB-06, GB-08, GB-10, GB-11, GB-13, GB-15, GB-17, and GB-20.
