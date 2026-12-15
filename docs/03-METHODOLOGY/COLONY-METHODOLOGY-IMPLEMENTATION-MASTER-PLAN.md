<!-- Curated source copy. Original: HamidColahi/PULSAR-COLONY/02-ARCHITECTURE/02-COLONY-METHODOLOGY/001-COLONY-METHODOLOGY-IMPLEMENTATION-MASTER-PLAN-EN.md | Source commit: 5f9ffab4f8b287bf10db7d298086ab964b8ddda4. Keep PULSAR-specific implementation updates here synchronized with the authoritative source where applicable. -->

# Colony Methodology: Analysis and Implementation Master Plan for PULSAR

**Document ID:** COL-ARCH-MP-001  
**Version:** 1.0  
**Date:** 2026-12-02  
**Status:** Proposed Implementation Master Plan  
**Classification:** Scientific and Technical Architecture Document  
**Methodological Source:** *Colony: A New Agile Hybrid Methodology for Software Development Inspired by Jellyfish Systems* (2023)  
**Governing Principles:** Golden Basics (GB-01 to GB-24)  
**Target Platform:** PULSAR

---

## Abstract

Colony is a hybrid software development methodology combining concepts from Scrum and the Unified Process (UP). Its central contribution is a structured mechanism for progressively identifying, prioritizing, elaborating, implementing, validating, and maintaining software requirements through interconnected Use Cases and their associated Elements.

Unlike conventional backlog-oriented approaches, Colony defines a lifecycle in which Events, Reactions, Inquiries, Actions, States, Backlogs, and relative priorities are connected through a set of methodological rules. These rules are represented in Table 1 of the original paper and describe the operational lifecycle of Colony.

An Element is a structured representation of a Use Case together with its associated requirements, products, objects, actors, events, reactions, and supporting models. Related Elements form a Use Case Colony through Request and Invitation relationships.

This document analyzes the Colony methodology, identifies the principal mechanisms required for its execution, and proposes a staged implementation architecture for PULSAR. The proposed architecture aims to transform Colony from a methodological specification into an operational, metadata-driven software engineering environment.

The target development chain is:

**Colony Rules → Development Planning → Element Creation → Element Metadata → Technical Documentation → Component Generation → Runtime Validation → Continuous Evolution**

The implementation strategy is governed by the Golden Basics principles and emphasizes explicit rules, traceability, evidence-based evaluation, controlled evolution, and preservation of validated functionality.

---

# 1. Introduction

## 1.1. Background

Agile software development methods provide flexibility and iterative delivery. However, complex software projects introduce challenges that cannot always be adequately addressed through conventional Scrum practices alone.

These challenges include:

- Distributed team coordination.
- Insufficient attention to non-functional requirements.
- Limited architectural planning.
- Requirements prioritization across multiple stakeholders.
- Incomplete or inconsistent requirements.
- Insufficient technical documentation.
- Requirements expansion and scope management.
- Maintaining traceability across development activities.

The Colony methodology addresses these challenges by combining Scrum's iterative planning and management mechanisms with the structured development lifecycle of the Unified Process.

Its purpose is not merely to organize development tasks. It establishes a systematic approach for deriving the structure of a software system from interconnected Use Cases and their associated requirements and products.

## 1.2. Fundamental Idea

The fundamental idea of Colony is that a software system can be progressively developed through a network of interconnected Elements.

A Primary Use Case initiates the development of an Element. During its elaboration, the Element generates requirements, products, objects, and additional inquiries.

Some of these inquiries result in new Use Cases. New Use Cases may subsequently initiate additional Elements.

The resulting structure is a connected network of Use Cases and Elements, referred to as a Use Case Colony.

Two reactions establish the principal relationships between Elements:

- **Request:** A Use Case requires another Use Case to perform an activity or provide information.
- **Invitation:** A Use Case produces a product that may be consumed by another Use Case.

Consequently, a Colony is not simply a collection of independent Use Cases. It is a structured network of functional dependencies and product relationships.

## 1.3. Objectives of This Document

This document has five objectives:

1. Establish a precise interpretation of the Colony lifecycle and its principal concepts.
2. Explain the operational role of Table 1.
3. Define the structure and lifecycle of an Element.
4. Propose a metadata-driven architecture for implementing Colony in PULSAR.
5. Establish a staged master plan for automated documentation and component generation.

This document is an implementation proposal. It does not imply that every capability described herein has already been implemented in PULSAR.

---

# 2. Colony Methodology Overview

Colony combines Scrum and the Unified Process through five lifecycle phases:

1. Inception
2. Elaboration
3. Construction
4. Transition
5. Maintenance

These phases define the lifecycle of the software development process. They are not necessarily executed as a single linear sequence because maintenance activities and feedback may initiate new development cycles.

## 2.1. Inception

The Inception phase establishes the initial Product Backlog.

The development team collaborates with the Product Owner to identify and define Primary Use Cases (PUCs).

Primary Use Cases represent the most important and valuable system capabilities from the perspective of the primary actors and organizational units.

The purpose of this phase is to:

- Establish the initial Product Backlog.
- Identify Primary Use Cases.
- Define their initial goals and boundaries.
- Establish their relative priorities.
- Obtain an initial understanding of project scope and complexity.

Primary Use Cases provide the starting points from which additional Use Cases can be derived.

The Colony methodology therefore avoids attempting to define the entire Product Backlog at the beginning of the project.

Instead, the backlog is progressively expanded through the derivation of additional Use Cases.

## 2.2. Elaboration

Elaboration is the principal modeling and requirements-discovery phase of Colony.

Sprint Backlog planning is performed for each Use Case. When a Use Case becomes ready for elaboration, the corresponding Sprint Backlog structure is created.

The Elaboration phase progressively develops the Element through:

- Activity Diagram creation.
- Object Action identification.
- Required Information identification.
- Required Object identification.
- Produced Object identification.
- Actor identification.
- Class identification.
- Input and Output definition.
- Include and Extend relationships.
- Decision Point analysis.
- Condition Table definition.
- Validation and completion of the Activity Diagram.

During this process, new Inquiries may generate additional Work Products or new Use Cases.

The Activity Diagram is continuously refined until no further Inquiry is generated.

The normative UML modelling contract, required diagram content, Colony review criteria, and saturation acceptance conditions are defined in the [Activity Diagram Standard for Colony](./ACTIVITY-DIAGRAM-STANDARD.md). This standard supplements this master plan and does not change the authoritative Table_1 rules.

This condition represents the saturation point of the Element's elaboration.

At this point:

- The Activity Diagram reaches the Completed state.
- The corresponding Use Case reaches the Done state.
- The Element becomes eligible for the Construction phase.

Elaboration is therefore not merely the preparation of a diagram. It is a structured process of requirements discovery, dependency analysis, and model completion.

## 2.3. Construction

Construction transforms the validated Element model into an executable software implementation.

According to the methodology, code generation begins from the information contained in the Activity Diagram.

The development process includes:

- Code Generation.
- Preparation of implementation drafts.
- Technical documentation review.
- Main code implementation.
- Interaction Objects Test.
- Integration Test.
- Acknowledge Test.
- User Guide preparation.

The generated code is a starting point for implementation rather than an automatic substitute for engineering review.

The development team remains responsible for examining the generated artifacts, implementing the final functionality, and validating the resulting software.

## 2.4. Transition

Transition prepares the developed software for operational use.

The methodology identifies the following activities:

- Present Demo.
- Beta Testing.
- Interface Testing.
- Parallel Operation Test.
- Data Conversion.
- User Training.

The objective is to validate the software in its intended operational environment and prepare users and stakeholders for deployment.

## 2.5. Maintenance

Maintenance ensures the continued evolution of the software after deployment.

The methodology distinguishes between two principal types of change:

**Modification of an existing Element**

When an existing Element requires modification, its related Use Case returns to the Elaboration process through the appropriate Sprint Backlog activities.

**Introduction of a new Use Case**

When feedback identifies new functionality, a new Use Case is introduced into the Product Backlog and follows the Inception process.

This distinction preserves the conceptual separation between extending an existing capability and introducing a new capability.

---

# 3. Table 1: The Operational Definition of Colony

## 3.1. Role of Table 1

Table 1 defines the Colony lifecycle through a set of ordered methodological rules.

Each row describes an operational relationship between an Event, Reaction, Inquiry, Action, State, Backlog, Relative Priority, and Work Product.

Table 1 must therefore be treated as the authoritative methodological rule source for Colony execution.

It is not merely a descriptive table or a development checklist.

Its rules define how the development process progresses and how new Work Products are generated or existing Work Products are updated.

The PULSAR implementation must preserve this distinction.

## 3.2. Table 1 Structure

The principal columns are:

| Column | Meaning |
|---|---|
| Row | Unique methodological rule position |
| Event | Event that activates the rule |
| Reaction | Reaction associated with the event |
| Inquiry | Requested information, activity, or Work Product |
| Action | Operation to be performed |
| Start State | Required initial state or condition |
| Final State | Expected resulting state |
| Backlog | Destination backlog: PB or SB |
| RP | Relative Priority |
| PBI & SBI | Work Product represented by the rule |

Each column has an independent semantic responsibility.

For example, the Event identifies the triggering context, while the Inquiry identifies what must be created or updated.

The Action determines the operation, and the Start State and Final State define the expected state transition.

The Backlog column determines where the resulting Work Product belongs.

## 3.3. Lifecycle Segmentation of Table 1

The fifty rows of Table 1 cover the following lifecycle segments:

| Rows | Lifecycle Segment | Main Responsibility |
|---|---|---|
| 1–4 | Inception and initial Use Case definition | Establish the initial Product Backlog and define Use Cases |
| 5–35 | Elaboration | Construct and complete the Element |
| 36–41 | Construction | Generate, implement, test, and document the software |
| 42–47 | Transition | Validate and prepare the software for operational use |
| 48–50 | Maintenance | Maintain and evolve existing Elements |

The most important implementation scope for the initial PULSAR Colony engine is rows 1–35 because these rows define the creation and completion of an Element.

However, the architecture must not prevent the later implementation of rows 36–50.

## 3.4. Inception Rules: Rows 1–4

These rows establish the initial Product Backlog and its Use Cases.

The principal operations are:

1. Create the Product Backlog if it does not exist.
2. Derive a Primary Use Case through a Request reaction.
3. Define the Use Case.
4. Move the Use Case into Elaboration.

The initial Product Backlog is therefore established before the detailed construction of individual Elements.

## 3.5. Elaboration Rules: Rows 5–35

These rows define the creation and progressive completion of an Element.

They establish the relationships between:

- Use Case.
- Sprint Backlog.
- Activity Diagram.
- Object Action.
- Requirements.
- Required Information.
- Required Objects.
- Produced Objects.
- Actors.
- Classes.
- Inputs.
- Outputs.
- Include and Extend.
- Decision Points.
- Condition Table.

The rules also define how additional Use Cases are generated through Request and Invitation reactions.

This is the most significant part of Table 1 for the proposed PULSAR implementation.

## 3.6. Construction Rules: Rows 36–41

These rows define the transition from a completed Element model to an implemented software capability.

The sequence includes code generation, implementation, testing, and user documentation.

## 3.7. Transition Rules: Rows 42–47

These rows define operational validation, demonstrations, acceptance-related activities, data conversion, and user training.

## 3.8. Maintenance Rules: Rows 48–50

These rows define periodic, review-based, and emergency maintenance activities.

They preserve the continuous evolution of the software throughout its operational lifetime.

---

# 4. Relative Priority and Element Hierarchy

## 4.1. Owner-Based Relative Priority

The Relative Priority (RP) of a newly created record is derived from the priority of its Owner record.

The governing rule is:

\[
RP_{new}=RP_{owner}+1
\]

For example:

- The Colony Inception record has RP = 1.
- A record whose Owner has RP = 1 receives RP = 2.
- A record whose Owner has RP = 2 receives RP = 3.

This rule must be applied using the actual Owner relationship.

A new record must not receive an arbitrary or independently assigned RP value when its Owner determines the priority.

## 4.2. Owner Relationship

Owner identifies the record from which a new record originates.

It is a structural and traceability relationship.

The Owner relationship must be explicitly stored or reliably resolved from the authoritative data model.

## 4.3. Element Hierarchy

Table 1 also contains hierarchical expressions such as:

- X
- X.1
- X.1.1
- X.1.1.1

These expressions describe the hierarchical position of Work Products within the Element structure.

They must not be confused with the Owner-based RP calculation.

## 4.4. Required Separation

The PULSAR implementation must distinguish:

1. **Owner Relationship:** The origin or parent record of a new Work Product.
2. **Relative Priority:** The priority calculated from the Owner's RP.
3. **Element Hierarchy:** The structural position of a Work Product inside an Element.
4. **Rule Order:** The position of a methodological rule in Table 1.

These concepts may be related, but they are not interchangeable.

This separation is necessary for correct prioritization, dependency tracking, and reproducible development planning.

---

# 5. The Element as the Fundamental Development Unit

## 5.1. Definition

An Element represents a Use Case and all associated information required to understand, elaborate, implement, test, and maintain its functionality.

An Element is not equivalent to a single Use Case record.

It is a structured collection of related Work Products and their relationships.

Its structure may include:

- Use Case.
- Activity Diagram.
- Object Actions.
- Requirements.
- Required Information.
- Required Objects.
- Produced Objects.
- Actors.
- Classes.
- Inputs.
- Outputs.
- Include relationships.
- Extend relationships.
- Decision Points.
- Decision Matrix.
- Condition Table.
- Validation Contracts.
- Technical documentation.
- Implementation artifacts.
- Test artifacts.

The exact composition of an Element is determined by the applicable Colony rules and the requirements of the Use Case.

## 5.2. Element Structure

An Element can be understood through two major branches.

### 5.2.1. Requirements Branch

The Requirements branch describes information and capabilities required by the Use Case.

A typical derivation is:

**Object Action (Requirements) → Required Information → Actor (Requirements)**

Required Objects and their associated Classes also belong to this branch.

A Class derived from a Required Object may generate a new Use Case through a Request reaction.

### 5.2.2. Products Branch

The Products branch describes information and objects produced by the Use Case.

A typical derivation is:

**Object Action (Products) → Produced Object → Class (Produced Object)**

Produced Objects may generate new Use Cases through Invitation reactions.

Output and Actor (Products) are also part of this branch.

## 5.3. Additional Structural Relationships

An Element may also contain:

- Include relationships.
- Extend relationships.
- Decision Points.
- Decision Matrices.
- Condition Tables.

Include and Extend may generate additional Use Cases through Request reactions.

Decision Points and Decision Matrices contribute to the explicit representation of alternative execution paths.

Condition Tables define operational constraints and state-transition conditions.

## 5.4. Element Saturation

An Element is considered elaborated when its Activity Diagram no longer produces additional Inquiries.

This condition is referred to as the saturation point.

The saturation condition is not equivalent to the absence of manually entered tasks.

It must be evaluated against the applicable Colony rules and the actual state of the Element.

When no further Inquiry is generated:

- The Activity Diagram may transition to Completed.
- The corresponding Use Case may transition to Done.
- The Element becomes eligible for Construction.

The PULSAR implementation must make this evaluation explicit and evidence-based.

---

# 6. Condition Table and Operational Constraints

## 6.1. Purpose

The Condition Table defines conditions under which an Element accepts input data and changes record states.

It is therefore an operational part of the Element rather than merely a documentation artifact.

## 6.2. Principal Attributes

The original methodology identifies the following information:

| Attribute | Purpose |
|---|---|
| Class | Class on which the Element performs an activity |
| Trigger Event | Event that activates the Element |
| Order | Execution order of the condition rows |
| Start Status | Accepted initial record status |
| Final State | Resulting status after processing |
| Trimming Time | Approximate processing duration |
| Validation Contract | Validation rules applied when record state changes |

## 6.3. Security and Validation

Condition Tables may also contribute to the definition of non-functional requirements, including data security.

Validation Contracts define constraints that must be satisfied before a record is accepted or its state is changed.

The PULSAR implementation should preserve these definitions as structured metadata so they can be used by documentation, validation, and runtime components.

---

# 7. Proposed PULSAR Implementation Architecture

## 7.1. Architectural Objective

The objective is to transform the Colony methodology into an operational, metadata-driven software engineering environment.

PULSAR should not implement each Table 1 row as an isolated, hardcoded business procedure.

Instead, it should provide reusable engines that interpret methodological rules, evaluate project state, create or update Work Products, and preserve complete traceability.

The proposed architecture consists of the following logical components:

1. Colony Rule Engine.
2. Development Guidance and Planning Engine.
3. Element Creation Engine.
4. Element Metadata Model.
5. Documentation Generation Engine.
6. Validation Engine.
7. Component Generation Engine.
8. Lifecycle and Feedback Management.

These are logical responsibilities. They do not necessarily require one independent Python module or database service per component.

The physical implementation should follow the existing PULSAR architecture and avoid unnecessary duplication.

## 7.2. Colony Rule Engine

The Colony Rule Engine interprets Table 1 and evaluates applicable rules against the actual project state.

Its responsibilities include:

- Loading methodological rules.
- Identifying applicable Events.
- Evaluating Reaction conditions.
- Resolving Inquiries.
- Evaluating Action requirements.
- Checking Start States.
- Determining expected Final States.
- Identifying target Backlogs.
- Resolving Owner relationships.
- Calculating RP.
- Producing explicit evaluation results.

The engine must distinguish between:

- A rule that exists.
- A rule whose conditions are satisfied.
- A rule that has been evaluated.
- A rule that has been executed.
- A Work Product that has been successfully created or updated.

These states must not be treated as equivalent.

## 7.3. Development Guidance and Planning Engine

This engine evaluates the current project state and determines which development actions are available.

It uses the Colony Rule Engine and actual project evidence.

Its output should identify:

- Current development state.
- Applicable Table 1 rules.
- Matched and unmatched records.
- Missing Work Products.
- Available development options.
- Required developer decisions.
- Rule evaluation limitations.
- Evidence supporting each recommendation.

The engine may use AI-based assistance for interpretation, clarification, and analysis.

However, methodological rules and actual database state remain authoritative.

AI-generated explanations must not be treated as evidence that a Work Product exists or that a rule has been completed.

## 7.4. Element Creation Engine

The Element Creation Engine executes approved development actions.

Its responsibilities include:

- Creating PB and SB records.
- Establishing Owner relationships.
- Calculating relative priorities.
- Creating Work Product relationships.
- Applying required state transitions.
- Maintaining Table 1 traceability.
- Recording execution results.
- Detecting duplicate or inconsistent records.

All creation and update operations must follow the applicable methodological rules.

The engine must support explicit developer selection and approval where required.

A read-only recommendation must not silently become a database mutation.

## 7.5. Element Metadata Model

The Element Metadata Model represents the complete structural definition of an Element.

It must provide a consistent representation of the Element's Work Products, relationships, attributes, and lifecycle states.

The model should support:

- Use Case metadata.
- Activity Diagram metadata.
- Object Action metadata.
- Requirement metadata.
- Product metadata.
- Actor metadata.
- Class metadata.
- Input and Output metadata.
- Include and Extend relationships.
- Decision Point metadata.
- Decision Matrix metadata.
- Condition Table metadata.
- Validation Contract metadata.
- Documentation references.
- Implementation references.
- Test references.

The model must be driven by Colony definitions and PULSAR metadata rather than hardcoded assumptions about individual business modules.

## 7.6. Documentation Generation Engine

Technical documentation should be generated from validated Element metadata.

The documentation process should not require developers to manually reproduce information already stored in the Element model.

Depending on the available metadata, generated documentation may include:

- Use Case Specification.
- Activity Diagram Description.
- Object Action Specification.
- Requirements Specification.
- Actor Description.
- Class and Object Documentation.
- Input and Output Specifications.
- Decision Matrix.
- Condition Table.
- Validation Contracts.
- Technical Design Documentation.
- Implementation References.
- Test Specifications.
- User Guide.

Every generated document should preserve its relationship to the originating Element and relevant Table 1 rules.

Documentation must reflect the actual validated state of the model.

Incomplete or unvalidated metadata must not be presented as a completed technical specification.

## 7.7. Validation Engine

The Validation Engine evaluates the completeness, consistency, and correctness of Element metadata.

Validation should occur throughout Elaboration rather than only at its completion.

Examples include:

- Missing required metadata.
- Invalid Owner relationships.
- Incorrect relative priority.
- Missing required Inputs or Outputs.
- Unresolved Request relationships.
- Unresolved Invitation relationships.
- Inconsistent Class definitions.
- Invalid state transitions.
- Incomplete Decision Matrices.
- Invalid Condition Table definitions.
- Missing Validation Contracts.
- Inconsistent Activity Diagram relationships.

Validation results should be explicit, traceable, and reproducible.

## 7.8. Component Generation Engine

The existing PULSAR function pulsar.fn_build_component is intended to participate in the final transformation of validated metadata into executable PULSAR components.

The proposed generation sequence is:

**Validated Element Metadata → Component Definition → Component Configuration → Generated Component → Runtime Validation**

The function must consume authoritative metadata rather than relying on duplicated business-specific definitions.

The generated component must retain traceability to:

- Its originating Element.
- Its Use Case.
- Its relevant Work Products.
- Its Table 1 rules.
- Its metadata version.
- Its generation operation.

The precise metadata contract and generation behavior of pulsar.fn_build_component must be verified against its actual implementation before the integration is finalized.

---

# 8. Proposed End-to-End Development Workflow

The target workflow is:

1. Initialize the Colony project.
2. Evaluate the current project state.
3. Identify the next applicable Table 1 rule.
4. Present available development options.
5. Obtain the required developer decision.
6. Create or update the appropriate PB or SB Work Product.
7. Establish Owner and other structural relationships.
8. Calculate relative priority.
9. Generate the required inquiries and metadata.
10. Validate the resulting metadata.
11. Repeat Elaboration while new Inquiries remain.
12. Evaluate the Element saturation condition.
13. Complete the Element model.
14. Generate technical documentation.
15. Validate documentation and metadata consistency.
16. Generate the required PULSAR component.
17. Execute runtime and functional validation.
18. Continue through Construction, Transition, and Maintenance.

The workflow must support interruption and resumption.

Each important operation must preserve its state and evidence so that the development process can continue without losing validated work.

## 8.1. Developer Approval

The developer remains responsible for decisions that require human judgment or approval.

The system may recommend an action, but it must explicitly distinguish:

- Recommendation.
- Developer selection.
- Approved execution.
- Successful execution.
- Verified result.

This separation is necessary for controlled and auditable development.

## 8.2. AI Assistance

Pali General, Pali Tracer, and Pali Analyst may support different aspects of the workflow.

Their assistance should remain within clearly defined responsibilities.

AI assistance may help with:

- General interaction and explanations.
- Architecture and execution tracing.
- Requirements analysis.
- Ambiguity identification.
- Documentation interpretation.
- Review of proposed metadata.

AI output must not override Table 1, validated project state, or explicit developer decisions.

---

# 9. Implementation Master Plan

The implementation should proceed through controlled stages.

Each stage must have a defined scope, implementation result, and verification criteria.

## Stage 1 — Colony Rule Engine

**Objective:** Establish a reusable engine for interpreting and evaluating Table 1.

Main activities:

- Verify the Table 1 data structure.
- Define the operational semantics of each rule field.
- Implement rule retrieval and evaluation.
- Implement Event and Reaction evaluation.
- Implement Start State and Final State evaluation.
- Implement Owner resolution.
- Implement RP calculation.
- Implement duplicate and conflict detection.
- Preserve rule evaluation evidence.

**Expected outcome:** A deterministic and traceable rule evaluation engine.

**Acceptance criteria:**

- Equivalent inputs produce equivalent evaluation results.
- Rule evaluation does not mutate project data unless explicitly authorized.
- Every evaluation identifies its rule and evidence.
- Unsupported transitions are explicitly reported rather than inferred.

## Stage 2 — Element Creation Engine

**Objective:** Implement the creation and progressive elaboration of Elements.

Main activities:

- Implement PB and SB creation.
- Establish Owner relationships.
- Calculate RP from the Owner.
- Create Work Product relationships.
- Implement the applicable Table 1 transitions.
- Record execution history.
- Support developer selection and approval.
- Implement safe handling of duplicate and conflicting records.

**Expected outcome:** A controlled engine capable of creating Element structures according to Colony rules.

**Initial implementation scope:** Table 1 rows 1–35.

Later rows should be introduced through controlled extensions.

## Stage 3 — Element Metadata Model

**Objective:** Establish the authoritative metadata representation of an Element.

Main activities:

- Define metadata entities and relationships.
- Map Table 1 Work Products to metadata structures.
- Define metadata lifecycle states.
- Define metadata validation rules.
- Preserve Element-level traceability.
- Support incremental metadata updates.

**Expected outcome:** A consistent and reusable Element metadata model.

## Stage 4 — Automatic Documentation

**Objective:** Generate technical documents from validated metadata.

Main activities:

- Define documentation templates.
- Map metadata structures to document sections.
- Generate diagrams and structured specifications.
- Preserve links to originating Work Products.
- Support document versioning.
- Validate documentation consistency.

**Expected outcome:** Reproducible technical documentation derived from Element metadata.

## Stage 5 — Component Generation

**Objective:** Integrate the validated Element metadata with pulsar.fn_build_component.

Main activities:

- Inspect and define the actual function contract.
- Map metadata to component definitions.
- Generate component configuration.
- Generate executable components.
- Validate generated artifacts.
- Preserve generation traceability.
- Support controlled regeneration.

**Expected outcome:** Metadata-driven generation of PULSAR components.

## Stage 6 — Lifecycle Automation

**Objective:** Extend the implementation across the complete Colony lifecycle.

Main activities:

- Construction workflow.
- Automated and assisted testing.
- User Guide generation.
- Transition activities.
- Deployment-related validation.
- Maintenance workflow.
- Feedback processing.
- Existing Element modification.
- New Use Case introduction.

**Expected outcome:** An integrated Colony development lifecycle within PULSAR.

---

# 10. Verification and Quality Strategy

The implementation must follow an evidence-driven development process.

The fundamental verification cycle is:

**Principle → Test → Observation → Correction**

Each stage must define:

- Its intended behavior.
- Its observable inputs.
- Its expected outputs.
- Its acceptance criteria.
- Its failure conditions.
- Its verification evidence.

## 10.1. Deterministic Evaluation

Where a Colony rule requires deterministic behavior, equivalent structural inputs must produce equivalent results.

Rule evaluation must not depend on undocumented assumptions or hidden AI decisions.

## 10.2. Traceability

The implementation must preserve traceability across:

**Table 1 Rule → Event → Inquiry → Work Product → Owner → Element Metadata → Documentation → Component → Runtime Result**

The traceability model should make it possible to identify the methodological origin of a generated component and the evidence supporting its creation.

## 10.3. Preservation of Existing Functionality

New Colony capabilities must not compromise validated PULSAR functionality.

Changes should be minimal, isolated, and tested.

Existing working services should not be modified without a clear implementation requirement.

## 10.4. Reproducibility

Important operations must be reproducible.

This includes:

- Rule evaluation.
- Relative priority calculation.
- Element metadata generation.
- Documentation generation.
- Component generation.
- Validation results.

The system should preserve sufficient execution information to reconstruct and explain important results.

---

# 11. Architectural Principles and Constraints

The following constraints govern the proposed implementation.

1. Table 1 remains the authoritative source of Colony methodological rules.
2. Colony rules must not be duplicated across unrelated application layers.
3. The implementation must distinguish rule definition from rule evaluation and execution.
4. Owner relationships must be explicit and traceable.
5. Relative Priority must be calculated from the actual Owner record.
6. Element hierarchy must remain distinct from Relative Priority.
7. Element metadata must be reusable by documentation and component generation.
8. Generated documentation must reflect validated metadata.
9. Component generation must consume authoritative metadata.
10. AI assistance must not replace deterministic methodological evaluation.
11. Developer approval must remain explicit where required.
12. Unsupported transitions must not be inferred.
13. Every major implementation stage must have verifiable acceptance criteria.
14. Existing validated PULSAR functionality must be preserved.
15. Implementation complexity must be justified by an identifiable methodological or operational requirement.

---

# 12. Current Implementation Baseline and Scope Boundaries

This section distinguishes the proposed architecture from the implementation state observed during preparation of this document.

The current development work has established an initial deterministic Colony development guidance service.

The service evaluates actual project data against Table 1 and currently supports deterministic evaluation of the initial Inception and Primary Use Case transitions.

The observed test project state demonstrates:

- An existing Colony Inception record.
- A matched Table 1 row 1.
- No existing Primary Use Case record.
- An available development option corresponding to Table 1 row 2.

The service operates in read-only evaluation mode and does not create Work Products automatically.

This implementation provides an initial foundation for the proposed Colony Rule Engine.

However, it does not yet constitute a complete implementation of rows 1–35 or the complete Colony lifecycle.

The following capabilities remain subjects of subsequent implementation and verification:

- Generalized Table 1 rule execution.
- Complete Owner and RP handling in Work Product creation.
- Full Element Creation Engine.
- Complete Element metadata representation.
- Automatic technical documentation.
- Metadata-driven component generation.
- Full Construction, Transition, and Maintenance automation.

The implementation must progress from the verified baseline rather than assuming these capabilities already exist.

---

# 13. Conclusion

The Colony methodology provides a structured approach for transforming initial software goals into interconnected, progressively elaborated, and implementable software Elements.

Its principal strength lies in connecting requirements engineering, development planning, structural modeling, implementation, validation, and maintenance through a common set of methodological rules.

Table 1 is the operational foundation of this approach.

For PULSAR, the most important architectural objective is to transform Table 1 from a passive methodological reference into an executable and traceable rule system.

The Element Creation Engine must then use these rules to construct complete Element structures.

The resulting metadata becomes the authoritative source for technical documentation, validation, and component generation.

In this architecture, pulsar.fn_build_component represents the component-generation stage of a larger engineering process rather than an isolated code-generation utility.

The proposed implementation therefore establishes the following development chain:

**Methodological Rules → Deterministic Planning → Element Creation → Structured Metadata → Automatic Documentation → Component Generation → Runtime Validation → Continuous Evolution**

By implementing this chain incrementally and according to the Golden Basics principles, PULSAR can evolve into a metadata-driven environment in which software development is systematically derived from the Colony methodology.

---

# References

1. *Colony: A New Agile Hybrid Methodology for Software Development Inspired by Jellyfish Systems*. 2023. Section 6, "Colony Methodology", pp. 8–14, including Table 1, "Colony Methodology Life Cycle".
2. Golden Basics (GB), principles GB-01 to GB-24. PULSAR-COLONY repository, 01-FOUNDATION/01-METHODOLOGY/Golden Basics(GB)/.
3. PULSAR-COLONY development workflow specification: COL-ARCH-WF-001.

---

# Glossary (English)

| Term | Definition |
|---|---|
| Colony | A hybrid software development methodology combining Scrum and UP concepts |
| Element | A structured representation of a Use Case and its associated requirements, products, objects, and models |
| Use Case Colony | A connected network of related Use Cases and Elements |
| Primary Use Case (PUC) | An initial high-value Use Case used to initiate the development of an Element |
| Product Backlog (PB) | The ordered collection of product-level Work Products |
| Sprint Backlog (SB) | The collection of Work Products and inquiries planned for elaboration and sprint activities |
| Work Product | An artifact created or updated through a Colony rule |
| Event | A methodological occurrence that activates a rule |
| Reaction | The response associated with an Event, including Request and Invitation |
| Inquiry | A request for information, an activity, or a Work Product |
| Owner | The record from which a new Work Product originates |
| Relative Priority (RP) | A priority value calculated from the RP of the Owner record |
| Element Hierarchy | The structural position of a Work Product within an Element |
| Activity Diagram | A model describing the flow of activities within a Use Case |
| Object Action | An action associated with an object in an Element |
| Requirement | Information or functionality required by a Use Case |
| Product | An output or object produced by a Use Case |
| Produced Object | An object generated through an Element's activities |
| Required Object | An object required by an Element |
| Actor | A person or external entity interacting with a Use Case |
| Include | A relationship representing included Use Case behavior |
| Extend | A relationship representing additional or conditional Use Case behavior |
| Decision Point | A point at which alternative execution paths are evaluated |
| Decision Matrix | A structured representation of decision conditions and outcomes |
| Condition Table | A structure defining input acceptance and state-transition conditions |
| Validation Contract | A set of constraints used to validate data or state changes |
| Saturation Point | The condition at which an Element produces no further Inquiry |
| Metadata | Structured information describing an Element and its Work Products |
| Deterministic Evaluation | Evaluation that produces equivalent results for equivalent structural inputs |
| Component Generation | Transformation of validated metadata into executable software components |
| Traceability | The ability to identify and follow the relationships between rules, artifacts, and results |

# Glossary (Persian)

| اصطلاح | تعریف |
|---|---|
| Colony | متدولوژی ترکیبی توسعه نرم‌افزار بر پایه مفاهیم Scrum و UP |
| Element | نمایش ساختاریافته یک Use Case به همراه نیازمندی‌ها، محصولات، اشیاء و مدل‌های مرتبط |
| Use Case Colony | شبکه‌ای متصل از Use Caseها و Elementهای مرتبط |
| Primary Use Case (PUC) | مورد کاربرد اولیه و باارزشی که آغازگر ایجاد یک Element است |
| Product Backlog (PB) | مجموعه مرتب‌شده Work Productهای سطح محصول |
| Sprint Backlog (SB) | مجموعه Work Productها و Inquiryهای برنامه‌ریزی‌شده برای فعالیت‌های Elaboration و Sprint |
| Work Product | مصنوعی که از طریق یکی از قواعد Colony ایجاد یا به‌روزرسانی می‌شود |
| Event | رویدادی که یک قاعده متدولوژی را فعال می‌کند |
| Reaction | واکنش مرتبط با یک Event، شامل Request و Invitation |
| Inquiry | درخواست اطلاعات، انجام فعالیت یا ایجاد یک Work Product |
| Owner | رکوردی که منشأ ایجاد یک Work Product جدید است |
| Relative Priority (RP) | اولویتی که از مقدار RP رکورد Owner محاسبه می‌شود |
| Element Hierarchy | موقعیت ساختاری یک Work Product درون Element |
| Activity Diagram | مدلی که جریان فعالیت‌ها در یک Use Case را توصیف می‌کند |
| Object Action | عملیاتی که به یک شیء درون Element مرتبط است |
| Requirement | اطلاعات یا قابلیت موردنیاز یک Use Case |
| Product | خروجی یا شیئی که توسط یک Use Case تولید می‌شود |
| Produced Object | شیئی که از طریق فعالیت‌های یک Element تولید می‌شود |
| Required Object | شیئی که یک Element برای اجرای فعالیت‌های خود به آن نیاز دارد |
| Actor | شخص یا موجودیت خارجی که با یک Use Case تعامل دارد |
| Include | رابطه‌ای که رفتار یک Use Case را به رفتار Use Case دیگری متصل می‌کند |
| Extend | رابطه‌ای که رفتار تکمیلی یا شرطی را به یک Use Case اضافه می‌کند |
| Decision Point | نقطه‌ای که در آن مسیرهای اجرایی جایگزین ارزیابی می‌شوند |
| Decision Matrix | نمایش ساختاریافته شرایط و نتایج تصمیم‌گیری |
| Condition Table | ساختاری برای تعریف شرایط پذیرش ورودی و تغییر وضعیت |
| Validation Contract | مجموعه محدودیت‌هایی که برای اعتبارسنجی داده یا تغییر وضعیت استفاده می‌شود |
| Saturation Point | وضعیتی که در آن دیگر Inquiry جدیدی از یک Element تولید نمی‌شود |
| Metadata | اطلاعات ساختاریافته توصیف‌کننده یک Element و Work Productهای آن |
| Deterministic Evaluation | ارزیابی‌ای که برای ورودی‌های ساختاری معادل، نتایج معادل تولید می‌کند |
| Component Generation | تبدیل Metadata تأییدشده به کامپوننت‌های اجرایی نرم‌افزار |
| Traceability | قابلیت شناسایی و دنبال کردن ارتباط میان قواعد، مصنوعات و نتایج |
