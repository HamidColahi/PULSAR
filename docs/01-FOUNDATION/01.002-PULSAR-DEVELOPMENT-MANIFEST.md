# PULSAR Development Manifest

**Document ID:** PULSAR-MAN-001  
**Version:** 1.1  
**Date:** 2026-12-09  
**Status:** Adopted working baseline  
**Scope:** PULSAR platform engineering and evolution  
**Source basis:** Golden Basics (GB-01–GB-24), Colony methodology material migrated into PULSAR, and the PULSAR project decisions  
**Historical provenance:** https://github.com/HamidColahi/PULSAR-COLONY (archived; no longer maintained)  
**Historical source location:** `01-FOUNDATION/01-METHODOLOGY/Golden Basics(GB)/` (PULSAR-COLONY archive)

## 1. Purpose

This manifest defines the engineering commitments governing the design, implementation, debugging, verification, documentation, and controlled evolution of PULSAR.

This is the maintained PULSAR engineering manifest. PULSAR is the sole active repository for platform work and its documentation. PULSAR-COLONY is a read-only historical archive; it is not an active authority or a destination for updates. Required Golden Basics and Colony methodology material is maintained under PULSAR/docs, with historical provenance recorded where relevant.

## 2. Governing commitments

### 2.1 Build only what exists

Never describe a proposed capability as implemented. State the actual implementation status and distinguish design, partial implementation, implementation, and verified behavior.

### 2.2 Prefer the smallest correct change

Choose the smallest change that satisfies the requirement without weakening architecture, correctness, security, or maintainability. Avoid speculative abstractions and unnecessary complexity.

### 2.3 Define before implementing

Clarify the concept, responsibility, inputs, outputs, constraints, state transitions, and acceptance conditions before introducing implementation logic.

### 2.4 Make every capability operational

A design is not complete merely because its code exists. Identify how it is invoked, configured, authorized, observed, tested, and used in the actual application.

### 2.5 Preserve separation of concerns

Keep presentation, routing, application services, domain rules, persistence, and infrastructure responsibilities distinct. Reuse shared mechanisms instead of creating parallel implementations.

### 2.6 Preserve end-to-end traceability

For each important behavior, be able to trace the initiating UI or caller through API routing, authorization, service logic, data access, and resulting state. Preserve the relationship between requirements, rules, code, tests, and evidence.

### 2.7 Test early and verify with evidence

Create or update tests as part of implementation. Report actual test commands and results. Do not infer success from code inspection alone.

### 2.8 Observe before concluding

Inspect the actual source, runtime behavior, database state, logs, and test results relevant to the question. Separate observed facts from hypotheses and recommendations.

### 2.9 Treat failures as evidence

Capture the exact failure, identify its layer and reproducibility, and use it to refine the diagnosis. Do not hide failures or make unsupported claims of resolution.

### 2.10 Maintain one authoritative source

Avoid duplicate definitions of the same rule, configuration, permission, translation, or business concept. Reuse the established source of truth and explicitly identify curated copies.

### 2.11 Preserve existing state and behavior

Before changing code or data, identify what must remain unchanged. Prefer reversible, scoped changes. Database mutations and destructive operations require explicit control and verification.

### 2.12 Evolve in controlled stages

Separate stages and environments. Make assumptions, dependencies, migration requirements, and compatibility effects explicit. Do not silently expand scope.

### 2.13 Make work reproducible

Record relevant branch, file, configuration, command, test, and migration details so another developer can reproduce the result.

### 2.14 Be explicit about uncertainty

Identify missing evidence, unsupported transitions, assumptions, and limitations. Do not convert uncertainty into a definitive rule or automated action.

### 2.15 Keep documentation aligned with reality

Update relevant technical documentation when architecture, behavior, interfaces, configuration, or operational procedures change. Documentation must describe the implemented state and clearly label future proposals.

### 2.16 NewFunc: controlled function registration

Every new PostgreSQL function introduced into PULSAR must follow the NewFunc registration lifecycle. Creating the database object alone does not complete the implementation.

Mandatory requirements:

1. Install the function definition in its target schema before registering it.
2. Add a meaningful English-language `COMMENT ON FUNCTION` for the exact function signature. The comment must explain purpose, behavior, and important side effects or read-only guarantees; a generic or empty comment is insufficient.
3. Capture the installed definition from PostgreSQL using `pg_get_functiondef`; do not register an independently reconstructed or potentially stale source string.
4. Register the installed source and its metadata in `pulsar.t_function_definition`, including schema, call template, description, documentation, return type, parameter definition, and output definition where applicable.
5. Register the function title in `pulsar.translation_dictionary` for both `en` and `fa`.
6. New definitions start in `DRAFT` with `is_active = FALSE`. Move through testing and explicit verification before activation; never activate merely because registration succeeded.
7. Do not silently overwrite a previously registered source when the installed source differs. Require explicit versioning and preserve the prior version/history according to the repository's versioning policy.
8. Verify the installed signature, English function comment, repository source, metadata, both translations, and relevant behavior. Report actual test evidence and any deployment steps not yet performed.

NewFunc is complete only when the database object, repository metadata, translations, documentation comment, and verification evidence are aligned.

### 2.17 Separate output contracts from presentation configuration

A Function's return contract and its presentation configuration are separate metadata responsibilities. Synchronizing `output_definition` must not silently create, replace, or mutate renderer configurations. Presentation provisioning must consume the registered output contract, use only explicitly supported deterministic profiles, preserve existing custom configurations, and report unsupported contracts as unresolved. Where the same provisioning capability is exposed through SQL and an application workflow, one implementation must be canonical and the other must delegate to it rather than maintain divergent mapping logic.

## 3. Colony-specific boundary

When PULSAR implements Colony:

- Colony's original methodology and Table 1 remain the methodological authority.
- PULSAR code must evaluate explicit rules and observed project evidence; it must not invent missing Colony transitions.
- A rule, a record, evidence, an assessment, and an executed mutation are distinct concepts.
- A matching rule does not by itself prove that a Work Product is complete.
- Pali assistants support analysis and interpretation; they do not replace authoritative methodology, persisted project state, developer selection, or controlled execution.
- Developer approval and explicit selection must be preserved wherever the workflow requires them.

## 4. Engineering decision order

Apply the following practical priority when working on PULSAR:

1. IMPLEMENT
2. DEBUG
3. TRACE
4. DESIGN
5. DOCUMENT

Documentation remains a required part of each material implementation or architecture change; its position in this ordering does not make it optional.

## 5. Source and status

This document is the active engineering manifest for PULSAR. Any source material retained from the former PULSAR-COLONY repository is historical provenance only; the maintained and operational interpretation is the version stored in PULSAR/docs. Do not direct ongoing implementation or documentation updates to the archived repository.

The detailed PULSAR Golden Basics (GB-01 through GB-24) are maintained in [Golden Basics for PULSAR](./GOLDEN-BASICS.md).


### 2.18 Provision Panel bindings only from explicit metadata

Panel parameter bindings are contextual configuration for a specific Cartable Function Panel, while the Function parameter contract remains global. Runtime preparation may create a missing binding only when the corresponding parameter declares a valid `panel_binding` source explicitly. Parameter names must never be used to infer source fields. Identical active bindings remain unchanged; inactive or conflicting rows are preserved and surfaced for review. Required parameters without explicit metadata remain unresolved, and optional unbound parameters may use PostgreSQL defaults. Provisioning must run behind backend authorization, be idempotent and transactional, and must not create Panel placements, grant permissions, activate Functions, or execute a Function.
