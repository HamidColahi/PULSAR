# Colony Scoring Lifecycle Integration

- Document ID: PULSAR-IMPL-COLONY-SCORE-001
- Version: 1.1
- Date: 2026-12-02
- Status: SQL implementation authored; database verification pending

## 1. Purpose

This document records how Colony contribution scoring is integrated with PULSAR's metadata-driven PB/SB data operations. The authoritative score model and SQL implementation remain in PULSAR-COLONY.

## 2. Architectural decision

PULSAR's generic component data API performs INSERT and UPDATE operations and commits the database transaction. A scoring callback executed after that commit would not be atomic with the originating record operation.

Therefore, score lifecycle enforcement is implemented through PostgreSQL functions and triggers in the Colony database layer. The generic PULSAR CRUD engine does not contain PB/SB-specific scoring conditions.

## 3. Record score metadata

The Product Backlog and Sprint Backlog records store:

- c_pb_score / c_sb_score: current record score snapshots.
- c_pb_score_definition_id / c_sb_score_definition_id: exact versioned score definition applied to the record.

The definition reference prevents later score-definition revisions from silently changing the historical score of an existing record.

## 4. Transactional behavior

### PB creation

- The PB record's exact Table_1 mapping is resolved from backlog, inquiry, event, and reaction.
- Only Table_1 Insert or (Create) actions are accepted as creation rules.
- The active score definition is stored with the PB record.
- If the record already has an owner, its initial contribution is posted to the ledger in the same transaction.

### PB ownership claim

- A transition from NULL c_pb_owner_id to a developer UUID is treated as the first ownership claim.
- The PB base score is credited to that owner.
- Existing eligible child SB Insert records are also credited to the PB owner.
- Ownership release or reassignment is blocked until a controlled reversal/transfer workflow is implemented.

### SB creation

- The SB record is resolved against its exact Table_1 Insert rule.
- Its score and score-definition version are stored.
- The parent PB aggregate is recomputed as the PB base score plus child SB score snapshots.
- If the PB has an owner, the SB contribution is posted to that PB owner. If it is unowned, attribution is deferred until the PB is claimed.

### Ledger

- The ledger is append-only.
- Idempotency keys prevent duplicate posting.
- PB/SB snapshots, parent aggregate updates, and ledger inserts share the originating database transaction.
- Developer contribution totals are calculated from owner-attributed ledger entries, not from c_pb_score or c_sb_score alone.

## 5. Update transitions

The current SQL lifecycle integration scores record creation and first PB ownership claim. It does not award scores for Table_1 Update transitions. Design, testing, construction, transition, and maintenance completion scoring requires a separate evaluator based on authoritative state transitions and completion evidence.

## 6. SQL deployment order

The authoritative scripts are maintained in PULSAR-COLONY/SQL:

1. pulsar.t_cln_product_backlog.sql
2. pulsar.t_cln_sprint_backlog.sql
3. pulsar.t_cln_score_definition.sql
4. pulsar.t_cln_score_ledger.sql
5. pulsar.t_cln_score_dictionary.sql (bilingual titles for the two new scoring tables)
6. pulsar.fn_cln_score_lifecycle.sql
7. pulsar.fn_cln_score_lifecycle_newfunc.sql (NewFunc registration and bilingual function titles)
8. pulsar.t_cln_score_ledger_table1_bootstrap.sql

Review the Table_1 mapping verification and unresolved-record report before relying on historical totals.

## 7. Verification boundary

The SQL scripts have been committed to the PULSAR-COLONY feature branch but have not yet been executed against the target database. Trigger installation, all 50 Table_1 mappings, PB aggregate consistency, ownership claim, SB creation, rollback behavior, and idempotent reruns remain to be verified in a controlled database.

## 8. Source provenance

- Authoritative repository: https://github.com/HamidColahi/PULSAR-COLONY
- Source branch: feature/colony-score-system
- Source scoring model: 02-ARCHITECTURE/03-COLONY-SCORING/001-COLONY-SCORING-MODEL-EN.md, Version 1.3
- Source lifecycle SQL: SQL/pulsar.fn_cln_score_lifecycle.sql
- Source NewFunc registration: SQL/pulsar.fn_cln_score_lifecycle_newfunc.sql
- Source scoring table dictionary: SQL/pulsar.t_cln_score_dictionary.sql
- Source historical bootstrap: SQL/pulsar.t_cln_score_ledger_table1_bootstrap.sql
- Source branch commit at this documentation update: 7d2350b5d088c378ccf73c324a90e3b0d3b12ca8

This PULSAR document is a curated implementation snapshot. PULSAR-COLONY remains authoritative for the score model and source SQL.
