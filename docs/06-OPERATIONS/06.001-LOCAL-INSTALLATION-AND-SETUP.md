# PULSAR Local Installation and Setup

**Document ID:** PULSAR-OPS-001  
**Version:** 1.0  
**Date:** 2026-12-03  
**Status:** Local development procedure  
**Target:** macOS/Linux development environment  
**Repository:** [HamidColahi/PULSAR](https://github.com/HamidColahi/PULSAR)

## 1. Scope

This guide describes how to prepare a local development environment for the current PULSAR repository structure. It covers the frontend, backend, environment configuration, and connection to an already provisioned PostgreSQL database.

It does not claim to provide a complete production deployment procedure or an automated database bootstrap. Database schema provisioning must be handled using reviewed SQL scripts and the project's database governance process.

## 2. Prerequisites

Install and verify:

- Git.
- Python 3.10 or a compatible version supported by the backend dependency set.
- Node.js and npm compatible with the installed Vite version.
- PostgreSQL, with a reachable database containing the required PULSAR schema and metadata.
- A terminal and code editor.

Known development baseline observed for this project includes Python 3.10.x, PostgreSQL 14.x, Node.js 24.x, npm 11.x, and Vite 6.x. These are environment observations, not a formal compatibility matrix.

Check the installed tools:

```bash
git --version
python3 --version
node --version
npm --version
psql --version
```

## 3. Clone the repository

```bash
git clone https://github.com/HamidColahi/PULSAR.git
cd PULSAR
git checkout feature/colony-deterministic-guidance
git pull --ff-only origin feature/colony-deterministic-guidance
```

If the repository is already cloned, use the project's [Git Workflow](../GIT-WORKFLOW.md) rather than creating another working copy.

## 4. Prepare the backend

The backend application is under `backend/`. The repository's full pinned backend dependency set is maintained in `backend/requirements_pulsar.txt`. The root `requirements.txt` is the repository-level entry point and includes that backend manifest.

Create a virtual environment:

```bash
cd backend
python3 -m venv venv
```

Activate it:

```bash
source venv/bin/activate
```

Upgrade pip and install dependencies:

```bash
python -m pip install --upgrade pip
python -m pip install -r requirements_pulsar.txt
```

The multipart parser dependency is required by Starlette/FastAPI when a request uses `multipart/form-data`. It is pinned in the backend dependency manifest as `python-multipart==0.0.32`. The import module is named `multipart`, but the distribution to install is `python-multipart`.

Verify the active interpreter and multipart package:

```bash
python -c "import sys, multipart; print(sys.executable); print(multipart.__file__)"
python -m pip show python-multipart
```

Always install packages through the same Python interpreter that starts Uvicorn. Avoid relying on a globally installed package or a different Conda environment.

## 5. Configure the backend environment

The backend settings are read by Pydantic Settings from a `.env` file in the backend process working directory.

Create the local file:

```bash
cp .env.example .env
```

Edit `backend/.env` and provide real values for:

- `DATABASE_URL`
- `SECRET_KEY`
- `APP_DEBUG`

Example shape:

```dotenv
DATABASE_URL=postgresql+asyncpg://pulsar_user:CHANGE_ME@localhost:5432/pulsar_db
SECRET_KEY=REPLACE_WITH_A_LONG_RANDOM_SECRET
APP_DEBUG=true
```

Generate a suitable development secret with:

```bash
openssl rand -hex 32
```

Do not commit `.env`, real credentials, production secrets, or database passwords. The repository's `.gitignore` excludes environment files while allowing `.env.example`.

The application loads CORS origins from `backend/shared_config/cors_origins.json`. The current development file allows:

- `http://localhost:5173`
- `http://127.0.0.1:5173`

If the frontend uses a different origin, update this JSON list deliberately. Do not use wildcard origins with credentials in a production configuration.

## 6. PostgreSQL preparation

Before starting the backend:

1. Ensure the PostgreSQL server is running and reachable.
2. Create or obtain the development database and application database role through the approved database administration process.
3. Confirm that the configured database user can connect and access the required schemas and objects.
4. Confirm that the PULSAR metadata and application tables required by the current application version are installed.
5. Review the SQL scripts in the repository's `SQL/` directory and apply only the scripts required for the target database state.

The repository currently contains incremental and feature-specific SQL files rather than a verified single bootstrap script. Do not run all SQL files in filename order. Some scripts may depend on earlier schema objects, existing metadata, or a particular application version.

A basic connectivity check can be performed with the configured connection string using the PostgreSQL client or a short SQLAlchemy connection test. Do not print or share the password while troubleshooting.

## 7. Start the backend

Run from the `backend/` directory with the backend virtual environment:

```bash
./venv/bin/python -m uvicorn main:app --reload
```

Expected local backend URL:

- API root: `http://127.0.0.1:8000/`
- OpenAPI UI: `http://127.0.0.1:8000/docs`

The API root should return a small JSON health response. Successful process startup alone does not prove that every database-backed feature is operational; inspect startup logs for database or dynamic-route registration errors.

## 8. Prepare and start the frontend

Open a second terminal:

```bash
cd /path/to/PULSAR/frontend
npm install
npm run dev
```

Vite normally serves the development application at:

- `http://localhost:5173/`

The frontend development server and backend API must both be running. The backend CORS configuration must allow the frontend's exact origin.

The repository currently defines frontend dependencies in `frontend/package.json`. No frontend lockfile is present in the reviewed branch. Consequently, npm may resolve newer versions permitted by the declared semver ranges. For reproducible team installs, a reviewed lockfile should be introduced as a separate dependency-governance change.

## 9. Recommended startup order

1. Start PostgreSQL.
2. Verify database connectivity and schema readiness.
3. Start the backend from `backend/` using its virtual environment.
4. Confirm the backend health endpoint and startup logs.
5. Start the frontend from `frontend/`.
6. Sign in with an authorized development account.
7. Open a known page and verify its page runtime, component configuration, and data access.

## 10. Stop services

Stop each foreground development process with `Ctrl+C`. Deactivate the backend virtual environment when finished:

```bash
deactivate
```

## 11. Common setup failures

| Symptom | Likely area | First checks |
|---|---|---|
| Backend cannot import a package | Python environment | Confirm `sys.executable`; install using that interpreter and the backend manifest. |
| `Invalid multipart request` | Multipart parser dependency | Verify `python-multipart` is installed in the exact backend virtual environment; restart Uvicorn. |
| Database connection refused | PostgreSQL/network | Check server status, host, port, database name, and firewall. |
| Authentication/configuration validation fails at startup | Backend environment | Check `DATABASE_URL`, `SECRET_KEY`, and the working directory containing `.env`. |
| CORS error in browser | CORS configuration | Match the browser origin exactly in `backend/shared_config/cors_origins.json`; restart backend. |
| Dynamic page has no components | Database metadata | Check page key and `pulsar.dynamic_components` configuration. |
| Page access denied | User access metadata | Check authenticated user and page access records. |
| Backend starts but dynamic routes are missing | Startup metadata registration | Inspect database connectivity, metadata rows, and startup logs. |

## 12. Reproducibility and safety

- Use the pinned backend dependency manifest.
- Use the same virtual environment for package installation, tests, and Uvicorn.
- Keep secrets out of Git.
- Do not apply unreviewed SQL to a shared or production database.
- Record the branch, database migration/script, commands, and test evidence for material changes.
- Follow GB-08, GB-09, GB-13, GB-16, GB-17, and GB-18 from [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md).
