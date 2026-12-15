# PULSAR Documentation

**Purpose:** Maintain implementation-oriented, evidence-based documentation for the PULSAR platform.

## فارسی

- [فهرست مستندات فارسی](./fa/README.md) — نقطه شروع اسناد فارسی و وضعیت پوشش ترجمه.

## Persian documentation

- [Persian documentation index](./fa/README.md) — dedicated Persian documentation, translations, and coverage matrix.

## Security and database governance

- [Security and Authorization Model](./02-ARCHITECTURE/SECURITY-AND-AUTHORIZATION-MODEL.md) — authentication, page access, permission scope, and backend enforcement.
- [Database Change Governance](./06-OPERATIONS/DATABASE-CHANGE-GOVERNANCE.md) — review, deployment, audit, and verification of SQL changes.

## Start here

- [PULSAR Platform Overview](./01-FOUNDATION/PULSAR-PLATFORM-OVERVIEW.md) — what PULSAR is, its main capabilities, technology stack, and governance.
- [PULSAR Platform Architecture](./02-ARCHITECTURE/PULSAR-PLATFORM-ARCHITECTURE.md) — frontend/backend/database boundaries and end-to-end runtime flows.
- [Navigation Management (EN)](./02-ARCHITECTURE/NAVIGATION-MANAGEMENT-EN.md) — metadata-driven navigation groups, page assignments, and administration security.
- [مدیریت ناوبری (FA)](./fa/02-معماری/مدیریت-ناوبری.md) — راهنمای فارسی معماری و مدیریت گروه‌ها و صفحات منو.
- [Local Installation and Setup](./06-OPERATIONS/LOCAL-INSTALLATION-AND-SETUP.md) — prepare the development environment and run the application.
- [Configuration and Dependencies](./06-OPERATIONS/CONFIGURATION-AND-DEPENDENCIES.md) — dependency ownership, environment variables, database URL, and CORS.
- [Testing and Verification](./05-VERIFICATION/TESTING-AND-VERIFICATION.md) — automated test commands, smoke checks, and evidence reporting.
- [Git Workflow](./GIT-WORKFLOW.md) — local-to-remote synchronization.

## Documentation governance

- PULSAR is the sole active and authoritative repository for all PULSAR source code, architecture, implementation, operational behavior, tests, engineering decisions, and maintained documentation.
- The complete working documentation set, including Colony methodology material required by PULSAR, is maintained under this repository's `docs/` directory.
- PULSAR-COLONY is archived and is not an active development or documentation-maintenance location. Do not create new updates there.
- Historical source provenance may be recorded when useful, but it does not make the archived repository an active authority or a destination for future changes.
- Migrate any remaining required Colony source documents into `PULSAR/docs/` before relying on them as maintained PULSAR references.
- Markdown is the canonical editable format. PDF and DOCX are derived publication formats and must not become independently maintained sources.
- A copied document must be adapted to PULSAR's scope; it must not silently redefine the source methodology.
- Implementation status must be evidence-based. Proposed, partially implemented, and verified capabilities must be clearly distinguished.
- Documentation changes are part of the corresponding engineering work, not an optional final activity.

## Current documents

### Foundation
- [PULSAR Platform Overview](./01-FOUNDATION/PULSAR-PLATFORM-OVERVIEW.md)
- [PULSAR Development Manifest](./01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md) — engineering commitments and governance.
- [Golden Basics for PULSAR](./01-FOUNDATION/GOLDEN-BASICS.md) — maintained PULSAR engineering principles GB-01 through GB-24.

### Architecture
- [PULSAR Platform Architecture](./02-ARCHITECTURE/PULSAR-PLATFORM-ARCHITECTURE.md)

### Methodology
- [Colony Methodology Implementation Master Plan](./03-METHODOLOGY/COLONY-METHODOLOGY-IMPLEMENTATION-MASTER-PLAN.md)
- [Colony Scoring Model](./03-METHODOLOGY/COLONY-SCORING-MODEL.md)
- [Activity Diagram Standard for Colony](./03-METHODOLOGY/ACTIVITY-DIAGRAM-STANDARD.md) — UML 2.5.1 modelling contract and Colony Element elaboration/saturation rules.
- Colony methodology and research material required for ongoing PULSAR work is maintained in this repository; historical provenance is recorded in the relevant documents.

### Implementation

- [Coded Pages — Introduction and Developer Guide](./04-IMPLEMENTATION/CODED-PAGE-TEMPLATE.md) — architecture and operational guide for dedicated frontend/backend pages integrated with PULSAR authentication, authorization, Dashboard, and Context Panel.
- [صفحات کدنویسی‌شده — معرفی و راهنمای توسعه](./fa/04-پیاده‌سازی/صفحات-کدنویسی‌شده.md) — نسخه فارسی راهنمای Coded Pages.

- [Pali Avatar Portrait](04-IMPLEMENTATION/PALI-AVATAR-PORTRAIT.md) — Metadata-driven portrait asset and configuration for Pali Analyst.
- [Metadata-Driven Navigation](./04-IMPLEMENTATION/METADATA-DRIVEN-NAVIGATION.md) — permission-filtered navigation groups, quick search, Favorites, Recent Pages, and animated PULSAR workspace hero.
- [Cosmic Login Experience](./04-IMPLEMENTATION/COSMIC-LOGIN-EXPERIENCE.md) — animated deep-space login backdrop, rotating galaxy, prominent pulsar, responsive layout, and reduced-motion support.

- [Colony Intelligent Development Guidance](./04-IMPLEMENTATION/COLONY-INTELLIGENT-DEVELOPMENT-GUIDANCE.md)
- [Colony Table 1 State Matrix and Guidance Engine](./04-IMPLEMENTATION/COLONY-TABLE1-STATE-MATRIX-AND-GUIDANCE-ENGINE.md) — proposed full-rule evaluation, selectable development options, controlled PB/SB planning, and lifecycle evolution.
- [Colony Scoring Lifecycle Integration](./04-IMPLEMENTATION/COLONY-SCORING-LIFECYCLE.md)
- [Panel Function User Guide](./04-IMPLEMENTATION/PANEL-FUNCTION-USER-GUIDE.md)
- [Panel Function Parameter Binding Design](./04-IMPLEMENTATION/PANEL-FUNCTION-PARAMETER-BINDING-DESIGN.md)
- [Support and Feedback Inbox](./04-IMPLEMENTATION/SUPPORT-AND-FEEDBACK-INBOX.md) — asynchronous reports, formal support responses, image/screenshot attachments, permissions, lifecycle, unread badge, and page-specific status indicator.
- [Grid Markdown Field Rendering](./04-IMPLEMENTATION/GRID-MARKDOWN-FIELD-RENDERING.md) — per-field TEXT/MARKDOWN presentation in the existing expanded Grid viewer, with sanitized Markdown preview.
- [Grid Auto Retrieve and Server-Side Search](./04-IMPLEMENTATION/GRID-AUTO-RETRIEVE.md) — developer defaults, per-user overrides, manual refresh behavior, Report Generator execution gating, and metadata-authorized database filtering.
- [PULSAR Documentation Manager](./04-IMPLEMENTATION/DOCUMENTATION-MANAGER.md) — in-app Markdown browsing, sanitized preview, permission-controlled editing, optimistic concurrency, and Git history comparison.
- [Form Context Auto-Binding and Primary-Key Protection](./04-IMPLEMENTATION/FORM-CONTEXT-AUTO-BINDING.md) — automatic INSERT/UPDATE form initialization from parent and Grid context, immutable primary-key fields, and full-card editable/read-only visual distinction.
- [Permission Management and Toolbar Authorization](./04-IMPLEMENTATION/PERMISSION-MANAGEMENT.md) — effective-grant visibility, scoped backend enforcement, authentication-state handling, and audit history.
- [Missing Translation Runtime Warnings](./04-IMPLEMENTATION/MISSING-TRANSLATION-WARNINGS.md) — missing page/field translation detection, WARNING-level Runtime Error Log entries, and lookup caching.
- [Renderer Access Management and Multi-Format Export](./04-IMPLEMENTATION/RENDERER-ACCESS-AND-EXPORTS.md) — page-scoped user grants, permission-filtered format menu, and full-result Grid/Report Generator exports to PDF, XLSX, CSV, Markdown, and DOCX.

### Verification
- [Testing and Verification](./05-VERIFICATION/TESTING-AND-VERIFICATION.md)

### Operations
- [Local Installation and Setup](./06-OPERATIONS/LOCAL-INSTALLATION-AND-SETUP.md)
- [Configuration and Dependencies](./06-OPERATIONS/CONFIGURATION-AND-DEPENDENCIES.md)

## Documentation structure

| Directory | Responsibility |
|---|---|
| `fa/` | Persian documentation, translations, glossary, and translation coverage. |
|---|---|
| `01-FOUNDATION/` | Platform overview, development manifest, and curated engineering principles. |
| `02-ARCHITECTURE/` | Platform and subsystem architecture. |
| `03-METHODOLOGY/` | Colony concepts and rules required by PULSAR implementation. |
| `04-IMPLEMENTATION/` | Implemented behavior, workflows, APIs, and component generation. |
| `05-VERIFICATION/` | Test strategy, evidence, and verification records. |
| `06-OPERATIONS/` | Setup, configuration, deployment, and maintenance. |

Directories and documents are created incrementally when there is a concrete need.

## Source relationship

PULSAR's maintained Golden Basics, Development Manifest, Colony methodology references, and implementation documentation belong in this repository under `docs/`. [PULSAR-COLONY](https://github.com/HamidColahi/PULSAR-COLONY) is a read-only historical archive only; it is not updated and is not the active source of truth for ongoing PULSAR work.

## Change discipline

For every material implementation change:

1. Identify affected documentation.
2. Update the smallest relevant document in the same work item.
3. Record actual behavior and verification evidence.
4. Keep unresolved assumptions and limitations explicit.
5. Avoid duplicating information already maintained in an authoritative document.

## Current scope and evidence boundary

The presence of a document does not imply that every capability it describes is complete or production-ready. Each document must state its scope, status, and evidence boundary. Operational instructions must be checked against the current source and dependency manifests.

- [Grid Editing Experience](./04-IMPLEMENTATION/GRID-EDITING-EXPERIENCE.md)
