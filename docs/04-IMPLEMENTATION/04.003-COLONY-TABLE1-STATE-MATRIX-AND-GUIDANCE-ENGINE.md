# Colony Table 1 State Matrix and Development Guidance Engine

| Document metadata | Value |
|---|---|
| Document ID | COL-ARCH-GUIDANCE-002 |
| Version | 1.2 |
| Date | 2026-12-11 |
| Status | Architecture specification with actionable guidance and selected PB/SB planning work-item creation implemented in source; database deployment and integration verification pending |
| Scope | Evolution of `pulsar.fn_colony_guidance` and its controlled PB/SB planning workflow |
| Repository | PULSAR |
| Governing standards | Golden Basics GB-01–GB-24; PULSAR Development Manifest |
| Related document | [Colony Intelligent Development Guidance Workflow](./COLONY-INTELLIGENT-DEVELOPMENT-GUIDANCE.md) |

## 1. Purpose

This document defines the target architecture for evolving `pulsar.fn_colony_guidance` from a limited next-step guidance function into a comprehensive, Table 1-driven development decision-support mechanism.

The engine must use the complete content and relationships of `pulsar.table_1` to evaluate the actual state of a Colony project, identify every currently applicable development possibility, explain those possibilities, and present one or more selectable options to the development team.

The team may select one or multiple compatible options in a single interaction. After explicit selection, PULSAR creates the corresponding planning record or records in Product Backlog (PB) and/or Sprint Backlog (SB), according to the selected Table 1 rules and the validated project state.

The created records are planning commitments and work ownership structures. They are not evidence that the underlying analysis, design, implementation, or verification has already been completed.

This cycle continues throughout the commercial system's useful life: initial development, elaboration, construction, transition, operation, support, maintenance, response to change, and further evolution.

## 2. Architectural Intent

The intended cycle is:

**Observe Project State → Evaluate Table 1 → Build State/Rule Matrix → Derive Feasible Options → Explain and Prioritize → Developer Selects → Validate Selection → Create PB/SB Planning Records → Complete Owned Work → Re-evaluate**

The cycle is repeatable and graph-based. It is not a fixed sequence of screens or a hard-coded list of development phases.

The architecture has five governing principles:

1. **Table 1 is the methodological authority.** The engine must derive rule applicability and allowed transitions from the actual Table 1 records and their relationships.
2. **Project records are evidence of project state.** A Table 1 rule is not complete merely because it exists; applicability must be evaluated against the current PB/SB records and their verified relationships.
3. **Guidance is decision support, not autonomous project control.** The engine recommends; the development team decides.
4. **Selection is distinct from execution.** A displayed option does not create a PB/SB record until it is explicitly selected and revalidated.
5. **The lifecycle does not stop at initial delivery.** New business needs, defects, operational feedback, regulatory changes, and maintenance findings can reactivate Colony analysis and planning.

## 3. Scope and Current Architectural Boundary

### 3.1 Target function

The primary guidance entry point remains:

`pulsar.fn_colony_guidance`

It is responsible for evaluating the current project context against Table 1 and returning a structured guidance result. The function must not become a second source of Colony rules or a hard-coded workflow engine.

### 3.2 Standard Panel invocation

The function is to be invoked through PULSAR's standard Function Panel mechanism. The design does not introduce a separate Colony Guidance button, custom guidance workspace, or page-specific interaction path.

The standard Panel remains responsible for invocation, access control, parameter binding, and presentation of the Function result. The guidance result must be structured so that the standard result experience can expose recommendations and, where supported by the approved interaction contract, selectable actions.

### 3.4 Current behavior baseline

The current implementation preserves the standard Function Panel and read-only pulsar.fn_colony_guidance entry point. The developer-facing Rule Evaluation Matrix now contains only currently actionable recommendations; blocked, invalid, duplicate, unresolved, and non-creation Update rules are excluded from that table. The Owner Dependency Matrix is no longer presented as a separate diagnostic table; verified Owner work-item information is attached to each recommendation.

The existing Inception and Primary Use Case handlers remain supported. Other owner-dependent Table 1 rules can be offered as selectable PB/SB planning options when the active Owner work item satisfies the declared Start State and no matching planning record exists. The Table 1 Action describes the work to be performed (for example, Insert or Update); selecting the recommendation creates a PB/SB planning record for that work. The generic creation handler revalidates the rule, Owner, Start State, project, and parent PB context.

### 3.3 Separation of responsibilities

| Responsibility | Authoritative component |
|---|---|
| Colony rule definitions and rule relationships | `pulsar.table_1` |
| Current project, PB, and SB facts | Existing project and backlog records |
| Deterministic rule matching and feasible-transition evaluation | Database guidance logic |
| Methodological interpretation and explanatory analysis | Pali Analyst, constrained by verified evidence and Table 1 |
| Developer choice | Authorized development-team member |
| Creation of approved planning records | Controlled, permission-checked database operation |
| Contribution scoring and score history | Existing Colony scoring lifecycle and ledger |
| Record detail completion | The developer who owns the relevant SB work item, under the applicable workflow |

Pali Analyst may explain a rule, identify missing information, compare alternatives, and draft a development rationale. It must not invent a Table 1 transition, treat an assumption as a fact, or independently authorize database mutation.

## 4. Table 1 as the Complete Rule Source

### 4.1 Use every available field

The matrix generator must inspect all applicable columns and relationships in the current `pulsar.table_1` definition. The currently known structure includes:

| Field | Role in evaluation |
|---|---|
| `row_no` | Stable identity of the source rule row; used for traceability, not as a hard-coded branch selector |
| `pbi_sbi` | Identifies the target record/product category associated with the rule |
| `rp` | Supplies the rule's relative-priority expression or value |
| `backlog` | Identifies the intended PB or SB destination |
| `start_state` | Defines the precondition state for the rule |
| `final_state` | Defines the expected resulting state |
| `action` | Defines the operation represented by the rule, such as Insert or Update |
| `inquiry` | Identifies the inquiry/work item to be evaluated or created |
| `reaction` | Defines the Colony reaction, such as Create, Design, Request, or Invitation |
| `event` | Identifies the event that makes the rule relevant |
| `owner_row_no` | Links a rule to its Owner rule in the same Table 1 graph |
| `guidance_md` | Supplies English Markdown guidance for the rule. |
| `guidance_md_fa` | Supplies Persian Markdown guidance for the rule. |
| `guidance_pdf` | Optional legacy PDF attachment; it is not used as the availability indicator for Markdown guidance. |

The actual deployed schema must be inspected before implementation. If additional columns or constraints exist, they must be included in the schema inventory and their semantics assessed. The matrix must not silently omit a Table 1 field.

The self-referencing `owner_row_no` is a relationship between methodology rule rows. It must not be confused with the developer who owns a PB or SB record.

### 4.2 Rule rows are allowed tuples, not a Cartesian product

The engine must not generate arbitrary combinations of Event, Reaction, Inquiry, Action, Backlog, and State values.

Each Table 1 row defines a permitted methodological tuple and its relationships. The state matrix is constructed by evaluating those actual tuples against the current project evidence.

For example, the engine must not combine an Event from one row with a Reaction from another row merely because both values exist in the table. A candidate must preserve its source rule identity and all applicable rule dimensions.

### 4.3 No row-number hardcoding

The implementation must not encode business transitions as conditions such as `if row_no = 18` or maintain a second Python/AI copy of Table 1 logic.

Rule interpretation must use the stored attributes, explicit rule relationships, and validated semantic mappings. `row_no` remains a traceability identifier. Where a rule type requires special semantics, those semantics must be declared in a controlled metadata/interpretation layer and tested against Table 1, not scattered as page-specific or row-number-specific code.

### 4.4 Source-of-truth and terminology discipline

The Colony article and the maintained Table 1 records are the methodological sources. The PULSAR implementation may add execution metadata, validation constraints, or explanatory material, but it must distinguish:

- **Source definition:** explicitly stated by the Colony article or Table 1.
- **Methodological interpretation:** a reasoned explanation of how the source rule applies.
- **Engineering policy:** a PULSAR control required for safe, repeatable execution.
- **Unresolved concept:** a matter that must remain visible until the methodology owner resolves it.

No missing transition, priority formula, or state meaning may be silently invented.

## 5. Project State Model

Before generating options, the engine builds a consistent read-only snapshot of the project.

At minimum, the snapshot must include:

- Project identity and lifecycle context.
- All relevant PB records.
- All relevant SB records.
- Record states and the fields required to establish their identity.
- Parent/Owner relationships between PB and SB records, where applicable.
- Links from existing records to their originating Table 1 rule.
- The Table 1 Owner graph.
- Existing RP values and the validated priority derivation context.
- Existing Work Products and evidence that may satisfy a rule.
- Relevant completion, blocking, cancellation, supersession, or unresolved conditions where such concepts are actually represented by the schema.
- The latest known project changes that can affect rule applicability.

The snapshot must be internally consistent for one guidance evaluation. If concurrent changes occur, the selection/execution stage must re-read and revalidate the relevant facts.

### 5.1 Evidence categories

Every evaluated condition must be classified as one of:

- **Satisfied:** supported by an authoritative record or validated evidence.
- **Not satisfied:** authoritative evidence shows that the condition is false.
- **Unknown:** required evidence is absent or insufficient.
- **Conflicting:** authoritative sources disagree or the records are inconsistent.
- **Not applicable:** the rule condition does not apply to the current context.

Unknown and conflicting conditions must not be treated as satisfied.

### 5.2 Rule applicability

A rule can become a candidate only when its required conditions are supported by the project snapshot.

The evaluator must consider, as applicable:

1. Event relevance.
2. Reaction semantics.
3. Inquiry identity and context.
4. Action type.
5. Start-state preconditions.
6. Expected final state.
7. Backlog destination.
8. Owner-rule relationship.
9. RP derivation.
10. Existing matching records and duplicate constraints.
11. Existing Work Product evidence.
12. Rule-specific guidance and unresolved terminology.

A matching Event alone is not sufficient to authorize a candidate.

## 6. State/Rule Matrix

### 6.1 Matrix purpose

The matrix is the deterministic representation of how each Table 1 rule relates to the current project state.

It must answer:

- Which rules are currently applicable?
- Which rules are already satisfied?
- Which rules are blocked by missing prerequisites?
- Which rules are possible only after another selected or completed action?
- Which rules can be selected together?
- Which rules conflict or duplicate existing work?
- Which PB/SB destination and priority are supported by the rule?
- What evidence supports each conclusion?

### 6.2 Required matrix dimensions

| Dimension | Source | Evaluation question |
|---|---|---|
| Rule identity | Table 1 | Which exact rule is being evaluated? |
| Event | Table 1 + project evidence | Has the triggering event occurred or become relevant? |
| Reaction | Table 1 | What kind of methodological response is defined? |
| Inquiry | Table 1 + PB/SB | Is the corresponding inquiry absent, pending, active, complete, or otherwise represented? |
| Action | Table 1 | Is this a record-creation action or an update/design action? |
| Start state | Table 1 + actual record state | Are the rule's preconditions satisfied? |
| Final state | Table 1 | What result is expected if the action is completed? |
| Backlog | Table 1 | Is the work item routed to PB or SB? |
| Owner rule | Table 1 self-reference | Which rule owns or governs this rule in the methodology graph? |
| RP | Table 1 + validated owner context | What relative priority is supported by the current Owner/RP relationship? |
| Product | Table 1 | What methodological product should result? |
| Existing evidence | Project records and artifacts | Does the required product or relationship already exist and satisfy the rule? |
| Guidance | Table 1 guidance content | What explanation and constraints should be shown to the team? |
| Decision status | Evaluator | Is the option selectable, conditional, blocked, satisfied, duplicate, or unresolved? |

### 6.3 Candidate evaluation outcomes

The evaluator should produce a controlled status for each rule evaluation:

| Status | Meaning | Selectable |
|---|---|---|
| `ELIGIBLE` | Preconditions are satisfied and the action can be selected now | Yes |
| `CONDITIONAL` | The action may become eligible after an explicitly identified prerequisite | No, until re-evaluated |
| `BLOCKED` | A known prerequisite or constraint prevents the action | No |
| `SATISFIED` | Existing evidence shows the rule's required outcome is already present | No new creation |
| `DUPLICATE` | A matching record already exists without evidence that another instance is required | No |
| `UNRESOLVED` | The rule cannot be safely evaluated because semantics or evidence are missing/conflicting | No |
| `NOT_APPLICABLE` | The rule does not apply to the current project context | No |

These are proposed evaluator statuses, not new Colony states. They must not be written into PB/SB state columns unless a separate approved data model explicitly requires them.

### 6.4 Matrix result

The internal evaluator may classify rules as eligible, conditional, blocked, duplicate, unresolved, or not applicable. The developer-facing rule_evaluation_matrix, however, is intentionally a concise action list: it contains only eligible, currently selectable PB/SB planning recommendations. Invalid, blocked, duplicate, unresolved, satisfied, and Start-State-mismatched rules are omitted because they do not represent a usable next decision. Table 1 Action remains the work instruction, not the database operation used to create the planning record. The Owner work item and recommendation rationale are included with each displayed row. Diagnostic inventories are not exposed as a methodology-training report.

## 7. Development Options and Recommendation Contract

### 7.1 One option per actionable decision

Each selectable option must represent a clearly bounded development decision. It must not combine unrelated work items into one opaque recommendation.

An option should contain, at minimum:

- Stable option identifier for the current evaluation.
- Source Table 1 row identity and rule signature.
- Event, Reaction, Inquiry, Action, Backlog, RP, and Product.
- Short title and actionable description.
- Why it is relevant now.
- Evidence from the current project state.
- Preconditions and dependencies.
- Expected result/Product.
- Reason for PB or SB routing.
- Priority explanation.
- Estimated uncertainty and unresolved questions.
- Duplicate/conflict validation result.
- Whether it can be selected with other options.
- The consequences of selecting it.

The option identifier is an evaluation token, not a substitute for revalidation. It must be bound to the project, evaluation snapshot, rule identity, and relevant version/fingerprint.

### 7.2 Explanation and analysis

The response should provide two complementary layers:

1. **Deterministic assessment:** rule match, evidence, status, prerequisites, backlog, Owner, RP, and duplicate/conflict results.
2. **Human-readable analysis:** what the step means, why it is proposed, what the team should do, what it will produce, and what remains uncertain.

Pali Analyst may produce or improve the explanatory layer. It must cite the deterministic facts and Table 1 guidance on which the explanation relies. It cannot change the evaluator's eligibility result.

### 7.3 Recommendation ordering

The engine should first exclude non-selectable options. It may then order eligible options using validated Colony priority relationships, Owner/RP rules, project dependencies, and explicitly approved planning criteria.

The ordering must explain its basis. It must not present an arbitrary AI confidence score as Colony RP.

RP, work estimate, contribution score, risk, and recommendation rank are different concepts and must remain separate fields.

If two options cannot be objectively ordered from the available Colony data, the engine should show them as equivalent or explain the missing prioritization basis rather than fabricate precision.

## 8. Multi-Selection and Dependency Rules

The development team must be able to select one or multiple options in one interaction.

Multi-selection is permitted only when the selected set is compatible.

Before enabling the final selection action, the engine must evaluate:

- Whether one option depends on another selected option.
- Whether a prerequisite is already satisfied or included in the same selection.
- Whether two options create the same target record.
- Whether options conflict over the same source record or state transition.
- Whether Owner and RP relationships remain valid.
- Whether the combined selection would create an invalid or cyclic dependency.
- Whether the selected PB/SB records can be created consistently.

A dependency may require an explicit ordering inside the execution transaction or may make a selection set invalid. The interface must explain the constraint.

The user should not be required to understand internal rule mechanics to make a decision; the explanation must make the consequence clear.

## 9. Developer Selection and One-Click Planning

### 9.1 Interaction

The standard Function Panel result presents each eligible PB/SB planning option with a checkbox. The developer can check one or more options and invoke one explicit Create selected PB/SB records action. Multi-selection is enabled only for options that share a verified Owner record and are therefore sibling planning records in the current implementation.

The interface must distinguish:

- Recommended options.
- Selected options.
- Non-selectable options and their reasons.
- Records that will be created in PB.
- Records that will be created in SB.
- Any dependency/order constraints.

The one-click experience must not remove the review boundary: the click is the developer's explicit approval of the displayed selection.

### 9.2 Revalidation at selection time

The selected options may become stale after the guidance result is generated. Before creating records, the execution operation must:

1. Authenticate the developer and verify the required permissions.
2. Verify project access and applicable PB/SB insert permissions.
3. Re-read the current project and backlog state.
4. Re-read the relevant Table 1 rules and Owner/RP relationships.
5. Re-evaluate every selected option.
6. Re-check duplicate, prerequisite, compatibility, and concurrency conditions.
7. Reject or request a refreshed decision if any selected option is no longer eligible.

The client must not submit arbitrary SQL, function names, backlog values, row mutations, or untrusted priority values. It submits only stable option identifiers and the required evaluation context.

### 9.3 Atomic execution

Where the selected set is valid, creation should occur within one controlled transaction:

- Create all approved PB/SB planning records.
- Establish their required parent/Owner and source-rule relationships.
- Preserve exact Table 1 traceability.
- Allow the existing score lifecycle to process eligible record creation.
- Record the selection and execution outcome.
- Commit only if the complete selected set succeeds.

If any mandatory operation fails, the transaction must roll back rather than leave a partially applied selection, unless a separately approved partial-execution contract is introduced.

The operation must be idempotent or protected by a stable idempotency key so that retries cannot create duplicate records.

## 10. PB/SB Planning, Ownership, and Work Completion

### 10.1 Planning record versus completed work

Creating a PB or SB record means that work has been identified and planned. It does not mean that the associated analysis, design, implementation, or verification has been completed.

The engine must preserve this distinction in its language, statuses, and reports.

### 10.2 PB ownership

PB records are part of the shared development plan until a developer explicitly claims ownership according to the existing ownership workflow.

Claiming a PB record makes the developer accountable for that planning item and invokes the existing Colony score lifecycle rules. A score is a contribution mechanism; it is not the same as RP, effort estimate, or proof of completion.

### 10.3 SB ownership and detail completion

An SB record represents a more detailed work item associated with the applicable PB context.

The developer who owns an SB record is responsible for completing the details required by that record and its applicable Colony inquiry. Guidance should identify missing information and help the owner complete the work without silently marking the record complete.

The actual PB/SB owner columns, parent relationships, claim semantics, and score attribution must be verified against the deployed schema and scoring lifecycle before implementation. In particular, the methodology's `table_1.owner_row_no` (rule-to-rule Owner) must never be confused with a developer's ownership of a PB/SB record.

### 10.4 Scoring boundary

The current scoring model distinguishes:

- PB base score attribution when PB ownership is first claimed.
- SB record score snapshots resolved from the exact Table 1 creation rule.
- Contribution ledger posting according to the existing PB/SB owner and lifecycle rules.

The guidance engine must not calculate, duplicate, or bypass this scoring logic. It must create valid records and let the existing scoring lifecycle remain the canonical scoring authority.

RP determines methodological relative priority. Contribution score records ownership/work credit. Effort estimates describe expected work. These measures must not be substituted for one another.

## 11. Repeated Work-Completion Cycle

After an SB record is claimed, its owner completes the details required by the inquiry.

The completion process should be evidence-driven:

**Inspect → Ask Missing Questions → Receive Answers → Validate → Update the Active Record → Identify Related Work → Re-evaluate**

An answer may:
- Complete or refine the active record.
- Reveal missing information.
- Identify one or more related PB/SB planning items.
- Reveal a new dependency or a newly applicable Table 1 rule.
- Expose a contradiction requiring clarification.

Related records must retain traceability to the active record and the answer or evidence that caused their discovery. Creating related work must not silently change the developer's active focus.

A record must not be marked Completed solely because all generated questions have answers. Completion requires the applicable methodological conditions and supporting evidence.

## 12. Full Commercial-System Lifecycle

The guidance cycle is not limited to initial development.

It must remain usable whenever the commercial system produces new evidence or requires change, including:

- Initial project inception and system vision.
- Requirements discovery and elaboration.
- Construction and implementation.
- Integration and acceptance testing.
- Transition and deployment preparation.
- Operational support and incident response.
- Defect correction and emergency maintenance.
- Periodic maintenance and technical improvement.
- Regulatory, organizational, and business-process changes.
- New products, integrations, actors, use cases, and capabilities.
- Performance, security, usability, and reliability improvements.
- Replacement or retirement planning when appropriate.

A maintenance or support event may create new requirements, products, or dependencies. Those findings must be evaluated against Table 1 rather than being forced into an unrelated linear phase.

The same Table 1 rule may become applicable again when the project state and evidence justify reactivation. Re-evaluation must not create duplicates or erase prior history.

This lifecycle position is consistent with software-evolution research: systems embedded in changing operational environments require continuing adaptation, and uncontrolled change can increase complexity. Colony guidance should therefore support controlled, traceable evolution rather than declaring the system permanently complete after its first release.

## 13. Priority, Dependency, and Owner Graph

The engine must treat Table 1 as a directed rule graph.

- `owner_row_no` defines the methodological Owner relationship between Table 1 rows.
- RP must be evaluated from the applicable Owner/RP rule and the current project context.
- Request and Invitation are Colony reactions that may introduce further Use Case work.
- Produced requirements and products may activate other Table 1 processes.
- A rule may be revisited when new evidence or changed context makes it applicable again.

The engine must validate missing Owners, invalid references, self-reference, cycles, inconsistent RP expressions, and unreachable or ambiguous relationships. It must not silently repair the methodology graph.

A cycle in the rule graph is not automatically an error: Colony processes are repeatable. However, an invalid Owner cycle or an execution dependency cycle that prevents safe ordering must be detected and reported. These are different concepts and require different validation rules.

## 14. Function and API Responsibility Model

The preferred separation is:

| Operation | Responsibility | Mutation policy |
|---|---|---|
| Guidance evaluation | Build the state snapshot, evaluate Table 1, produce matrix and options | Read-only |
| Explanation | Produce evidence-grounded narrative for the evaluated options | Read-only |
| Developer selection | Submit selected option identifiers and evaluation context | No direct client-side database mutation |
| Selection execution | Revalidate options and create approved PB/SB records | Controlled transactional mutation |
| Work completion | Ask questions, validate answers, update owned records, and identify related work | Controlled, permission-checked updates |
| Re-evaluation | Re-run guidance against the updated project state | Read-only |

The database must remain the authority for deterministic Table 1 evaluation and controlled record creation. Python services and Pali Analyst must not maintain competing transition rules.

Whether the selection executor is implemented as a separate PostgreSQL function or as a narrowly scoped application operation delegating to canonical SQL must be decided after inspecting the current function contract and transaction boundaries. The same mutation logic must not be duplicated in SQL and Python.

The guidance function should return a versioned structured result. The exact JSON schema must be designed and tested before implementation. It should include the evaluation identity, project snapshot/version context, matrix entries, selectable options, rationale, dependencies, and unresolved conditions.

## 15. Security, Audit, and Reliability

The implementation must:

- Enforce authenticated access and effective page/function permissions on the backend.
- Verify project, PB, and SB access for every request.
- Treat the browser's selected options as untrusted input.
- Revalidate all selected options on the server.
- Use transaction locks or equivalent concurrency control for record creation.
- Prevent duplicate creation through database constraints and idempotency.
- Record who requested guidance, who selected the options, what was selected, the rule/evaluation version, and the result.
- Preserve the exact source Table 1 rows used in each decision.
- Distinguish failed execution from successful execution and from a successful no-op.
- Avoid exposing sensitive project details to users without access.
- Keep read-only guidance available without granting mutation permissions.
- Make failures observable through PULSAR's established error logging and diagnostics.

The audit trail should preserve enough evidence to reconstruct why an option was offered, why it was selectable, who approved it, and which records were created.

## 16. Determinism, AI, and Scientific Decision Support

### 16.1 Deterministic core

For the same Table 1 version, project snapshot, rule interpretation version, and evaluation parameters, the deterministic evaluator should return the same eligibility and dependency results.

AI-generated prose may vary, but it must not change the underlying rule match, priority source, or eligibility status.

### 16.2 AI boundary

Pali Analyst may:
- Explain the methodological meaning of an option.
- Summarize evidence and missing information.
- Compare eligible alternatives.
- Identify ambiguity, risk, and possible consequences.
- Draft questions for the selected SB item.
- Produce a readable analysis for the development team.

Pali Analyst must not:
- Create a Table 1 rule.
- Invent an Owner or RP value.
- Convert unknown evidence into satisfied evidence.
- Make a blocked option selectable.
- Execute PB/SB creation without explicit developer selection.
- Mark work complete without validated evidence.
- Modify historical scores or ownership.

### 16.3 Decision support, not false mathematical certainty

Research on requirements prioritization supports comparing value and cost when available resources cannot satisfy every requirement. Multi-criteria decision methods such as AHP can help structure expert judgments where several competing criteria exist.

These methods are potential aids for explaining trade-offs; they are not Colony rules and must not replace Table 1 RP or the methodology's explicit Owner relationships.

The engine should expose the evidence and criteria behind its ordering. Where the source data does not justify a numerical ranking, it should show a qualitative comparison or an unresolved priority rather than manufacture a score.

## 17. Verification Strategy and Acceptance Criteria

Implementation must follow GB-07, GB-08, GB-17, and GB-22: test early, use evidence, preserve reproducibility, and correct based on observation.

### 17.1 Rule-matrix verification

- Every current Table 1 row is loaded and represented in the evaluation inventory.
- Every matrix entry retains its exact source row identity.
- All current Table 1 fields and relationships are accounted for.
- No arbitrary cross-row combination is generated.
- Owner references and RP relationships are validated.
- Unsupported semantics are reported as unresolved.
- Update/design rules are not mistaken for new-record creation rules.
- Request and Invitation are evaluated according to their actual Reaction semantics.

### 17.2 Candidate verification

- Only eligible options are selectable.
- Conditional, blocked, satisfied, duplicate, unresolved, and not-applicable rules are explained.
- Each option contains evidence, rationale, expected product, backlog destination, Owner/RP context, and dependencies.
- Multi-selection rejects incompatible combinations.
- Re-evaluation after a project change produces the correct updated options.

### 17.3 Execution verification

- No PB/SB record is created during read-only guidance.
- No record is created without explicit developer selection.
- The server revalidates the selected set immediately before mutation.
- Valid selections create exactly the expected PB/SB records.
- Duplicate submissions do not create duplicate records.
- A stale or conflicting selection is rejected safely.
- Atomic execution rolls back on failure.
- Existing score lifecycle behavior is invoked once and remains authoritative.
- Rule Owner relationships are not confused with developer ownership.
- The active SB owner can complete the intended work without losing traceability.

### 17.4 Lifecycle verification

- Guidance can be rerun after each meaningful project change.
- Completed work can trigger new applicable rules when supported by evidence.
- Support, defects, maintenance, and change requests can re-enter Colony analysis.
- Repeated cycles preserve history and do not duplicate already satisfied work.
- The workflow can be interrupted and resumed without losing the selected context or audit evidence.

## 18. Controlled Implementation Plan

Implementation should proceed incrementally. This document does not claim that the target behavior is already implemented.

| Stage | Scope | Required evidence |
|---|---|---|
| 0 — Source inspection | Inspect deployed `table_1`, PB/SB schemas, current `fn_colony_guidance`, score lifecycle, Panel invocation, permissions, and current result contract | Source-backed baseline and schema inventory |
| 1 — Rule semantics | Define field semantics, rule signature, Owner graph, RP interpretation, state matching, and creation-vs-update distinction | Rule contract and tests |
| 2 — State snapshot | Build a consistent read-only project/PB/SB evidence snapshot | Repeatable snapshot and concurrency tests |
| 3 — Full matrix | Evaluate every Table 1 row and produce matrix statuses | Coverage report for all rows |
| 4 — Options and rationale | Derive eligible options, dependencies, priority explanation, and Pali Analyst narrative | Structured result contract and golden test cases |
| 5 — Multi-selection | Define compatible option sets and one-action selection interaction in the standard Panel result experience | UI interaction and selection validation tests |
| 6 — Controlled creation | Revalidate and create selected PB/SB records transactionally | Idempotency, rollback, authorization, and integration tests |
| 7 — Work completion | Support SB-owner questions, answers, detail completion, evidence, and related records | Completion and traceability tests |
| 8 — Lifecycle evolution | Validate re-entry for support, maintenance, defects, changes, and further development | End-to-end lifecycle scenarios |

Each stage must preserve existing verified behavior and must not introduce a parallel rule evaluator.

## 19. Open Decisions That Must Be Resolved Before Implementation

The following points require inspection or explicit methodology-owner decisions:

1. Exact deployed `table_1` schema, constraints, and populated guidance fields.
2. Formal semantics of each Start State and Final State value, including special values such as Null, Create, Ready, Completed, or other values actually present.
3. Complete RP calculation rules and how the Owner row determines the next priority.
4. Exact PB/SB record identity and duplicate-detection key.
5. Exact relationship between PB owner, SB owner, and parent PB.
6. Which developer receives contribution credit for each ownership and SB completion event under the existing score lifecycle.
7. How an existing product is proven complete and whether evidence is stored structurally.
8. Which rule combinations may be selected together and which require sequential execution.
9. Whether a selection may intentionally create more than one record from one rule or whether each rule evaluation creates at most one record.
10. How cancellation, supersession, reopening, and reactivation are represented.
11. Whether support and maintenance findings enter through existing Table 1 rows, new rule rows, or both; no new rule may be invented without methodology approval.
12. The versioning/fingerprint strategy for Table 1 and guidance evaluations.
13. The exact structured output schema supported by the standard Function Panel result viewer.
14. The mutation boundary and canonical transaction owner for selected-option execution.
15. The evidence model required before an SB record may move to Completed.

Unresolved decisions must be reported in the design and must not be hidden behind implementation assumptions.

## 20. Relationship to Golden Basics

| GB | Application |
|---|---|
| GB-01 — Build First | The document describes a target architecture; implementation status remains explicit. |
| GB-02 — Minimality | Extend the existing Function, standard Panel, Table 1, PB/SB, Pali Analyst, and scoring lifecycle. |
| GB-03 — Define First | Define rule semantics, matrix statuses, selection contracts, and completion conditions before coding. |
| GB-04 — Operationality | The capability must be invocable, authorized, observable, and usable in the standard Panel. |
| GB-05 — Separation | Separate rule evaluation, explanation, selection, mutation, scoring, and work completion. |
| GB-06 — Traceability | Preserve rule, evidence, option, decision, owner, and created-record links. |
| GB-07 — Test Early | Add matrix, selection, and lifecycle tests at each stage. |
| GB-08 — Evidence First | Eligibility and completion require authoritative evidence. |
| GB-09 — Observe Before Conclude | Inspect current schema and records before deriving state. |
| GB-10 — No Duplication | Maintain one authoritative rule evaluator and one canonical mutation path. |
| GB-11 — Single Source | Table 1 remains the methodological rule source. |
| GB-12 — Minimal Change | Do not refactor unrelated PULSAR modules. |
| GB-13 — Preserve State | Protect existing PB/SB data, ownership, scores, and history. |
| GB-14 — Failure as Evidence | Surface invalid rules, conflicts, and transaction failures. |
| GB-15 — Controlled Evolution | Implement the guidance lifecycle in independently verifiable stages. |
| GB-16 — Stage Isolation | Separate analysis, selection, execution, and completion. |
| GB-17 — Reproducibility | Bind evaluations to a reproducible project snapshot and rule version. |
| GB-18 — Explicitness | Expose assumptions, dependencies, permissions, and unresolved semantics. |
| GB-19 — Concept Before Prose | The matrix and transition semantics precede UI and implementation detail. |
| GB-20 — Document Reality | Clearly distinguish current behavior from target behavior. |
| GB-21 — No Unnecessary Complexity | Do not introduce a general-purpose rules framework unless the actual Table 1 contract requires it. |
| GB-22 — Principle → Test → Observation → Correction | Validate every stage against explicit expected outcomes. |
| GB-23 — Technical Documentation in English | Maintain this canonical technical specification in English. |
| GB-24 — English-First Glossary | Define the technical terms in English and provide concise Persian equivalents. |

## 21. Scientific and Technical Foundations

The following publications inform the engineering rationale. They support prioritization, traceability, decision analysis, and continuous software evolution. They do not define Colony and do not override the Colony article or Table 1.

1. **Karlsson, J., & Ryan, K. (1997).** “A Cost-Value Approach for Prioritizing Requirements.” *IEEE Software*, 14(5), 67–74. DOI: [10.1109/52.605933](https://doi.org/10.1109/52.605933).  
   Relevance: supports explicit comparison of requirement value and implementation cost when selecting work under resource constraints.

2. **Saaty, T. L. (2008).** “Decision Making with the Analytic Hierarchy Process.” *International Journal of Services Sciences*, 1(1), 83–98. DOI: [10.1504/IJSSCI.2008.017590](https://doi.org/10.1504/IJSSCI.2008.017590).  
   Relevance: provides a structured multi-criteria decision approach based on expert judgments and relative priorities. It is a possible decision-support technique, not a replacement for Colony RP.

3. **Jarke, M. (1998).** “Requirements Tracing.” *Communications of the ACM*, 41(12), 32–36.  
   Relevance: supports preserving forward and backward traceability between requirements, implementation responsibilities, and change impact.

4. **Lehman, M. M. (1980).** “Programs, Life Cycles, and Laws of Software Evolution.” *Proceedings of the IEEE*, 68(9), 1060–1076. DOI: [10.1109/PROC.1980.11805](https://doi.org/10.1109/PROC.1980.11805).  
   Relevance: documents continuing change and the need for ongoing maintenance in software systems embedded in changing environments.

5. **Lehman, M. M., & Ramil, J. F. (2001).** “Rules and Tools for Software Evolution Planning and Management.” *Annals of Software Engineering*, 11, 15–44. DOI: [10.1023/A:1012535017876](https://doi.org/10.1023/A:1012535017876).  
   Relevance: connects software evolution observations to practical planning and management rules and tools.

6. **Lehman, M. M., & Ramil, J. F. (2003).** “Software Evolution—Background, Theory, Practice.” *Information Processing Letters*, 88(1–2), 33–44. DOI: [10.1016/S0020-0190(03)00382-X](https://doi.org/10.1016/S0020-0190(03)00382-X).  
   Relevance: surveys software evolution research and its implications for disciplined evolution practice.

## 22. Glossary

| Term | Definition |
|---|---|
| State Matrix | A structured evaluation of Table 1 rules against the current project evidence. |
| Rule Evaluation | Deterministic assessment of whether a Table 1 rule is applicable and under which conditions. |
| Candidate Option | A selectable development action derived from an eligible rule evaluation. |
| Evidence | An authoritative project record, artifact, relationship, or validated observation supporting an evaluation. |
| Developer Selection | Explicit approval of one or more compatible candidate options. |
| Planning Record | A PB or SB record created to organize and prioritize future work. |
| Work Completion | The evidence-supported completion of the details and outcome required by an owned work item. |
| Rule Owner | The Table 1 row referenced by `owner_row_no`; not a developer owner. |
| PB Owner / SB Owner | The developer assigned ownership of a backlog record under the relevant PULSAR ownership workflow. |
| RP | Colony relative priority; not effort estimate, contribution score, or AI confidence. |
| Re-evaluation | Re-running the rule matrix after project state or evidence changes. |
| Lifecycle Evolution | Continued development, support, maintenance, and adaptation of a commercial system after initial delivery. |

## 23. Final Architectural Statement

`pulsar.fn_colony_guidance` is intended to become the deterministic, Table 1-driven decision-support entry point for the complete Colony development lifecycle.

It evaluates the current project state against the full Table 1 rule graph, builds a traceable state matrix, derives and explains all currently feasible development options, and presents compatible alternatives for explicit developer selection.

A selected set is revalidated and converted into PB/SB planning records through a controlled transactional operation. PB ownership, SB detail completion, and contribution scoring remain governed by their respective existing workflows and must not be conflated.

The process repeats whenever new requirements, products, dependencies, operational feedback, defects, maintenance needs, or business changes emerge. The commercial system is therefore not treated as permanently finished after delivery; it continues to evolve through a controlled, evidence-based Colony cycle.

**The governing boundary is: Table 1 defines the methodology; project evidence determines applicability; Pali Analyst explains; the developer decides; PULSAR validates and executes; and the cycle continues throughout the system's useful life.**

## 25. Developer Guidance Implementation Update — 2026-12-11

The latest implementation increment addresses the requested developer-facing report and PB/SB planning interaction.

### 25.1 Report and presentation

- The Rule Evaluation Matrix is compact, uses a smaller font, has a minimum content width, and scrolls horizontally.
- The matrix contains only currently eligible PB/SB planning recommendations whose Owner and Start State conditions are verified and which have no matching planning record. Invalid Owner references, missing prerequisites, duplicates, unresolved rules, and Start-State-mismatched rules are not shown.
- The separate Owner Dependency Matrix has been removed from the report. Each actionable recommendation instead carries its verified Owner work-item identity and status.
- Methodology inventory and internal compatibility/diagnostic sections are hidden from the developer-facing report.
- Guidance is read from table_1.guidance_md and table_1.guidance_md_fa. The legacy PDF availability flag is no longer used to represent Markdown availability.
- Markdown is sanitized before rendering. Persian guidance is rendered RTL and English guidance LTR.

### 25.2 Explicit PB/SB creation

- pulsar.fn_colony_create_table1_backlog_item(bigint, integer, bigint) creates one explicitly selected, owner-dependent Table 1 planning work item in PB or SB after verifying the declared Start State.
- The function revalidates the project, exact Table 1 rule, Owner work record, parent PB context, and duplicate state.
- PB children are linked through c_pb_parent_id; SB items are linked to their parent PB through c_pb_id.
- Newly created PB/SB records retain the backlog tables' default initial management status. Table 1 Final State is preserved in the work-item description; it is not incorrectly applied as the new record's current status.
- The generic planning-record creation function is registered as an internal, disabled NewFunc entry. It is not directly invocable from a Panel.
- The standard Function Panel selection API accepts the selected option codes, re-evaluates the current project state, and executes the creation operations in one transaction.
- Repeated active matches return ALREADY_EXISTS; inactive-only matches are rejected rather than silently reactivated.
- Multi-selection is currently allowed only for recommendations sharing the same verified Owner rule. Other combinations require separate decisions.

### 25.3 Deliberate scope boundary

This increment creates PB/SB planning records for eligible Table 1 rules whose Owner and Start State conditions are verified. The Table 1 Action is the work to be performed on the inquiry/product and is preserved in the generated work-item description. The handler does not execute the business Update/Insert action itself; the developer completes that work through the existing PB/SB workflow.

### 25.4 Guidance schema

The installation script adds guidance_md_fa if it is absent. Existing English and Persian Markdown content is read at runtime; this implementation does not rewrite or seed the guidance text.

### 25.5 Verification

The source changes and a backend test for generic Table 1 PB/SB creation have been committed. The newly added test, complete backend suite, frontend build, SQL installation, and live Function Panel interaction have not yet been executed against the local environment.

### 25.6 Planning Creation and Contribution Scoring

The score lifecycle distinguishes creation of a planning record from the Table 1 operation represented by that record:

- Insert/Create PB/SB work products receive the active score definition for their exact Table 1 tuple.
- Update-only PB/SB work products are valid planning records. Their initial score is zero and their score-definition reference remains NULL; they do not require an active score definition merely to be planned.
- PB ownership claims do not award a PB base contribution for Update-only products. Eligible Insert child-SB contributions are still attributed to the PB owner.
- Creating an Update-only SB under an already-owned PB does not post an SB creation contribution. The parent PB aggregate is still recalculated from its base and child score snapshots.
- Completion-based scoring for Update work is intentionally deferred until its evidence, completion event, and score policy are explicitly defined.

The NewFunc registration synchronizes the installed trigger-function source and increments each affected function's metadata version only when its source changes.

## 24. Implementation Status — 2026-12-11

The first code increment has been committed to the feature/colony-deterministic-guidance branch.

### 24.1 Implemented in source

| Area | Current implementation |
|---|---|
| Table 1 schema | Adds nullable owner_row_no, English guidance_md, and Persian guidance_md_fa with a self-referencing NOT VALID foreign key. Existing guidance_pdf remains an optional legacy attachment. |
| Rule evaluation | fn_colony_table1_state_matrix evaluates the Table 1 graph but returns only currently actionable recommendations in the developer-facing Rule Evaluation Matrix. Non-actionable diagnostics are not exposed as a methodology inventory. |
| Project evidence | Exact PB/SB Colony reference tuples are matched against the current project records. PB record duplicate detection is project-wide; SB evidence is scoped to the selected parent PB when supplied. Active and inactive matches are distinguished; inactive-only matches remain unresolved pending a reactivation/supersession policy. |
| Owner graph | Owner references and owner-record evidence are exposed. The semantic Inception root is distinguished from unassigned Owner links, and recursive Owner-chain cycles are detected. Missing, invalid, self-referencing, cyclic, or unpopulated relationships are not silently repaired. |
| State semantics | PB management status and SB lifecycle-state identifiers are not equated with textual Table 1 states. Rules requiring an unsupported state mapping remain unresolved. |
| Decision options | Existing Inception/Primary Use Case actions remain supported. Other owner-dependent rules are selectable when the verified Owner work item satisfies the declared Start State and no matching PB/SB planning record exists. Table 1 Action is preserved as the developer's work instruction. |
| Multi-selection API | Accepts a list of action codes, revalidates the full selection, requires explicit pairwise compatibility evidence, and executes approved handlers in one transaction. |
| Standard Function Panel UI | Compact horizontally scrollable Rule Evaluation Matrix, Markdown guidance in RTL/LTR, concise Owner work-item context, and checkbox-based Create selected PB/SB records action. The separate Owner Dependency Matrix is removed. No dedicated Colony launcher or parallel workspace is introduced. |
| NewFunc registration | Internal legacy, matrix, and generic PB/SB creation functions are registered as disabled; fn_colony_guidance remains the active Panel entry point. |
| Scoring | Planning-record creation is independent of Table 1 Action. Insert/Create products receive their configured initial contribution score; Update-only planning records are created with score zero and no score-definition reference. Their contribution is deferred until an approved completion-scoring workflow exists. |

### 24.2 Explicit limitations

1. The repository's previous table_1 DDL did not contain owner_row_no or guidance_md. The new SQL source and migration path add these columns, but no Owner mapping values are seeded by this implementation.
2. The current matrix therefore reports Ownerless/root rows and unresolved dependencies. The methodology owner must validate and populate the approved Owner graph before dependent options can become eligible.
3. Start State eligibility currently requires an exact case-insensitive match between the Table 1 Start State and the verified Owner record's textual PB/SB management status, except for explicit absent-target conditions such as Null or If it does not exist. The numeric SB lifecycle-state reference is not inferred or mapped.
4. Generic creation is enabled for owner-dependent Table 1 planning rules when the declared Start State matches the verified Owner work-item status and no matching planning record exists. Table 1 Action (Insert, Update, or another declared action) is stored as the work instruction; it is not interpreted as the PB/SB database insert/update operation.
5. Multi-selection is currently allowed only for options that share the same verified Owner rule. Other combinations are rejected and must be handled as separate decisions.
6. The full SB-owner detail-completion workflow, evidence-based Update transition execution, and maintenance/support re-entry still require their own methodology and schema contracts. Update-only PB/SB planning records are intentionally unscored at creation; completion-based contribution scoring remains a separate future contract.

### 24.3 Database deployment order

1. SQL/pulsar.fn_colony_guidance.sql — installs the Table 1 bilingual Markdown schema, legacy evaluator, actionable rule evaluator, generic PB/SB planning creation handler, and public wrapper.
2. SQL/colony_multi_layer_decision_engine_newfunc.sql — registers the functions and refreshes the active Function definition metadata.
3. SQL/colony_guidance_panel_bindings.sql — reapplies the explicit standard Panel bindings for p_c_project_id and p_c_pb_id.
4. SQL/colony_guidance_presentation.sql — installs the bilingual structured-report matrix presentation.
5. SQL/verify_colony_multi_layer_decision_engine.sql — runs read-only schema, metadata, Panel binding, output configuration, and project-matrix checks.

The installation scripts must be applied in this order in a controlled database session. Run the verification script only after all four installation scripts succeed. The Owner mapping values are intentionally not populated by these scripts.

### 24.4 Verification status

The repository changes have not been executed against the user's local PostgreSQL database. The added generic-creation backend test, complete backend suite, frontend build, SQL installation, Panel invocation, permission checks, and end-to-end selection behavior remain unverified. No successful test or deployment claim is made until those checks are run.

