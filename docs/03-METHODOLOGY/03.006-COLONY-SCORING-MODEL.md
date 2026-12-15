<!-- Curated source copy. Original: HamidColahi/PULSAR-COLONY/02-ARCHITECTURE/03-COLONY-SCORING/001-COLONY-SCORING-MODEL-EN.md | Source branch: feature/colony-score-system | Source commit: 5f9ffab4f8b287bf10db7d298086ab964b8ddda4. This document preserves the scoring model; PULSAR-specific implementation status is maintained in ../04-IMPLEMENTATION/COLONY-SCORING-LIFECYCLE.md. -->

# Colony Scoring Model

- Document ID: COL-ARCH-SCORE-001
- Version: 1.3
- Date: 2026-12-02
- Status: Initial implementation model

## 1. Purpose

Colony scoring records contribution associated with backlog ownership and development work products. A Product Backlog (PB) item starts with a base score of 1.00. Its owner receives contribution credit when ownership is claimed and subsequent development activities are recorded.

## 2. Core concepts

- **Score Definition:** Versioned provisional base score for a stable item type and backlog scope.
- **Record Score:** Score snapshot stored on an individual PB or SB record.
- **Score Ledger:** Append-only history of score transactions, including source, owner, reason, and score delta.
- **PB Aggregate Score:** Cumulative contribution score associated with a PB item.
- **Owner Contribution:** Sum of ledger entries attributed to a developer.

The PB and SB score columns are operational snapshots/caches. The ledger is the auditable source for score changes.

## 3. Initial rules

1. A newly created PB record receives the provisional base score defined for its exact Table_1 creation rule.
2. The initial PB score is attributed to the developer when ownership is claimed, not while the PB item is still in the shared unowned queue.
3. An SB item receives its base score from the active score definition resolved through its exact Table_1 creation rule.
4. When an SB item earns contribution for its PB owner, a ledger transaction records the related PB, SB item, score definition, owner snapshot, and an idempotency key.
5. Score changes are additive ledger entries. Corrections use explicit reversal/adjustment entries; historical ledger rows are not overwritten.
6. Changing a score definition affects newly scored records only. Existing record scores are not silently recalculated.

## 4. Table_1 record-type coverage

The inventory below contains 41 distinct target record-label/backlog pairs from Table_1 rows 1–50. Context-specific Actor and Class variants are resolved separately by the score-code mapping. Event, Inquiry, and Reaction are rule dimensions, not additional target record types.

| Backlog | Table_1 target record | Score code | Initial score |
|---|---|---|---:|
| PB | (Product Backlog) | PB_ITEM | 1 |
| PB | Primary Usecase | PRIMARY_USECASE | 1 |
| SB | Usecase Definition | USECASE_DEFINITION | 2 |
| SB | Usecase | USECASE | 2 |
| SB | Sprint Backlog | SPRINT_BACKLOG | 1 |
| SB | Activity Diagram | ACTIVITY_DIAGRAM | 2 |
| SB | Object Action | OBJECT_ACTION | 2 |
| SB | Required information | REQUIRED_INFORMATION | 1 |
| PB | Actor | ACTOR_REQUIREMENTS / ACTOR_PRODUCTS | 1 |
| PB/SB | Actor Introduction | ACTOR_INTRODUCTION | 1 |
| SB | Input Report | INPUT_REPORT | 1 |
| SB | Required object | REQUIRED_OBJECT | 2 |
| PB | Class | CLASS_REQUIRED_OBJECT / CLASS_PRODUCED_OBJECT | 2 |
| SB | Class Diagram | CLASS_DIAGRAM | 2 |
| SB | Produced Object | PRODUCED_OBJECT | 2 |
| SB | Object Action Diagram | OBJECT_ACTION_DIAGRAM | 2 |
| SB | Output | OUTPUT | 1 |
| PB | Usecase | USECASE | 2 |
| SB | Include | INCLUDE | 1 |
| SB | Extend | EXTEND | 1 |
| SB | Decision point | DECISION_POINT | 2 |
| SB | Decision Matrix | DECISION_MATRIX | 2 |
| SB | Condition Table | CONDITION_TABLE | 3 |
| SB | Condition Table Report | CONDITION_TABLE_REPORT | 1 |
| PB | Usecase Diagram | USECASE_DIAGRAM | 2 |
| PB | Implementation Report | IMPLEMENTATION_REPORT | 5 |
| PB | Interaction Objects Test Report | INTERACTION_OBJECTS_TEST_REPORT | 3 |
| PB | Integration Test Report | INTEGRATION_TEST_REPORT | 4 |
| PB | Acknowledgment Test Report | ACKNOWLEDGMENT_TEST_REPORT | 2 |
| PB | User Guide | USER_GUIDE | 2 |
| PB | Demo Report | DEMO_REPORT | 3 |
| PB | Block Report | BLOCK_REPORT | 3 |
| PB | Interface Testing Report | INTERFACE_TESTING_REPORT | 3 |
| PB | Parallel Operation Test Report | PARALLEL_OPERATION_TEST_REPORT | 4 |
| PB | Transition Report | TRANSITION_REPORT | 4 |
| PB | Failed Report | FAILED_REPORT | 1 |
| PB | Periodic Maintenance Report | PERIODIC_MAINTENANCE_REPORT | 2 |
| PB | Calendar Sprint Review Report | CALENDAR_SPRINT_REVIEW_REPORT | 2 |
| PB | Emergency Maintenance Report | EMERGENCY_MAINTENANCE_REPORT | 5 |

Usecase and Actor Introduction use BOTH scope because Table_1 places them in both PB and SB. Actor and Class have context-specific score codes selected from their exact Inquiry value.

The values are initial engineering judgments based on relative complexity, verification effort, and operational risk. They are provisional and are not calibrated productivity metrics. EVENT, REQUEST, and INVITATION are auxiliary rule categories, not target record types in the Table_1 pbi_sbi column.

## 5. Transactional lifecycle integration

SQL/pulsar.fn_cln_score_lifecycle.sql installs database functions and triggers. SQL/pulsar.fn_cln_score_lifecycle_newfunc.sql applies the NewFunc registration contract to all five lifecycle functions by capturing their installed definitions with pg_get_functiondef and registering their bilingual titles. Database-level integration is intentional: PULSAR uses metadata-driven CRUD, and score posting must remain in the same transaction as the originating PB/SB write regardless of which application path performs it.

- New PB and SB records are resolved against the exact Table_1 key: backlog, inquiry, event, and reaction.
- Only Table_1 Insert and (Create) rules are accepted for record creation. Update-only rows are not treated as new records.
- PB/SB store c_pb_score_definition_id and c_sb_score_definition_id so each record retains the exact score-definition version applied to it.
- A PB owner receives the PB base score when ownership is first claimed. Existing eligible SB Insert records are credited to that owner at claim time.
- A new SB record updates its parent PB aggregate and, if the PB already has an owner, posts its score to that owner.
- If the PB is unowned, SB score snapshots are retained and attributed when the PB is claimed.
- Ownership transfer or release is rejected until a dedicated reversal/transfer workflow exists.
- Ledger writes, score snapshots, and PB aggregate updates occur in the same database transaction.

## 6. Historical bootstrap

SQL/pulsar.t_cln_score_ledger_table1_bootstrap.sql initializes existing records through exact Table_1 mappings, persists score-definition version references, rebuilds PB aggregates, and posts historical contributions as SCORE_ADJUSTMENT.

- It scores only Insert and (Create) record-creation rules.
- It does not attribute unowned PB/SB records to a developer until PB ownership is claimed.
- It skips unmatched records and Update-only transitions, which are reported for later completion scoring.
- Stable idempotency keys prevent duplicate historical posting on reruns.

## 7. Update-transition scoring boundary

The current lifecycle integration scores record creation and first PB ownership claim. It does not award a second score for Table_1 Update transitions such as design, testing, construction, transition, or maintenance work products. Those require a separate completion evaluator based on authoritative state transitions and completion evidence; a descriptive field update alone is not sufficient evidence.

## 8. AI evolution

AI may later analyze observed work products and propose a new score-definition version. Proposals must include rationale and evidence and require explicit approval. AI must not rewrite historical ledger entries or silently change existing record scores.

## 9. Remaining implementation boundaries

- Ownership transfer/release is not implemented.
- Update-transition/completion scoring is not implemented.
- Developer contribution reporting API is not implemented.
- AI score optimization remains proposal-only and requires explicit approval.
- c_pb_estimate and c_sb_estimate remain effort estimates and are not interchangeable with contribution scores.

## 10. Execution order

1. SQL/pulsar.t_cln_product_backlog.sql
2. SQL/pulsar.t_cln_sprint_backlog.sql
3. SQL/pulsar.t_cln_score_definition.sql
4. SQL/pulsar.t_cln_score_ledger.sql
5. SQL/pulsar.t_cln_score_dictionary.sql (bilingual titles for the two new scoring tables)
6. SQL/pulsar.fn_cln_score_lifecycle.sql
7. SQL/pulsar.fn_cln_score_lifecycle_newfunc.sql (function catalog registration and EN/FA function titles)
8. SQL/pulsar.t_cln_score_ledger_table1_bootstrap.sql

The lifecycle and bootstrap scripts have not yet been executed against the target database. Validate them in a controlled environment before production use.
