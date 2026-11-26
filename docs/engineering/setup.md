---
title: Development Environment Setup
description: Prerequisites, local configuration, dependency installation, database initialization, application startup, and testing for WhiteLotus AI.
---

# :material-tools: Development Environment Setup

This guide explains how to prepare, start, and verify a local development environment for **WhiteLotus AI**. It covers the frontend, Python services, supporting infrastructure, database migrations, and quality checks.

!!! info "Use the checked-out repository as the source of truth"

    Commands and service names can differ between branches. Before running a command, check the current branch's `README` files, `pyproject.toml` files, Makefiles, environment templates, and Compose configuration. This guide identifies repository patterns already observed, but does not replace verification against your checkout.

## 1. Setup overview

A typical local development environment includes the following layers:

| Layer | Components | Purpose |
|---|---|---|
| User interface | Next.js, TypeScript, Tailwind CSS | Web application and chat workspace |
| API and application services | REST API, chat, session, user, RAG, integrations | Requests, orchestration, identity, retrieval, and provider access |
| Infrastructure | PostgreSQL with pgvector, Redis, RabbitMQ | Persistent data, caching/rate limiting, and messaging |
| Model runtime | OpenRouter by default; OpenAI and Ollama are also supported by Chat settings | Model inference selected through environment configuration |
| External providers | OAuth-enabled integrations, if being tested | Authorized access to connected services |

```mermaid
%%{init: {
  "flowchart": {
    "htmlLabels": true,
    "nodeSpacing": 50,
    "rankSpacing": 65,
    "useMaxWidth": true
  },
  "themeVariables": {
    "fontSize": "18px",
    "lineColor": "#9CA3AF"
  }
}}%%

flowchart TB
    Dev["Developer"]
    FE["Next.js\n Frontend"]
    API["REST API\n Gateway<br/>FastAPI :8000"]

    subgraph Application["Application Services"]
        direction TB
        CHAT["Chat\n and\n Orchestration<br/>FastAPI :8001"]
        SESSION["Session\n Worker<br/>RabbitMQ"]
        USER["User\n Worker<br/>RabbitMQ"]
        RAG["RAG\n Worker<br/>RabbitMQ"]
        INT["Integrations\n Service<br/>FastAPI :8006"]
    end

    subgraph Infrastructure["Supporting Infrastructure"]
        direction TB
        REDIS[("Redis")]
        PG[("PostgreSQL\n +\n pgvector")]
        MQ[("RabbitMQ")]
    end

    MODEL["Configured\n Model<br/>Runtime"]
    PROVIDER["External\n Providers"]

    %% Main request flow
    Dev --> FE
    FE -->|"HTTP API\n requests"| API

    API --> CHAT
    API --> MQ
    CHAT --> MQ
    INT --> MQ
    MQ --> SESSION
    MQ --> USER
    MQ --> RAG

    %% Infrastructure dependencies
    SESSION --> PG
    USER --> PG
    RAG -.->|"Vector storage\n dependency"| PG

    API -->|"Rate limiting / cache"| REDIS
    CHAT <--> MQ

    %% External dependencies
    INT <--> PROVIDER
    INT ~~~ MODEL
    CHAT --> MODEL
    MODEL ~~~ PROVIDER

    %% Pastel fills and category-specific outlines.

    classDef frontend fill:#E8F0FE,stroke:#2563EB,stroke-width:1.5px,color:#23345B
    classDef gateway fill:#E0E7FF,stroke:#6366F1,stroke-width:1.5px,color:#312E81
    classDef application fill:#EDE9FE,stroke:#7C3AED,stroke-width:1.5px,color:#3B267A
    classDef messaging fill:#FFF2CC,stroke:#D97706,stroke-width:1.5px,color:#7C3E00
    classDef infrastructure fill:#DDF5E5,stroke:#059669,stroke-width:1.5px,color:#16452B
    classDef model fill:#FCE7F3,stroke:#DB2777,stroke-width:1.5px,color:#831843
    classDef external fill:#F1F5F9,stroke:#64748B,stroke-width:1.5px,color:#334155

    class Dev,FE frontend
    class API gateway
    class CHAT,SESSION,USER,RAG,INT application
    class MQ messaging
    class PG,REDIS infrastructure
    class MODEL model
    class PROVIDER external

    %% Transparent containers preserve the active theme background.

    style Application fill:transparent,stroke:#7C3AED,stroke-width:1.5px,color:inherit
    style Infrastructure fill:transparent,stroke:#059669,stroke-width:1.5px,color:inherit

    %% Neutral connectors remain legible across themes.

    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

!!! warning "Do not start with production credentials"

    Use a local or dedicated development database, development OAuth applications, and test accounts. Never run migrations or tests against production or a shared environment without explicit authorization.

## 2. Prerequisites

Install the tools required for the components you intend to run.

| Dependency | Requirement | Purpose |
|---|---|---|
| Git | Installed and configured | Source control |
| Python | 3.12 or newer, subject to service configuration | Python backend services |
| `uv` | Compatible with the repository configuration | Python environment and dependency management |
| Node.js | Node.js `24` (`frontend/.nvmrc`; Docker uses `node:24-alpine`) | Frontend tooling |
| npm | Installed with Node.js | Frontend dependencies and scripts |
| Docker | Installed and running | Containerized dependencies and services |
| Docker Compose | Compose v2 recommended | Local infrastructure orchestration |
| PostgreSQL + pgvector | Version and configuration defined by the repository | Relational and vector storage |
| Redis | As configured by the repository | Cache and rate limiting |
| RabbitMQ | Required only where enabled | Messaging |
| Provider credentials | Only for integrations under test | External application access |
| Model runtime | Only for the selected model configuration | Inference, if enabled |

The repository pins the Node.js major version as `24`. Use a compatible Node.js 24 installation; the Docker image uses `node:24-alpine`. The npm patch version is provided by the selected Node.js distribution and is not separately pinned in `.nvmrc`.

### :material-check-all: Verify the toolchain

Run the commands for the tools you plan to use:

```bash
git --version
python3 --version
uv --version
node --version
npm --version
docker --version
docker compose version
```

Confirm that the Python interpreter selected by `uv` is compatible with the target service. A globally installed Python version does not necessarily mean every project environment uses that interpreter.

## 3. Obtain the source code

Clone the repository URL and branch approved by the project maintainers.

```bash
git clone https://gitlab.com/sunilkunkekar/whitelotus_ai.git
cd whitelotus_ai
```

If `dev-master` is the intended development branch, check it out explicitly:

```bash
git fetch origin
git switch dev-master
git pull --ff-only
```

Verify the checkout before changing files or installing dependencies:

```bash
git status
git branch --show-current
git log -1 --oneline
```

Inspect the repository structure and locate common setup files:

```bash
ls -la
find . -maxdepth 3 \
  \( -name Makefile -o -name pyproject.toml -o -name package.json \
     -o -name compose.yaml -o -name docker-compose.yml \) -print
```

!!! tip "Confirm the branch first"

    Do not assume that service directories, startup commands, environment variables, or Compose service names are identical across branches. Follow the files in the branch you actually checked out.

## 4. Configure environment variables

### 4.1 Find the environment templates

The repository audit identified `.env.example` and `.env.compose` files. Locate the current templates before creating local configuration:

```bash
find . -maxdepth 3 \
  \( -name ".env.example" -o -name ".env.compose" \) -print
```

Use the template intended for the runtime you are starting. Do not copy one root-level file into every service directory unless the repository explicitly documents that approach.

If the root `.env.example` is confirmed as the correct template for your local setup, create a local copy:

```bash
cp .env.example .env
```

Only run this command after confirming that the file exists and is intended for this environment. If a service uses its own environment template, follow that service's instructions instead.

### 4.2 Review required settings

Identify the exact variable names and required values from the current configuration templates and the code that reads them.

| Configuration area | Verify |
|---|---|
| Database | Connection URL, database name, credentials, and host/container port |
| Redis | Endpoint, authentication if enabled, and cache settings |
| RabbitMQ | Endpoint, credentials, virtual host, and required queues or exchanges |
| Service URLs | Internal service addresses and externally exposed URLs |
| Authentication | JWT signing and verification settings, plus internal service authentication |
| Integrations | OAuth client IDs/secrets, redirect URIs, scopes, consent, and token storage |
| RAG | Database connection, embedding model, vector dimensions, and retrieval parameters |
| Model runtime | Enabled runtime, model identifier, endpoint, and inference settings |
| Frontend | API base URL and frontend-specific environment variables |

This guide intentionally avoids prescribing unverified environment variable names. Required settings must be confirmed against the active branch.

### 4.3 Protect secrets

- Never commit `.env` files containing credentials, access tokens, refresh tokens, or private keys.
- Do not copy production credentials into a local development environment.
- Prefer dedicated development OAuth applications and test accounts.
- Confirm that local environment files are excluded by `.gitignore`.
- Review tracked configuration files before publishing or sharing the repository.
- If a secret is exposed in source control, rotate or revoke it. Removing the file in a later commit does not invalidate an already exposed credential.

!!! danger "Credential exposure"

    Treat OAuth client secrets, refresh tokens, JWT signing keys, and internal service authentication values as sensitive. Redact them from logs, screenshots, issue reports, and support messages.

## 5. Set up Python services

WhiteLotus AI uses Python for backend services. The repository's service configuration and Makefiles should determine the correct dependency and startup commands.

### 5.1 Install dependencies

Move into the Python service you intend to work on and inspect its project files:

```bash
cd chat
ls -la
cat pyproject.toml
cat Makefile
```

The service Makefiles use the following dependency-install command:

```bash
uv sync --all-extras
```

Run this command from the directory whose `pyproject.toml` defines the intended project. Repeat the process for each required service, using its actual directory name and configuration.

Do not assume one service's virtual environment or dependencies cover every other service.

### 5.2 Verify the environment

```bash
uv run python --version
```

Use `uv run` for project commands when supported by the service configuration. It runs commands in the environment managed for that project.

### 5.3 Inspect service commands

Before starting or testing a service, review its Makefile:

```bash
cat Makefile
```

The HTTP application services expose Uvicorn entry points: REST API (`8000`), Chat (`8001`), and Integrations (`8006`). Session, User, and RAG are RabbitMQ workers in their current `package.app.main` entry points. The Makefiles in those worker directories still contain `uvicorn package.app.main:app` `run` targets, which do not match the current worker entry points. Do not use those worker Makefile `run` targets as verified startup instructions.

The container startup scripts use `python -m package.app.main` for Session, User, and RAG; Session and User run their Alembic migrations before starting. Their supported container startup path is defined by their `config/run.sh` and Dockerfiles.

For the HTTP services, inspect each service's Makefile or Docker startup script before running Uvicorn. The per-service `test` Makefile targets run `uv run coverage run -m pytest ${module}`, produce a coverage report, and then run `uvx ruff check`; confirm test selection and external dependencies before execution.

## 6. Set up the frontend

The frontend uses Next.js, TypeScript, and Tailwind CSS.

### 6.1 Install dependencies

Navigate to the frontend directory identified by the current repository:

```bash
cd frontend
npm ci
```

The repository includes `frontend/package-lock.json`; use `npm ci` to install the lockfile-defined dependency tree.

### 6.2 Start the development server

The frontend's documented npm scripts include `dev`, `build`, `start`, and `lint`.

```bash
npm run dev
```

The frontend is documented on port `3000` by default. Confirm the actual URL and port from the startup output and frontend configuration.

### 6.3 Verify the frontend

```bash
npm run lint
npm run build
```

A successful build confirms that the production bundle can be generated; it does not prove that login, API connectivity, streaming, or external integrations work end to end.

## 7. Start supporting infrastructure

The documented development architecture uses PostgreSQL with pgvector, Redis, and RabbitMQ. Inspect the active Compose configuration before starting containers.

```bash
docker compose config --services
docker compose config
```

The second command can print resolved configuration and interpolated values. Review its output locally and do not share it if it contains secrets.

Start infrastructure using the service names actually returned by `docker compose config --services`. For example, **only if** the names are `postgres`, `redis`, and `rabbitmq`:

```bash
docker compose up -d postgres redis rabbitmq
```

Check container status:

```bash
docker compose ps
```

Inspect logs when startup fails. Replace the example service names with the names in your Compose configuration:

```bash
docker compose logs --tail=100 postgres
docker compose logs --tail=100 redis
docker compose logs --tail=100 rabbitmq
```

### 7.1 Verify PostgreSQL and pgvector

The documented development configuration uses PostgreSQL with pgvector. The database host port has previously been documented as `5433`, but container-to-container connections may use a different port.

Confirm the actual port mapping and connection URL in the active Compose and environment configuration.

Before running migrations, verify that:

- The intended PostgreSQL instance is running.
- The target database exists or can be initialized using the documented procedure.
- The configured credentials work.
- Required extensions, including pgvector where applicable, are available.
- The connection URL points to the intended local development database.

### 7.2 Verify Redis and RabbitMQ

Confirm that each service is reachable using the configured endpoint and credentials. A running container alone does not prove that application-level connections, authentication, queue declarations, or message consumption work correctly.

## 8. Initialize database migrations

The repository contains migration scripts for the user and session services:

- `user/config/migrate.sh`
- `session/config/migrate.sh`

Inspect the scripts and migration configuration before executing them:

```bash
sed -n '1,220p' user/config/migrate.sh
sed -n '1,220p' session/config/migrate.sh
```

Check the relevant service's Alembic configuration and migration files to identify the supported initialization command. The User and Session migration scripts invoke Alembic with their service configuration at `/opt/app/alembic.ini` inside the image. Their Makefile migration targets use `uv run alembic -c ./package/alembic.ini upgrade head`. Do not omit the `-c` configuration argument when running the repository target locally.

Run it from the appropriate service directory, with the intended development database configured.

!!! warning "Migration safety"

    Do not execute migrations against production or a shared database without explicit authorization. Confirm the target connection string before running a migration, and determine whether each service has a separate database or schema.

After migration, inspect the service logs and verify the database state. Do not assume that running the user service's migrations also initializes the session service's schema, or vice versa.

## 9. Start the application services

The following host mappings are declared in the development Compose file. A declared mapping is not proof that an HTTP listener is running; the Session, RAG, and User processes currently start RabbitMQ consumers.

| Service | Documented port | Responsibility |
|---|---:|---|
| REST API gateway | `8000` | API entry point |
| Chat service | `8001` | Conversation processing and orchestration |
| Session worker | `8002` mapped by Compose | RabbitMQ consumer; no HTTP server in current entry point |
| RAG worker | `8004` mapped by Compose | RabbitMQ consumer; no HTTP server in current entry point |
| User worker | `8005` mapped by Compose | RabbitMQ consumer; no HTTP server in current entry point |
| Integrations service | `8006` | External application integrations |

### 9.1 Start a service directly

Use the service's Makefile or README to identify its development command:

```bash
cat Makefile
```

The REST API, Chat, and Integrations services expose FastAPI applications and have Uvicorn-based Makefile targets. Session, User, and RAG are workers whose current module entry points start RabbitMQ listeners, not ASGI applications. Their Makefile `run` targets still use `uvicorn ...:app`; that mismatch must be resolved before those targets are treated as usable. For workers, follow the container `config/run.sh` script after confirming required infrastructure and environment variables.

### 9.2 Start services with Compose

If the active Compose configuration defines the backend services, list the available services first:

```bash
docker compose config --services
```

Then start the required services using their actual Compose names. Start infrastructure dependencies before application services. Unless Compose explicitly manages the frontend, start it separately using its npm development script.

### 9.3 Verify startup

For each required service, confirm that:

- The process or container remains running.
- The expected host and port are reported.
- Required environment variables are present.
- Database, cache, and messaging connections succeed where applicable.
- Startup logs contain no unresolved configuration, dependency, or authentication errors.

Do not assume a health-check URL exists. Use a health endpoint only if it is defined in the service's routes or documented configuration.

## 10. Run tests and quality checks

Run checks from the relevant service directory and prefer its Makefile targets when available.

### 10.1 Python tests

The repository's documented test pattern includes:

```bash
uv run coverage run -m pytest
uv run coverage report
```

Confirm the exact Makefile target, test discovery settings, and coverage arguments before using these commands in each service.

### 10.2 Python linting

The repository uses Ruff for Python linting:

```bash
uvx ruff check .
```

Run it from the intended service directory so it checks the correct project. If the repository pins Ruff or exposes a Makefile target, follow that configuration instead.

### 10.3 Frontend checks

```bash
npm run lint
npm run build
```

Use the scripts declared in the frontend's `package.json`; do not assume a script exists if it is absent from the checked-out branch.

### 10.4 Test safely

Before running tests, confirm that:

- The environment points to a local or dedicated test database.
- Tests cannot accidentally modify production data.
- Test credentials are separate from real user credentials.
- Integration tests use authorized test accounts or mocked provider responses.
- Tests do not send real messages or modify external resources.
- Migration and cleanup procedures are safe for the selected test environment.

A passing unit-test suite does not establish that all integrations, streaming paths, or deployment configurations work end to end.

## 11. Troubleshooting

| Symptom | Checks |
|---|---|
| Python version error | Confirm Python 3.12 or newer is installed where required, and verify which interpreter `uv` selects. |
| Dependency installation fails | Review `pyproject.toml`, lockfiles, Python version constraints, and package installation logs. |
| Frontend dependency error | Check Node.js, `package.json`, the lockfile, and npm output. |
| Port already in use | Identify the process or container using the port and compare it with the configured bindings. |
| Database connection fails | Verify container state, host port mapping, credentials, database name, and connection URL. |
| Migration fails | Inspect the migration script, Alembic configuration, database permissions, and current schema revision. |
| Redis connection fails | Verify the configured endpoint, credentials, and container status. |
| RabbitMQ connection fails | Verify the endpoint, credentials, virtual host, and required messaging configuration. |
| OAuth or provider request fails | Verify development credentials, redirect URI, scopes, consent, and token configuration. |
| Model request fails | Verify the configured runtime is enabled and reachable and the selected model is available. |
| Application starts but requests fail | Inspect gateway and downstream logs, service URLs, authentication, and network configuration. |
| Tests affect unexpected data | Stop testing immediately; verify the environment and database target before continuing. |

When reporting a setup issue, include:

1. The exact command executed.
2. The complete error message, with secrets removed.
3. Relevant service logs.
4. Python, Node.js, npm, Docker, and dependency versions.
5. Relevant non-secret configuration details.
6. Reproduction steps and the result after applying a fix.

## 12. Completion checklist

Use this checklist to decide whether the environment is ready for development.

- [ ] Required tools are installed and use supported versions.
- [ ] Python dependencies install for each service in scope.
- [ ] Frontend dependencies install and the development server starts.
- [ ] Required infrastructure services are available.
- [ ] Database migrations complete for the intended services.
- [ ] Required backend services start with valid configuration.
- [ ] The frontend can reach the configured API gateway.
- [ ] Applicable lint, build, and test checks complete successfully.
- [ ] Required integration and model-runtime checks pass in the intended test environment.
- [ ] No production credentials or unintended production endpoints are in use.

Record optional components that were not started and integration paths that were not tested. Do not mark an untested component as verified.

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">System Architecture</strong>
    <p class="wl-doc-card__description">
      Explore service boundaries, component responsibilities, communication patterns, and the overall WhiteLotusAI architecture.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore architecture <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">Database Architecture</strong>
    <p class="wl-doc-card__description">
      Review database schemas, vector storage, persistence mechanisms, and migration management.
    </p>
    <a class="wl-doc-card__link" href="../architecture/database.md">
      Review database design <span aria-hidden="true">→</span>
    </a>
  </div>

    <div class="wl-doc-card">
      <span class="wl-doc-card__icon" aria-hidden="true">⤳</span>
      <strong class="wl-doc-card__title">Integration Configuration</strong>
      <p class="wl-doc-card__description">
        Understand provider configuration, OAuth authorization flows, credential management, and integration requirements.
      </p>
      <a class="wl-doc-card__link" href="../integrations/overview.md">
        Explore integrations <span aria-hidden="true">→</span>
      </a>
    </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▣</span>
    <strong class="wl-doc-card__title">Container Deployment</strong>
    <p class="wl-doc-card__description">
      Understand container definitions, Compose configuration, runtime dependencies, environment templates, and deployment procedures.
    </p>
    <a class="wl-doc-card__link" href="../deployment/docker.md">
      Explore Docker deployment <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

---

*Document maintenance:* When setup commands or service boundaries change, update this guide in the same change set as the corresponding code or configuration.
