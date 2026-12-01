# PULSAR Documentation

**Purpose:** Maintain implementation-oriented, evidence-based documentation for the PULSAR platform.

## Documentation governance

- PULSAR is the authoritative repository for PULSAR architecture, implementation, operational behavior, tests, and engineering decisions.
- PULSAR-COLONY remains the authoritative repository for the complete Colony methodology, original research material, and general methodological source documents.
- Only material directly needed to design, implement, verify, operate, or maintain PULSAR is curated into this repository.
- Curated copies must identify their source repository, source path, source version/date, and source commit when known.
- Markdown is the canonical editable format. PDF and DOCX are derived publication formats and must not become independently maintained sources.
- A copied document must be adapted to PULSAR's scope; it must not silently redefine the source methodology.
- Implementation status must be evidence-based. Proposed, partially implemented, and verified capabilities must be clearly distinguished.
- Documentation changes are part of the corresponding engineering work, not an optional final activity.

## Structure

| Directory | Responsibility |
|---|---|
| `01-FOUNDATION/` | PULSAR development manifest and curated engineering principles |
| `02-ARCHITECTURE/` | Platform and subsystem architecture |
| `03-METHODOLOGY/` | Colony concepts and rules required by PULSAR implementation |
| `04-IMPLEMENTATION/` | Implemented behavior, workflows, APIs, and component generation |
| `05-VERIFICATION/` | Test strategy, evidence, and verification records |
| `06-OPERATIONS/` | Setup, configuration, deployment, and maintenance |

Directories and documents are created incrementally when there is a concrete need.

## Source relationship

The original Golden Basics and Colony methodology are maintained in [PULSAR-COLONY](https://github.com/HamidColahi/PULSAR-COLONY). Documents in this repository are PULSAR-focused adaptations, not replacements for those originals.

## Change discipline

For every material implementation change:

1. Identify affected documentation.
2. Update the smallest relevant document in the same work item.
3. Record actual behavior and verification evidence.
4. Keep unresolved assumptions and limitations explicit.
5. Avoid duplicating information already maintained in an authoritative document.

## Current scope

This documentation set is being established incrementally. The presence of a document does not imply that every capability it describes is implemented. Each document must state its status and evidence boundary.
