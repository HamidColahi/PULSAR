<!-- Historical provenance: originally curated from PULSAR-COLONY/02-ARCHITECTURE/01-DEVELOPMENT-WORKFLOW/001-COLONY-INTELLIGENT-DEVELOPMENT-GUIDANCE-EN.md (source commit 5f9ffab4f8b287bf10db7d298086ab964b8ddda4). PULSAR is now the sole active repository and this document is the maintained implementation reference; the former repository is archived. -->

# 001 — Colony Intelligent Development Guidance Workflow

> **Architecture supersession notice — 2026-12-11:** This document preserves the earlier workflow baseline and implementation history. For the current target architecture of `pulsar.fn_colony_guidance`, the full Table 1 state/rule matrix, selectable multi-option planning, and lifecycle-wide PB/SB workflow, use [Colony Table 1 State Matrix and Development Guidance Engine](./COLONY-TABLE1-STATE-MATRIX-AND-GUIDANCE-ENGINE.md). Where this document describes a dedicated Colony Guidance launcher, floating panel, custom workspace, or earlier execution boundary, that description is historical and is superseded by the current decision to invoke the Function through the standard PULSAR Function Panel. Do not use this historical UI description as the implementation target.

| Document metadata | Value |
|---|---|
| Document ID | COL-ARCH-WF-001 |
| Title | Colony Intelligent Development Guidance Workflow |
| Language | English |
| Version | 1.0 |
| Date | 2026-11-30 |
| Status | Target workflow specification |
| Scope | PULSAR implementation of the Colony-guided development workflow |

## 1. Purpose

This document records the current development baseline and defines the intended next step for guiding a developer through the development of a business system using Colony.

The intended workflow is not a conventional task list or a fixed sequence of hard-coded development steps. It is a metadata- and context-driven process in which the system:

1. observes the current project and its recorded development elements;
2. analyzes the current context using `table_1`, Colony, and Pali Analyst;
3. presents possible next actions in a justified priority order;
4. lets the developer choose one action;
5. creates the selected development record in the appropriate backlog;
6. asks focused questions to complete that record;
7. records answers and any resulting related records while preserving focus on the active record;
8. evaluates completion and invites the developer to continue with the next pending work.

The workflow must remain grounded in `table_1` and Colony. It must not introduce a parallel, hard-coded methodology.

## 2. Scope and terminology

### 2.1 Project

A project represents the development effort for a business system in PULSAR. The project is the context from which the developer opens and works with its development records.

### 2.2 `table_1`

`table_1` is the project-level record structure used by the Colony implementation. Its fields and relationships provide the working context for analysis, guidance, record creation, and subsequent development.

This document does not redefine the schema of `table_1`. Its existing definition remains authoritative.

### 2.3 PB and SB

PB and SB are the two backlog destinations referenced by the current PULSAR-Colony workflow. A new development record may be created in PB or SB according to the applicable Colony context and the selected action.

This document intentionally does not expand these abbreviations or prescribe routing rules that have not yet been formally established.

### 2.4 Inception

Inception is the initial development record created when a new development project is defined. In the current implementation, the function `pulsar.fn_colony_inception` creates the initial Inception record in PB according to `table_1`.

### 2.5 Guidance

Guidance is the mechanism that examines the current project context and reports possible next development steps to help the developer decide what to do next.

### 2.6 Active record

The active record is the PB or SB record currently being completed through the question-and-answer process. It remains the primary focus even if answering a question causes additional related records to be created.

### 2.7 Related record

A related record is an additional PB or SB record identified as necessary while analyzing or completing the active record. Its creation must not silently change the active focus.

## 3. Current implementation baseline

The following baseline reflects the implementation state reported by the project owner. It is a project-state record, not an independent code audit.

### 3.1 Project creation and Inception

When a business-system development project is defined, the first development step is initiated through:

`pulsar.fn_colony_inception`

The function creates an Inception row in PB using the `table_1` structure. Therefore, a newly initialized project begins its development record history with an Inception entry.

### 3.2 Developer access to PB

The developer opens the project panel and navigates to the PB page. The Inception record created during project initialization is visible there.

### 3.3 Colony Guidance

The function:

`pulsar.fn_colony_guidance`

reports possible subsequent development steps and guides the developer based on the current project context.

This is the existing guidance capability. The prioritized, selectable, record-creating, question-driven interaction described in the remainder of this document is the intended extension of that capability; it must not be assumed to exist merely because the current guidance function exists.

### 3.4 Pali Analyst

Pali Analyst has been designed and developed to support completion of the business-system analysis based on `table_1` and Colony.

Within the target workflow, Pali Analyst contributes analysis and interpretation of the current context. It does not independently replace the authoritative project records or bypass controlled PULSAR operations.

## 4. Target workflow

### 4.1 Overview

The target workflow introduces an intelligent development guidance cycle between the developer, PULSAR, Colony, and Pali Analyst.

The cycle is iterative rather than a single one-time recommendation:

**Analyze → Prioritize → Select → Create → Ask → Answer → Update → Evaluate → Continue**

Each transition must be based on the current project state and the applicable Colony concepts.

### 4.2 Step 1 — Analyze the current project state

The mechanism gathers the relevant context from:

- the project's `table_1` records and relationships;
- the current PB and SB records;
- the current Inception and other completed or pending development records;
- the applicable Colony concepts and constraints;
- the analysis provided by Pali Analyst;
- the output of the existing Colony Guidance function.

The mechanism must distinguish known facts, missing information, assumptions, and analysis results. It must not present an assumption as an established project fact.

**Expected outcome:** a context-aware representation of the current development state sufficient to evaluate possible next actions.

### 4.3 Step 2 — Produce and prioritize possible next actions

After analysis, the mechanism identifies the actions that are valid candidates for continuing the project.

It presents these candidates to the developer in priority order. The order must be justified by the available project context and Colony principles, rather than by an arbitrary static list.

A recommendation should communicate, as applicable:

- what the proposed action is;
- why it is relevant now;
- what project context supports it;
- what its expected outcome is;
- whether information is missing or uncertain;
- which backlog destination (PB or SB) is indicated, when that can be determined.

The list is a set of alternatives, not an instruction to execute every item. The developer remains the decision-maker.

**Expected outcome:** an ordered and understandable set of next-action candidates.

### 4.4 Step 3 — Developer selects one action

The developer reviews the prioritized alternatives and selects one.

Only the selected action proceeds to record creation. The remaining candidates may be reconsidered later if the project state changes; they must not be treated as automatically accepted work.

The selection is an explicit decision and should be traceable to the recommendation that produced it.

**Expected outcome:** one explicitly selected development action.

### 4.5 Step 4 — Create the selected record

PULSAR creates a new record in PB or SB, as indicated by the applicable `table_1` and Colony context.

The record becomes the active record for the next completion cycle.

The creation operation must preserve the existing project state and the relationships required to trace the new record to its project and relevant context. It must not duplicate an existing concept or record unnecessarily.

**Expected outcome:** one newly created active PB or SB record with traceable project context.

### 4.6 Step 5 — Generate focused questions

After the record is created, the intelligent mechanism determines what information is still required to complete that specific record.

It generates questions for the developer. Questions must be:

- relevant to the active record;
- grounded in `table_1` and Colony;
- specific enough to produce actionable answers;
- limited to information that is missing, ambiguous, or requires confirmation;
- ordered in a way that supports efficient completion.

The mechanism should not ask again for information already available and sufficiently reliable in the project context.

**Expected outcome:** a focused set or sequence of questions for the active record.

### 4.7 Step 6 — Process answers and update the active record

For each question, the developer provides an answer. The mechanism interprets the answer in the context of the active record and determines the appropriate update.

An answer may:

1. complete or refine information in the active record;
2. reveal that additional information is still required;
3. identify one or more related development records that should be created in PB or SB;
4. expose an ambiguity or conflict that requires clarification.

When related records are created, the active record remains the focus of the current question-and-answer cycle. Creating a related record must not implicitly switch the developer's active task.

The system must preserve the relationship between the answer, the active record, and any resulting related records so that the reasoning and changes remain traceable.

**Expected outcome:** the active record is progressively enriched, and necessary related records are captured without losing focus.

### 4.8 Step 7 — Repeat until the active record is complete

The question-and-answer cycle continues:

**Ask → Answer → Interpret → Update → Identify missing information → Ask again**

The mechanism evaluates the active record after each meaningful update. If required information is still missing, it asks the next relevant question.

If the available evidence is insufficient to determine whether the record is complete, the mechanism must not declare completion. It should request clarification or expose the unresolved condition.

**Expected outcome:** an evidence-supported completion decision for the active record.

### 4.9 Step 8 — Invite the developer to continue

When the active record satisfies its applicable completion conditions, the mechanism closes the current completion cycle and invites the developer to continue.

It then considers the pending records and the updated project context, analyzes them again, and presents the next prioritized actions or records that should receive attention.

The developer is invited to choose the next focus. The workflow then repeats from analysis and prioritization.

**Expected outcome:** a controlled transition from one completed active record to the next development focus.

## 5. Operational states and transitions

The following states describe the target interaction. They are workflow concepts, not a declaration that corresponding database status fields already exist.

| State | Operational meaning | Expected transition |
|---|---|---|
| Project initialized | The project exists and its Inception record has been created | Open PB and analyze context |
| Awaiting action selection | Prioritized next-action candidates are available | Developer selects one |
| Record creation | The selected action is being recorded | New PB/SB record becomes active |
| Active record — incomplete | Required information remains missing | Generate or continue questions |
| Awaiting answer | A focused question has been presented | Developer answers |
| Answer processing | The answer is interpreted and applicable updates are determined | Update active record and create related records if required |
| Completion evaluation | Available evidence is checked against completion conditions | Ask further questions or mark the cycle complete |
| Active record — complete | The current record satisfies its completion conditions | Invite continuation |
| Awaiting next focus | Pending work and current project context are reconsidered | Present next prioritized actions |

These states must eventually have explicit operational definitions and observable transition conditions. This document does not prescribe database columns or status codes.

## 6. Responsibilities and boundaries

| Participant or component | Responsibility | Boundary |
|---|---|---|
| Developer | Reviews recommendations, selects an action, answers questions, and makes development decisions | Remains the explicit decision-maker |
| `table_1` | Supplies the authoritative project-level record context | Its schema is not redefined by this workflow document |
| Colony | Supplies the methodology and concepts that govern development progression | Must not be replaced by a parallel hard-coded workflow |
| `pulsar.fn_colony_inception` | Creates the initial Inception record in PB | Existing responsibility; no new behavior is implied here |
| `pulsar.fn_colony_guidance` | Reports possible next development steps | Existing guidance capability; prioritization and interactive execution are target extensions |
| Pali Analyst | Analyzes the business-system context using `table_1` and Colony | Analysis does not itself authorize uncontrolled data mutation |
| PULSAR workflow mechanism | Coordinates prioritization, selection, record creation, questions, updates, focus, and completion evaluation | Must use controlled and traceable PULSAR operations |

## 7. Architectural principles and constraints

The target mechanism must satisfy the following constraints:

1. **Colony remains the methodological source.** The workflow is derived from `table_1` and Colony, not from an independent hard-coded sequence.
2. **One authoritative project context.** Do not create a duplicate source of truth for project facts or development records.
3. **Explicit developer choice.** Recommendations do not automatically become accepted work.
4. **Persistent active focus.** Related-record creation must not silently replace the active record.
5. **Traceable reasoning and changes.** Recommendations, selections, questions, answers, record updates, and related-record creation must be traceable to their context.
6. **Evidence-based completion.** A record is not complete merely because the question list has ended; completion must be evaluated against applicable conditions and available evidence.
7. **No unsupported assumptions.** Unknown PB/SB routing rules, completion semantics, or schema details must be established from authoritative project definitions before implementation.
8. **Controlled mutations.** Pali Analyst may analyze and recommend; data changes must pass through validated PULSAR operations.
9. **Preserve existing behavior.** Existing Inception and Guidance behavior must remain valid while the workflow evolves.
10. **Observable iteration.** Each implementation increment must have a testable result and a reproducible verification path.

## 8. Implementation boundaries and open definitions

This document defines the intended behavior, but it does not claim that the full target workflow has already been implemented.

Before implementation, the following details must be examined and formally defined from the actual `table_1`, Colony artifacts, and PULSAR source:

- the exact record fields and relationships used to identify an active record;
- the authoritative rules for deciding whether a new record belongs in PB or SB;
- the operational definition of record completeness;
- how incomplete, in-progress, completed, blocked, or superseded conditions are represented, if such states are required;
- how recommendations are ranked and how their rationale is exposed;
- how questions are linked to the active record and how answers are persisted;
- how related records are linked to their originating answer and active record;
- how a developer resumes an interrupted completion cycle;
- how duplicate recommendations or duplicate records are detected;
- how errors, conflicting answers, and insufficient evidence are surfaced.

No database field, status code, algorithm, or function name is prescribed here unless it is already identified in the current baseline.

## 9. Proposed controlled implementation sequence

The implementation should proceed in small, independently verifiable increments:

| Increment | Focus | Verifiable outcome |
|---|---|---|
| 1 | Inspect current `table_1`, PB/SB structures, Colony definitions, and existing function behavior | A source-backed model of current records and transitions |
| 2 | Define active-record identity and completion semantics | Explicit definitions with testable conditions |
| 3 | Define the recommendation contract and priority rationale | A stable, inspectable list of candidate actions |
| 4 | Implement explicit developer selection and controlled record creation | One selected action creates one correctly linked PB/SB record |
| 5 | Define the question-and-answer contract | Questions and answers are associated with the active record |
| 6 | Implement answer processing and related-record creation | Updates and related records are traceable; active focus is preserved |
| 7 | Implement completion evaluation and continuation invitation | Completion is evidence-based and the next focus is offered |
| 8 | Test the end-to-end cycle and failure cases | Reproducible evidence that existing and new behavior work together |

This sequence is a proposed implementation plan. It does not imply that these increments have already been completed.

## 10. Verification criteria

The target workflow is acceptable only when tests and observations demonstrate that:

- a new project receives its Inception record in PB;
- the developer can open and inspect that record from the project panel;
- guidance candidates are based on the actual project context;
- candidates are presented in a reasoned priority order;
- only the developer-selected candidate is created as the next action;
- the created record is assigned to the appropriate backlog and linked to its context;
- generated questions address missing information for the active record;
- answers update the intended record;
- related records can be created without changing the active focus;
- the mechanism does not ask for information already adequately available;
- incomplete records are not incorrectly declared complete;
- completion leads to an invitation to continue with pending work;
- errors and uncertain conditions are observable and do not silently corrupt project state;
- existing Inception and Guidance behavior remains intact.

## 11. Relationship to Golden Basics

This document applies the Golden Basics (GB) principles as follows:

| GB principle | Application in this workflow |
|---|---|
| GB-01 — Build First | This document records a target workflow after the existing Inception and Guidance capabilities have been established. It does not present future behavior as implemented. |
| GB-02 — Minimality | The mechanism extends existing PULSAR and Colony capabilities instead of creating duplicate workflow systems. |
| GB-03 — Define First | Active record, related record, recommendation, and completion are defined before implementation details are expanded. |
| GB-04 — Operationality | States and transitions are described through observable behavior. |
| GB-05 — Separation | Methodology, project data, analysis, and execution responsibilities are distinguished. |
| GB-06 — Traceability | Recommendations, decisions, questions, answers, and resulting records must remain traceable. |
| GB-07 — Test Early | Each implementation increment has a verifiable outcome. |
| GB-08 — Evidence First | Completion and recommendations must be supported by project evidence. |
| GB-09 — Observe Before Conclude | The mechanism must expose unresolved information rather than assume completion. |
| GB-10 — No Duplication | Existing `table_1`, PB/SB, Colony, and PULSAR capabilities remain authoritative. |
| GB-11 — Single Source | Authoritative project concepts and records must have one clear source of truth. |
| GB-12 — Minimal Change | Existing working functions should not be changed without a demonstrated need. |
| GB-13 — Preserve State | New workflow behavior must preserve validated project data and existing functionality. |
| GB-14 — Failure as Evidence | Errors and ambiguous answers become observable inputs for correction. |
| GB-15 — Controlled Evolution | The workflow is implemented through controlled increments. |
| GB-16 — Stage Isolation | Each increment has a defined scope and verifiable outcome. |
| GB-17 — Reproducibility | Verification scenarios must be repeatable. |
| GB-18 — Explicitness | Important states, events, decisions, and transitions are explicit. |
| GB-19 — Concept Before Prose | The workflow concepts are established before implementation detail is prescribed. |
| GB-20 — Document Reality | Current capabilities and target capabilities are explicitly separated. |
| GB-21 — No Unnecessary Complexity | No unverified schema or algorithm is introduced in this specification. |
| GB-22 — Principle → Test → Observation → Correction | Development and validation follow an evidence-driven feedback loop. |
| GB-23 — Scientific & Technical Documentation | The technical specification is written in English and uses tables and precise definitions where useful. |
| GB-24 — Glossary | The English glossary and its Persian translation are included below. |

## 12. Glossary

### 12.1 English glossary

| Term | Definition |
|---|---|
| Active record | The PB or SB record currently being completed and kept as the primary workflow focus. |
| Backlog | A structured collection of development records. |
| Colony | The development methodology that provides the concepts and constraints for the workflow. |
| Completion condition | An explicit, evaluable condition that must be satisfied before a record is considered complete. |
| Guidance | Context-aware support that identifies possible next development steps. |
| Inception | The initial development record created when a project is initialized. |
| Pali Analyst | The analysis capability used to interpret the business-system context based on `table_1` and Colony. |
| PB / SB | The two backlog destinations used by the current workflow; their expansions are not defined in this document. |
| Priority order | The ordered presentation of candidate actions according to their relevance to the current project context. |
| Related record | A record identified during active-record completion and linked to the relevant context. |
| `table_1` | The project-level record structure used as a source of context in the PULSAR-Colony implementation. |

### 12.2 واژه‌نامه فارسی

| اصطلاح | تعریف |
|---|---|
| رکورد فعال (Active record) | رکوردی در PB یا SB که در حال حاضر تکمیل می‌شود و تمرکز اصلی جریان کار روی آن باقی می‌ماند. |
| بک‌لاگ (Backlog) | مجموعه‌ای ساخت‌یافته از رکوردهای توسعه. |
| کلنی (Colony) | متدولوژی توسعه‌ای که مفاهیم و محدودیت‌های حاکم بر این جریان کار را فراهم می‌کند. |
| شرط تکمیل (Completion condition) | شرطی صریح و قابل ارزیابی که پیش از کامل تلقی‌شدن یک رکورد باید برقرار باشد. |
| راهنما (Guidance) | سازوکار آگاه از زمینه پروژه که مراحل ممکن بعدی توسعه را مشخص می‌کند. |
| اینسپشن (Inception) | نخستین رکورد توسعه که هنگام آغاز پروژه ایجاد می‌شود. |
| تحلیلگر پالی (Pali Analyst) | قابلیت تحلیل برای تفسیر زمینه سیستم تجاری بر اساس `table_1` و Colony. |
| PB / SB | دو مقصد بک‌لاگ در جریان کار فعلی؛ بسط اختصارات در این سند تعریف نشده است. |
| ترتیب اولویت (Priority order) | ترتیب نمایش گزینه‌های اقدام بر اساس میزان ارتباط آن‌ها با وضعیت فعلی پروژه. |
| رکورد مرتبط (Related record) | رکوردی که هنگام تکمیل رکورد فعال شناسایی و با زمینه مربوط به آن مرتبط می‌شود. |
| `table_1` | ساختار رکوردهای سطح پروژه که در پیاده‌سازی PULSAR-Colony به‌عنوان منبع زمینه استفاده می‌شود. |

---

**Document control:** COL-ARCH-WF-001 · Version 1.0 · 2026-11-30 · Target workflow specification


## 9. Implementation status — 2026-12-02

The first implementation increment connects the PULSAR backend to the authoritative
`pulsar.fn_colony_guidance(bigint, bigint)` function. The previous Python-side
Table 1 evaluator is no longer used by the runtime guidance endpoint.

The project page now hosts a developer guidance panel. It displays the
`recommended_actions` returned by the database function and requires explicit
developer confirmation before submitting a selected action.

The selection endpoint re-runs the guidance function immediately before execution.
For Primary Usecase creation, the developer must first select the Inception PB
record; the selected PB ID is included in the request and is revalidated by
`fn_colony_guidance`. The endpoint accepts only an action code that is still
present in that exact current result.

The executable actions in this increment are:

- `RUN_COLONY_INCEPTION` invokes `pulsar.fn_colony_inception(bigint)`.
- `CREATE_PRIMARY_USECASE` is proposed only when the developer selects the
  Inception PB record and the current Table 1 row 2 conditions are satisfied.
  It invokes `pulsar.fn_colony_create_primary_usecase(bigint)`.

The Primary Usecase creation function is maintained in PULSAR-COLONY under
`SQL/pulsar.fn_colony_create_primary_usecase.sql`. It locks the project row,
re-reads Table 1 row 1 and row 2, validates the exact PB/Insert/Usecase/
Deriving Usecase/Request/Primary Usecase mapping and the Null → Create state
semantics, checks for an existing matching record, and inserts at most one
Primary Usecase PB record. The PB score lifecycle trigger remains responsible
for assigning the applicable score definition. No PB owner is inferred or
assigned by this action.

Both creation functions leave transaction ownership to the caller. PULSAR commits
only after the selected database function returns successfully.

### Deployment prerequisites

1. In PULSAR-COLONY, apply the current `SQL/pulsar.fn_colony_guidance.sql`.
2. In PULSAR-COLONY, apply `SQL/pulsar.fn_colony_create_primary_usecase.sql`.
3. Ensure the current `pulsar.fn_colony_inception(bigint)` is installed.
4. In PULSAR, apply `SQL/colony_guidance_translation.sql`.
5. Pull the matching PULSAR branch and restart the backend/frontend services.

This increment does not implement the subsequent question-and-answer completion
cycle. Database installation, integration execution, and end-to-end UI verification
remain pending in the target environment.

## 10. Selected-action execution contract — 2026-12-02

The read-only database guidance function is the authority for current action availability. PULSAR re-evaluates guidance immediately before executing a developer selection and accepts only an action code that remains present in the fresh result. The client cannot supply a database function name or SQL statement.

| Action code | Table_1 row | Target | Execution function |
|---|---:|---|---|
| `RUN_COLONY_INCEPTION` | 1 | PB | `pulsar.fn_colony_inception(bigint)` |
| `CREATE_PRIMARY_USECASE` | 2 | PB | `pulsar.fn_colony_create_primary_usecase(bigint)` |

Primary Usecase creation is offered only after the developer selects the Inception PB record and the current Table_1 row 2 conditions are satisfied. The creation function locks the project, revalidates the exact Table_1 mapping, checks for an existing matching record, and creates at most one Primary Usecase PB item.

The action does not infer a PB owner, assign a parent relationship, or translate RP into PB priority. The score lifecycle trigger remains responsible for applicable score assignment.

Both database creation functions are transaction-neutral. PULSAR owns commit and rollback and commits only after the selected function returns successfully.

The SQL implementation remains maintained in PULSAR-COLONY. Installation and live database verification are separate deployment prerequisites; passing PULSAR unit tests does not establish that the database functions are installed or operational.


## 10. PULSAR UI and authorization implementation baseline

The implementation is maintained in the PULSAR repository. PULSAR is the sole active source repository for application code, SQL, tests, and curated Colony implementation documentation. The former PULSAR-COLONY repository is treated as an archive and is not updated as part of this workflow.

### 10.1 Context-aware launcher

The generic page runtime exposes one Colony Guidance launcher when all of the following are true:

- the current page is a Colony page;
- the authenticated user has the effective `COLONY.GUIDANCE.VIEW` permission;
- a valid Project context can be resolved from the selected record, navigation record, route parameters, or runtime context.

The context resolver distinguishes Project, PB, and SB records using the available record identifiers. It does not derive record identity from titles, labels, or display text.

The launcher is user-initiated. Selecting a Grid row does not open or execute Guidance.

### 10.2 Floating panel behavior

`ColonyGuidancePanel.vue` is a floating, dismissible workspace teleported to the document body. It does not occupy a Grid row or alter the Grid layout. It is opened and closed through the launcher and receives the current resolved context as a prop. When the selected context changes while the panel is open, the panel reevaluates that context.

Closing the panel does not clear the selected Grid record or the page navigation context.

### 10.3 Authorization

The Guidance read endpoint requires both:

1. active page-view access for the supplied Colony page key; and
2. the effective `COLONY.GUIDANCE.VIEW` permission.

The endpoint rejects non-Colony page keys. The action-selection endpoint additionally requires active page insert access. Hiding the launcher is only a usability measure; Backend authorization remains mandatory.

The permission definition and UI translations are provisioned by `SQL/colony_guidance_access.sql`. An administrator must execute this script and grant `COLONY.GUIDANCE.VIEW` to the intended users.

### 10.4 Current Project, PB, and SB evaluation boundary

Project and PB evaluation continue to use the authoritative read-only database function:

`pulsar.fn_colony_guidance(bigint, bigint)`

For an SB context, the Backend first verifies that the selected SB belongs to the supplied PB and Project. Until an authoritative SB-specific evaluator is defined from Colony methodology and the actual SB lifecycle model, the current response explicitly identifies its assessment as inherited from the verified parent PB. Parent-PB executable recommendations are not exposed as executable actions in an SB context.

This is an intentional safety boundary. The implementation must not infer an SB lifecycle transition from PB status, SB status, or record titles. Native SB guidance requires a separately reviewed methodology contract and database evaluator.

### 10.5 Operational verification

After deploying the code, execute `SQL/colony_guidance_access.sql`, grant the permission, and verify:

- no automatic panel opening on row selection;
- the launcher is absent without the Guidance permission;
- Project and PB contexts return the existing authoritative assessment;
- an SB context validates the complete SB → PB → Project relationship and displays the inherited-scope notice;
- the floating panel closes without changing Grid selection;
- an action can execute only after explicit developer confirmation and Backend revalidation.
