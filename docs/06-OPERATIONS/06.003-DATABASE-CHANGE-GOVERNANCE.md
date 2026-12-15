# PULSAR Database Change Governance

**Document ID:** PULSAR-DB-001  
**Status:** Engineering governance guidance.

## 1. Purpose
This document defines minimum review and operational controls for database changes in PULSAR. It complements feature-specific SQL scripts and the PULSAR Development Manifest; it does not replace explicit prerequisites.

## 2. Source of truth
- Reviewed SQL files in the PULSAR repository are the maintained source for database changes.
- The target database is the deployed state, not the documentation source.
- Do not maintain an independent manual SQL variant outside the repository as the authoritative implementation.
- Feature-specific SQL may depend on earlier schema, metadata, or permission migrations. Filename order alone is not a valid deployment plan.

## 3. Before writing a change
Identify affected schemas, tables, columns, functions, triggers, indexes, constraints, metadata, existing data, dependencies, execution order, rerun safety, transaction/locking implications, recovery approach, and application versions that depend on the change.

Prefer additive, scoped, and reversible changes. Destructive changes require explicit data-preservation and recovery planning.

## 4. Script requirements
A database change should:
- have a clear purpose and prerequisite section;
- identify whether it may be safely rerun;
- avoid silently overwriting user-maintained metadata;
- preserve existing records and history unless removal is explicitly required;
- use deterministic keys and constraints where appropriate;
- include meaningful English COMMENT ON statements for database objects where required by PULSAR governance;
- record required audit context for audited operations;
- distinguish schema changes from data backfills and seed data.

Do not label a script idempotent unless repeated execution has been designed and verified to be safe.

## 5. Deployment procedure
1. Confirm repository, branch, commit, and target database.
2. Inspect the complete SQL script and all prerequisites.
3. Take or verify an appropriate database backup/recovery point according to the environment's operational policy.
4. Apply only the required scripts in the documented order.
5. Capture the actual command, execution result, and warnings.
6. Verify resulting objects, constraints, indexes, metadata rows, and data invariants.
7. Run dependent backend tests and application smoke checks.
8. Update English and Persian documentation and deployment notes.

Never execute every file in SQL merely because it is present in the directory.

## 6. Verification
Verify expected object definitions, foreign keys, unique indexes, defaults, nullability, backfilled values, duplicates, preserved data/history, application compatibility, and documented rerun behavior.

For permission changes, include negative tests for missing, expired, inactive, and wrong-scope grants. For functions, verify exact signature, function comment, registry metadata, translations, and lifecycle state.

## 7. Audit and operational safety
Audited migration scripts may require session context such as pulsar.log_user and pulsar.log_ip; use the values and setup procedure specified by the script. Do not invent a system actor or bypass audit requirements. Never include credentials in SQL files, command history, logs, or commits.

## References
- PostgreSQL Data Definition: https://www.postgresql.org/docs/current/ddl.html
- PostgreSQL Transactions: https://www.postgresql.org/docs/current/tutorial-transactions.html
- PostgreSQL Backup and Restore: https://www.postgresql.org/docs/current/backup.html
- NIST SP 800-218: https://csrc.nist.gov/pubs/sp/800/218/final
