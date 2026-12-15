# PULSAR Configuration and Dependencies

**Document ID:** PULSAR-OPS-002  
**Version:** 1.0  
**Date:** 2026-12-03  
**Status:** Source-reviewed configuration reference

## 1. Dependency manifest ownership

The repository has two Python requirements entry points:

- `backend/requirements_pulsar.txt`: authoritative, pinned backend dependency list.
- `requirements.txt`: repository-level installation entry point that includes the backend manifest.

Install from the backend directory with:

```bash
python -m pip install -r requirements_pulsar.txt
```

Or from the repository root with:

```bash
python -m pip install -r requirements.txt
```

Do not maintain a second independent copy of the backend dependency list. Update the backend manifest first and keep the root entry point as an include.

### 1.1 Important backend packages

| Package | Purpose |
|---|---|
| FastAPI | HTTP API framework. |
| Uvicorn | ASGI application server. |
| SQLAlchemy | Database ORM and async database access. |
| asyncpg | Asynchronous PostgreSQL driver. |
| Pydantic / pydantic-settings | Request validation and environment-based settings. |
| python-multipart | Multipart form and file-upload parsing used by Starlette/FastAPI. |
| python-jose | JWT-related functionality. |
| passlib / bcrypt | Password hashing support. |
| psycopg / psycopg2-binary | PostgreSQL driver integrations used by relevant project code/tools. |
| pglast | PostgreSQL SQL parsing support. |
| pypdf | PDF processing support. |
| psutil | Process/system information support. |

The pinned versions are defined in `backend/requirements_pulsar.txt`; this table is a purpose-oriented summary, not a second version catalog.

### 1.2 Multipart dependency

The backend must include:

```text
python-multipart==0.0.32
```

Starlette uses this package to parse `multipart/form-data` requests. Without it, `request.form()` raises an assertion indicating that the multipart library is required. The import path is `multipart`, while the pip distribution name is `python-multipart`.

Verify the package in the active backend interpreter:

```bash
./venv/bin/python -m pip show python-multipart
./venv/bin/python -c "import sys, multipart; print(sys.executable); print(multipart.__file__)"
```

After installing or changing backend dependencies, restart the backend process.

## 2. Frontend dependencies

Frontend dependencies are declared in `frontend/package.json`.

| Package | Purpose |
|---|---|
| vue | UI framework. |
| vue-router | Client-side routing. |
| pinia | Shared state management. |
| axios | HTTP client. |
| @vueuse/core | Reusable Vue composables/utilities. |
| vite | Development server and build tool. |
| @vitejs/plugin-vue | Vue integration for Vite. |
| tailwindcss | Utility-first CSS framework. |
| postcss / autoprefixer | CSS processing. |
| uuid | UUID generation. |

Commands:

```bash
cd frontend
npm install
npm run dev
npm run build
```

The reviewed branch does not contain a frontend package lockfile. The declared semver ranges therefore do not fully freeze the resolved dependency tree. A lockfile should be added and maintained as a dedicated reproducibility improvement.

## 3. Backend environment variables

The backend configuration is defined in `backend/core/config.py` using Pydantic Settings. The settings model reads a `.env` file relative to the backend process working directory.

| Variable | Required | Default | Description |
|---|---:|---|---|
| `DATABASE_URL` | Yes | None | SQLAlchemy async PostgreSQL connection URL. |
| `SECRET_KEY` | Yes | None | Secret used by authentication/token functionality. |
| `APP_DEBUG` | No | `false` | Enables SQLAlchemy engine echo when true. |
| `ALGORITHM` | No | `HS256` | JWT algorithm setting. |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | No | `30` | Access token lifetime in minutes. |

Example:

```dotenv
DATABASE_URL=postgresql+asyncpg://pulsar_user:CHANGE_ME@localhost:5432/pulsar_db
SECRET_KEY=REPLACE_WITH_A_LONG_RANDOM_SECRET
APP_DEBUG=true
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30
```

Use a unique, high-entropy secret. Never commit actual credentials or reuse a production secret in development.

## 4. Database URL

The async SQLAlchemy engine is created in `backend/core/database.py`. A typical URL is:

```text
postgresql+asyncpg://USERNAME:PASSWORD@HOST:PORT/DATABASE
```

The database name, username, password, host, and port must match the provisioned environment. URL-encode special characters in credentials where required by SQLAlchemy URL parsing.

The backend uses a shared asynchronous engine and session factory. Application code should obtain sessions through the shared `get_async_session` dependency rather than creating independent engines.

## 5. CORS configuration

Allowed browser origins are loaded from:

`backend/shared_config/cors_origins.json`

Current development origins:

```json
[
  "http://localhost:5173",
  "http://127.0.0.1:5173"
]
```

The backend enables credentials and allows configured origins, methods, and headers. Add only trusted origins. For production, configure the exact HTTPS frontend origin and review credential, method, and header policies.

## 6. Frontend runtime configuration

The frontend is configured through `frontend/package.json` and `frontend/vite.config.js`. Vite provides the development server and build command. The reviewed Vite configuration defines the `@` alias for `frontend/src`.

No dedicated frontend environment-variable contract was identified in the reviewed configuration. Do not assume that a variable such as `VITE_API_URL` is supported unless the frontend source explicitly reads it.

## 7. Files that must not be committed

The repository `.gitignore` excludes:

- `.env` and other environment files (except `.env.example`).
- Python virtual environments.
- Python cache and compiled files.
- Node `node_modules`.
- Frontend build output.
- Logs, temporary files, local databases, and common IDE artifacts.

Before committing, inspect `git status` and the staged diff. Never commit secrets, local databases, virtual environments, generated output, or unrelated files.

## 8. Dependency change procedure

For a dependency change:

1. Identify the package's runtime or development purpose.
2. Confirm which manifest is authoritative.
3. Update `backend/requirements_pulsar.txt` for backend packages or `frontend/package.json` for frontend packages.
4. Keep `requirements.txt` as the root include; do not duplicate package pins there.
5. Install into the intended environment.
6. Run the relevant tests and frontend build.
7. Update this document only if dependency ownership or operational behavior changes.
8. Record the exact package version and verification evidence.

This process applies GB-02, GB-08, GB-10, GB-11, GB-15, GB-17, GB-18, and GB-20.
