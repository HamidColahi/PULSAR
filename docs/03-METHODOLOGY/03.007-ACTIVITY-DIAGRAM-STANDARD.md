# Activity Diagram Standard for Colony

| Document metadata | Value |
|---|---|
| Document ID | COL-MOD-AD-001 |
| Version | 1.0 |
| Date | 2026-12-15 |
| Status | Adopted modelling standard |
| Scope | Activity Diagrams for Colony Elements in PULSAR |
| Language | English (canonical) |
| Governing principles | Golden Basics GB-01–GB-24; PULSAR Development Manifest |
| UML baseline | OMG UML 2.5.1 |

## 1. Purpose

This document defines the practical modelling standard for an **Activity Diagram** created for a Colony Element. It combines two complementary layers:

1. **UML semantics:** formal Activity Diagram concepts and notation, including actions, control flow, object flow, decisions, concurrency, partitions, and termination.
2. **Colony semantics:** the diagram models the behaviour of the Use Case represented by an Element and supports progressive discovery, validation, and traceability of that Element's requirements and Work Products.

Colony specializes how the diagram is created, reviewed, and considered complete. It does not redefine UML notation or establish a parallel source of Colony rules.

## 2. Normative definition

An **Activity Diagram** is a UML behavioural diagram that represents the executable or logically specified flow of work within an Activity. It shows how control and, where relevant, data move between actions, decisions, synchronization points, and other activity nodes to achieve an explicitly stated outcome.

In Colony, an Activity Diagram is the behavioural model of a Use Case within its Element. It makes the operational behaviour explicit: trigger and preconditions, participating responsibilities, ordered and alternative actions, required information, consumed or produced objects, business decisions, exceptional or unsuccessful outcomes, and completion conditions.

It is not merely a flowchart, screen-navigation map, task list, or substitute for the Use Case description. It is a structured behavioural Work Product that must remain consistent with the Use Case and other applicable Work Products of the same Element.

## 3. Position in the Colony Element

An Element represents a Use Case and the related information required to understand, elaborate, implement, test, and maintain its functionality. The Activity Diagram is one of its central behavioural Work Products.

During Elaboration, it is developed alongside applicable Colony Work Products, which may include:

- Object Actions;
- Required Information;
- Required Objects and their relevant Classes;
- Produced Objects and their relevant Classes;
- Actors and Actor-related information;
- Inputs and Outputs;
- Include and Extend relationships;
- Decision Points and Decision Matrices;
- Condition Tables and other applicable constraints.

These are not mandatory symbols or boxes in every diagram. Their applicability and creation are determined by the Use Case and the relevant Table_1 rules. The diagram shows their behavioural relationships where relevant; their detailed definitions remain in their own Work Products.

### 3.1 Responsibilities of the diagram

The Activity Diagram must:

1. describe the Use Case behaviour coherently from its trigger to its relevant outcomes;
2. expose missing, ambiguous, contradictory, or unverified behaviour;
3. identify where information or objects are required, transformed, created, consumed, or returned;
4. make business decisions and alternative paths explicit;
5. show responsibilities where responsibility allocation matters;
6. provide traceable links to applicable Colony Work Products and inquiries;
7. provide a sufficiently precise behavioural basis for subsequent design, implementation, and testing.

### 3.2 Relationship to Table_1

The database table pulsar.table_1 is the authoritative source for Colony rule tuples, their relationships, and permitted methodological transitions.

This standard does not prescribe a hard-coded Table_1 row number, event, reaction, action, backlog destination, or state transition. The applicable rule must be resolved from the actual Table_1 definition and current project evidence.

The maintained Colony record-type inventory identifies Activity Diagram as an SB Work Product. Its creation, ownership, state, and lifecycle must nevertheless follow the exact applicable Table_1 rule and deployed schema. This document does not override them.

## 4. UML modelling elements

Use UML Activity notation consistently. The following elements are the normal modelling vocabulary; use only those needed to express the behaviour.

| UML element | Meaning and usage |
|---|---|
| Initial node | Marks the start of an Activity flow. Use a clear entry point for each independently modelled Activity. |
| Action | A unit of behaviour. Name it with a concise verb phrase, such as Validate Request. |
| Control flow | Shows the possible order of execution. It does not, by itself, carry business data. |
| Object node / object flow | Represents data or an object made available, consumed, or produced by actions. Label it clearly. |
| Input / output pin | Specifies an action's input or output when the data contract needs to be explicit. |
| Decision node | Selects an outgoing path according to guard conditions. |
| Merge node | Brings alternative paths together without implying synchronization. |
| Fork node | Splits one incoming flow into concurrent flows. Use only for genuinely independent concurrent behaviour. |
| Join node | Synchronizes concurrent flows. Define the synchronization expectation. |
| Activity final node | Terminates the entire Activity, including its remaining flows. |
| Flow final node | Terminates only the flow that reaches it; other concurrent flows may continue. |
| Activity partition (swimlane) | Assigns responsibility for actions to an Actor, role, system, or organizational boundary. |
| Call behaviour action | Invokes another Activity or behaviour. The called behaviour needs a defined contract and traceable identity. |
| Exception handler | Represents a defined exceptional path where exception handling is relevant. |

### 4.1 Control flow versus object flow

Control flow and object flow are different relationships and must not be used interchangeably.

- **Control flow:** what behaviour can happen next?
- **Object flow:** what information or object is passed between behaviours?

A sequence of actions does not prove that required data is available. If an action depends on information, represent the dependency through an object flow, pin, or explicit reference to a data contract where material.

### 4.2 Decisions and guards

Outgoing decision edges must have guard conditions in square brackets, for example:

- [request is valid]
- [required information is missing]
- [approval is granted]
- [otherwise]

Guards must be based on defined business conditions or explicitly identified unresolved requirements. Do not invent a default path when conditions are incomplete. Make mutual exclusivity clear where required. If the choice must be exhaustive, include an explicit [else] or [otherwise] path.

A **Decision Point** and its **Decision Matrix** are separate Colony Work Products when required by applicable rules. A UML decision node is a diagram element; it is not automatically equivalent to a separately managed Colony Decision Point record or Decision Matrix.

### 4.3 Concurrency

Use fork and join nodes only when business behaviour permits independent concurrent execution and the synchronization rule is known. Do not represent ordinary sequential steps as parallel merely to shorten a diagram.

When concurrency is present, document relevant synchronization, shared-data, failure, and completion implications. If these cannot be established, model the behaviour sequentially or record the uncertainty as an inquiry.

### 4.4 Partitions and responsibility

Partitions identify who or what is responsible for an action. Depending on the Use Case, they may represent a human Actor or business role, the system under development, an external system or service, or a defined organizational responsibility.

A partition is not a permission grant and does not itself define authorization. Security and access rules must be specified and governed separately.

## 5. Required modelling content

Every Activity Diagram must provide enough information to understand the behaviour without relying on undocumented assumptions.

### 5.1 Identification and context

The diagram or its controlled metadata must identify:

- the PULSAR project;
- the parent Colony Element and Use Case;
- the Activity Diagram Work Product identity;
- the diagram version or revision;
- its current review/completion state;
- the author or responsible owner, where recorded by the project workflow;
- related Work Products and source requirements.

### 5.2 Behavioural contract

The accompanying description or linked Use Case definition must state:

- **Purpose:** the business outcome supported by the Activity.
- **Trigger:** the event or request that initiates the behaviour.
- **Preconditions:** facts that must hold before the Activity starts.
- **Inputs:** information and objects required.
- **Main flow:** the normal path through the behaviour.
- **Alternative flows:** valid variations and decision outcomes.
- **Exception and failure flows:** relevant unsuccessful or exceptional outcomes and their handling, where known.
- **Outputs:** information, objects, notifications, or other results produced.
- **Postconditions:** facts that must hold after each defined terminal outcome.
- **Business constraints:** applicable policies, validations, limits, and condition rules.

Do not duplicate detailed definitions maintained in authoritative Work Products. Link to them and keep the diagram consistent with them.

### 5.3 Action and object naming

Name actions with an imperative verb phrase describing an observable unit of behaviour. Prefer Verify Customer Identity over Customer, and Persist Order over Database.

An action must be sufficiently cohesive to have a clear responsibility and outcome. Decompose it into a called Activity or a more detailed diagram when its internal behaviour becomes too complex to review, test, or trace at the current level.

Use established domain terms and exact names of referenced Colony objects, information items, and Classes where they exist. Identify a type or meaning when a label alone is ambiguous. Do not use a generic label such as Data when the actual information item is known, and do not create a new domain object merely to make a diagram look complete.

## 6. Colony elaboration and saturation

The Activity Diagram is progressively refined during Elaboration of its Element. It is not expected to be complete in its first draft.

Examining the behaviour may reveal missing information or dependencies and generate additional Colony inquiries and Work Products. Depending on applicable Table_1 rules, these may include Object Actions, information requirements, required or produced objects, Actors, Classes, Inputs, Outputs, Include/Extend relationships, Decision Points, Decision Matrices, and Condition Tables.

The refinement cycle is:

**Model behaviour → inspect actions and flows → identify missing or uncertain facts → derive applicable inquiries → resolve and record them → update related Work Products → refine the diagram → evaluate again.**

### 6.1 Saturation

In Colony, the Element reaches the Elaboration saturation point when the Activity Diagram has been reviewed and its refinement no longer generates additional applicable Inquiries under the authoritative Colony rules.

Saturation is a methodological completion condition, not a visual property. A diagram is not saturated merely because it looks finished, contains no visible TODO marker, or has been informally approved.

Before declaring saturation, the team must have evidence that:

1. the represented behaviour is coherent with the parent Use Case;
2. relevant actions, decisions, inputs, outputs, and outcomes have been examined;
3. applicable related Work Products and their relationships have been identified;
4. generated inquiries have been resolved, explicitly recorded as unresolved, or handled according to the applicable Colony rule;
5. no further applicable Inquiry is produced by the current evidence and rule evaluation;
6. the diagram and related Work Products are mutually consistent.

Unknown or conflicting information must remain visible. It must not be treated as satisfied merely to reach completion.

When applicable Colony completion conditions are met, the Activity Diagram may be marked Completed, the corresponding Use Case may reach Done, and the Element may become eligible for Construction. These are Colony lifecycle outcomes governed by applicable rules and verified project state; they are not automatic side effects of drawing or saving a diagram.

## 7. Modelling and quality rules

The following rules are mandatory for Colony Activity Diagrams:

1. **One behavioural subject:** make the parent Use Case and Activity scope explicit.
2. **Traceable origin:** link the diagram to its Element, source requirements, and applicable Colony Work Products.
3. **Explicit flow:** every control-flow branch must have a clear meaning; every material data dependency must be represented or referenced.
4. **Defined decisions:** use meaningful guards and show relevant alternative outcomes.
5. **No invented behaviour:** record assumptions, unknowns, and conflicts as such; derive inquiries where applicable.
6. **Consistent terminology:** reuse domain names and Work Product identities; do not create competing names for the same concept.
7. **Responsibility clarity:** use partitions when they clarify who performs an action; do not confuse partitions with authorization.
8. **Correct synchronization:** use fork/join only for genuine concurrency and define synchronization expectations.
9. **Meaningful termination:** distinguish Activity final from Flow final and show actual business outcomes.
10. **Appropriate decomposition:** keep each diagram readable and at one coherent level of abstraction; reference subordinate Activities instead of creating an unreadable diagram.
11. **Cross-artifact consistency:** keep the diagram aligned with the Use Case, Object Actions, information and object definitions, Decision Matrix, Condition Table, and other applicable Work Products.
12. **Evidence-based completion:** completion and saturation must be supported by review and Colony rule evaluation, not diagram appearance alone.

## 8. Review checklist

A reviewer should answer **Yes**, **No**, or **Unknown** for each applicable item. Unknown is not a pass.

| Review question | Acceptance expectation |
|---|---|
| Is the parent Use Case and Activity scope unambiguous? | Yes |
| Are the trigger, preconditions, and terminal outcomes defined? | Yes |
| Does each action describe meaningful behaviour? | Yes |
| Are control flows and object flows used correctly? | Yes |
| Are material decisions and guards understandable? | Yes |
| Are required inputs and produced outputs traceable? | Yes |
| Are responsibilities clear where they matter? | Yes |
| Are exceptional and unsuccessful outcomes addressed or explicitly unresolved? | Yes |
| Are concurrency and synchronization represented correctly, if present? | Yes |
| Are related Colony Work Products and inquiries linked? | Yes |
| Are unresolved facts and conflicts visible? | Yes |
| Has the diagram been checked against applicable Table_1 rules? | Yes |
| Is the claimed completion/saturation state supported by evidence? | Yes |

A No or Unknown answer must result in correction, a recorded limitation, or an applicable inquiry. It must not be silently accepted as completion.

## 9. Practical example (illustrative only)

Consider a Use Case that processes a business request:

1. An external Actor submits a request.
2. The system captures the request and its required information.
3. The system validates the supplied information.
4. A decision node selects a path:
   - [information is complete] — continue with assessment;
   - [information is incomplete] — request missing information and wait for the applicable response;
   - [request is invalid] — record and return the defined rejection outcome.
5. The system assesses the request and performs the authorized business action.
6. The system records the resulting business object and communicates the outcome.
7. The Activity reaches the appropriate final outcome.

This example illustrates UML flow concepts only. It does not define a universal Colony transition, prescribe a Table_1 row, or imply that the same paths apply to every Use Case. The actual diagram must be derived from its business requirements, Element context, project evidence, and applicable Table_1 rules.

## 10. PULSAR documentation and implementation boundary

This document defines the modelling standard. It does not assert that a graphical Activity Diagram editor, automatic diagram validation, code generation, or an automated saturation evaluator is currently implemented.

Any PULSAR implementation of these capabilities must:

- preserve the UML meaning of the selected notation;
- store the diagram and traceability metadata without creating a competing Colony rule source;
- resolve Colony applicability from pulsar.table_1 and verified project records;
- distinguish diagram syntax validation from business-model completeness and Colony saturation;
- preserve developer review and explicit decisions required by the workflow;
- report unsupported or unresolved semantics rather than silently guessing.

## 11. Glossary

| Term | Definition |
|---|---|
| Activity | UML behaviour whose execution is represented by Activity nodes and flows. |
| Activity Diagram | UML diagram representing the structure and flow of an Activity. |
| Action | A unit of executable behaviour within an Activity. |
| Control flow | A relationship determining the possible next execution step. |
| Object flow | A relationship passing data or objects between activity nodes. |
| Decision node | A node selecting an outgoing path based on guards. |
| Partition (swimlane) | A grouping indicating responsibility for Activity nodes. |
| Element | Colony's structured development unit centred on a Use Case and its related Work Products. |
| Work Product | A managed output or record produced during the Colony development lifecycle. |
| Inquiry | A Colony question or need for further information or work, evaluated under applicable methodology rules. |
| Table_1 | The authoritative stored source of Colony rule tuples and permitted methodological transitions. |
| Saturation | The Colony Elaboration condition in which Activity Diagram refinement generates no further applicable Inquiries. |

## 12. References

1. Object Management Group (OMG), **OMG Unified Modeling Language (OMG UML), Version 2.5.1**, December 2017. https://www.omg.org/spec/UML/2.5.1
2. *Colony: A New Agile Hybrid Methodology for Software Development Inspired by Jellyfish Systems* (2023), the original Colony methodology and Table 1. Historical source repository: https://github.com/HamidColahi/PULSAR-COLONY (archived; historical reference only).
3. PULSAR, [Colony Methodology: Analysis and Implementation Master Plan](./COLONY-METHODOLOGY-IMPLEMENTATION-MASTER-PLAN.md).
4. PULSAR, [Colony Table 1 State Matrix and Development Guidance Engine](../04-IMPLEMENTATION/COLONY-TABLE1-STATE-MATRIX-AND-GUIDANCE-ENGINE.md).
5. PULSAR, [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md) and [PULSAR Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md).
