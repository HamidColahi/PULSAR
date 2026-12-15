# PULSAR Documentation Manager

**Status:** Implemented in the feature branch; local runtime and deployment verification pending.  
**Scope:** Browse, preview, edit, save, and compare Markdown files under the approved repository roots: `docs/` and `product-campaign/`.  
**Branch:** `feature/colony-deterministic-guidance`

## 1. Purpose

Provide an authenticated in-application interface for maintaining PULSAR's canonical technical documentation without introducing a second documentation store.

The `PULSAR` repository is the sole active source for platform implementation, technical documentation, and product campaign material. The Documentation Manager reads and writes existing files directly under the explicitly approved `docs/` and `product-campaign/` roots; it does not copy their contents into a database. The campaign folder is a first-class, long-lived workspace alongside technical documentation.

The former `PULSAR-COLONY` repository is archived and is not updated. Colony and Golden Basics material required for ongoing PULSAR work belongs in `PULSAR/docs/`.

## 2. User experience

### Documentation Explorer

- Displays one collapsible repository tree with two top-level roots: `docs/` and `product-campaign/`.
- Expands and collapses directories independently; search reveals matching files and their parent folders.
- Searches document names and relative paths.
- Opens Markdown documents in the application.
- Opens supported PDF, DOCX, and image reference assets in a separate browser tab.

### Markdown Viewer and Editor

- Renders headings, lists, tables, links, images, and fenced code blocks.
- Uses a sanitized HTML preview; raw Markdown remains the editable source.
- Provides side-by-side Markdown source and live preview while editing.
- Tracks unsaved changes and asks before discarding them during navigation.
- Supports Save and the standard Ctrl/Cmd+S shortcut.
- Uses the shared PULSAR translation mechanism for the interface.
- Provides a Back to PULSAR control that returns to the Dashboard; the existing unsaved-change navigation guard remains active.

### Git history

- Displays recent Git commits affecting the selected Markdown file.
- Compares a selected committed revision with the current working-tree version.
- Displays whether the current file is clean or modified.

Saving writes to the PULSAR repository working tree only. It does **not** create a Git commit or push to the remote repository. The existing PULSAR Git workflow remains responsible for review, commit, pull, and push. The manager does not read from or write to the archived PULSAR-COLONY repository.

## 3. Authorization

Two system-scoped permissions are registered by `SQL/documentation_manager.sql`:

| Permission | Capability |
|---|---|
| `DOCUMENTATION.VIEW` | Browse, read, and compare documentation |
| `DOCUMENTATION.EDIT` | Save existing Markdown files |

An editor implicitly receives read access through the API. The frontend hides the global Documentation entry point unless the user has either permission. Backend authorization is enforced independently on every endpoint.

Grant the permissions through the existing Permission Manager after applying the SQL migration.

## 4. API contract

All routes are under `/documentation` and require authenticated access.

| Method | Route | Purpose |
|---|---|---|
| GET | `/tree` | Return the documentation directory tree |
| GET | `/file?path=...` | Read a Markdown file and its SHA-256 concurrency token |
| PUT | `/file` | Save an existing Markdown file with optimistic concurrency |
| GET | `/asset?path=...` | Serve an approved image or publication asset |
| GET | `/history?path=...` | Return recent Git history for one Markdown file |
| GET | `/diff?path=...&commit=...` | Compare the working tree with a selected Git revision |

### Save contract

The client sends:

- A path relative to `docs/`.
- The complete UTF-8 Markdown content.
- The SHA-256 hash returned when the file was read.

If the file changed after it was opened, the API returns HTTP 409 instead of overwriting the newer content. Writes use a temporary file followed by an atomic replacement.

## 5. File-system and content safety

- The two allowed roots are fixed by the backend: `docs/` and `product-campaign/`; clients cannot choose an arbitrary filesystem root.
- Each request must include one approved root prefix; paths cannot cross between roots.
- Paths must remain inside the repository `docs/` directory.
- Absolute paths, traversal segments, backslash paths, and symbolic links are rejected.
- Only existing `.md` files inside the two approved roots can be edited. File creation, deletion, and rename are intentionally outside the initial scope.
- Markdown files are limited to 1.5 MB.
- Reference assets are limited to approved image/PDF/DOCX extensions and 20 MB.
- Raw HTML is disabled in Markdown parsing; rendered HTML is sanitized in the browser with DOMPurify.
- Local image previews and PDF/DOCX links are fetched through the authenticated API; the browser never receives an unauthenticated filesystem URL.
- Git commands use argument arrays without a shell; commit identifiers are validated before comparison.
- A per-process save lock and SHA-256 comparison reduce the risk of concurrent overwrites.

## 6. Implementation trace

| Layer | Responsibility | Source |
|---|---|---|
| Permission catalog | View and edit grants | `SQL/documentation_manager.sql` |
| API package | Allowlisted-root path validation, authorization, read/write, asset serving, Git history/diff | `backend/documentation/routes.py` |
| Application registration | Register Documentation API | `backend/main.py` |
| Global entry point | Permission-controlled toolbar icon | `frontend/src/components/top_controls.vue` |
| Navigation | Authenticated Documentation route | `frontend/src/router/index.js` |
| User interface | Explorer, Markdown viewer/editor, live preview, history | `frontend/src/pages/documentation_manager_page.vue` |
| Rendering dependencies | Markdown parsing and HTML sanitization | `frontend/package.json` (`marked`, `dompurify`) |
| Security tests | Path traversal, symlink, file type, and tree behavior | `backend/tests/test_documentation_security.py` |

## 7. Deployment and setup

Apply the permission and translation migration in the **same PostgreSQL session** as the authenticated deployment audit context. For example, open an interactive session:

```bash
psql -v ON_ERROR_STOP=1 -d <database_name>
```

Then execute these statements in that session:

```sql
SELECT set_config('pulsar.log_user', '<ACTIVE_USER_UUID>', FALSE);
SELECT set_config('pulsar.log_ip', '<DEPLOYMENT_CLIENT_IP>', FALSE);
```

Finally, run the migration from the same `psql` session:

```sql
\i SQL/documentation_manager.sql
```

The bilingual Back to PULSAR label is included in `SQL/documentation_manager.sql`. On an existing deployment, reapply this idempotent migration in the required audit context to load the new translation rows.

Install frontend dependencies from `frontend/`:

```bash
yarn install
yarn build
```

The backend runtime must have the PULSAR repository checkout, the `docs/` directory, and the Git executable available at the derived repository root. Git history is reported as unavailable when Git metadata or the executable is not present; basic file browsing and editing still require the docs directory to be mounted and writable by the backend process.

## 8. Verification

Automated security tests are included. Run from `backend/`:

```bash
./venv/bin/python -m pytest tests/test_documentation_security.py -q
```

Run the frontend production build from `frontend/`:

```bash
yarn build
```

**Evidence boundary:** Source files, permission migration, translations, and test definitions have been committed to the feature branch. The SQL migration, automated tests, frontend build, permission grants, and end-to-end file save have not yet been executed by the user for this implementation. Do not mark the feature verified until those checks pass.

## 9. Initial scope boundaries

- Markdown is the canonical editable format in both `docs/` and `product-campaign/`.
- PDF, DOCX, and image files are reference assets; they are not edited in the manager.
- The tree exposes only the two explicitly allowlisted roots; other repository folders remain inaccessible.
- The manager edits existing Markdown files only; it does not create, rename, or delete files.
- Save does not commit or push Git changes.
- Git history and diff use repository-relative paths and require the backend runtime to have access to the repository's Git metadata.

## 10. Engineering governance

This implementation applies the PULSAR adaptations of:

- GB-04 Operationality and GB-05 Separation.
- GB-06 Traceability, GB-07 Test Early, and GB-08 Evidence First.
- GB-10 No Duplication and GB-11 Single Source.
- GB-13 Preserve State, GB-15 Controlled Evolution, and GB-18 Explicitness.
- GB-20 Document Reality and GB-23 Technical Documentation in English.

The implementation and verification state must remain aligned with the [PULSAR Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md) and [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md).
