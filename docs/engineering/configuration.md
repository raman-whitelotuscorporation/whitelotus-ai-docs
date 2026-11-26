---
title: Configuration Reference
description: Configuration sources, service endpoints, environment-specific requirements, validation procedures, and secret-management practices for WhiteLotusAI.
---

# :material-file-cog-outline: Configuration Reference

This reference describes the configuration baseline currently observed for WhiteLotusAI. It covers configuration sources, service addresses, environment-specific settings, validation procedures, and security expectations for local development and production deployment.

The goal is to make configuration changes predictable, reviewable, and maintainable without embedding secrets in source code or documentation.

!!! warning "Documentation status — baseline, not a complete inventory"
    This is an initial source-inspected baseline, not an exhaustive environment-variable inventory. Before treating it as authoritative, verify each setting's exact name, default, validation rule, and runtime behavior against the current application and deployment code.

## 1. Configuration principles

WhiteLotusAI configuration should follow these principles:

1. **Separate environments.** Use distinct, explicitly configured values for development and production.
2. **Keep secrets out of source control.** Do not commit passwords, API keys, OAuth client secrets, refresh tokens, signing keys, or encryption keys.
3. **Validate required settings.** Services should fail clearly when required configuration is missing or invalid.
4. **Avoid silent production fallbacks.** Development defaults must not become production configuration accidentally.
5. **Use internal service addresses inside the container network.** Container-to-container calls should use the appropriate service hostname and container port.
6. **Document ownership.** Record which component consumes each setting and why it exists.
7. **Verify behavior, not just declarations.** A variable in a Compose file is not proof that the application reads or uses it as intended.

## 2. Configuration lifecycle

Use the following workflow when investigating or changing a setting. The diagram describes the recommended verification process; it is not a claim that every service implements a single shared configuration loader.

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

flowchart TD
    A["Configuration<br/>source"] --> B["Find<br/>the<br/>declaration"]
    B --> C["Trace<br/>every<br/>consumer"]
    C --> D["Check defaults<br/>and<br/>validation"]
    D --> E{"Build-time<br/>or runtime?"}
    E -->|"Build-time"| F["Rebuild<br/>the affected<br/>image"]
    E -->|"Runtime"| G["Update<br/>environment<br/>and<br/>restart\n as needed"]
    F --> H["Validate\n and\n test"]
    G --> H
    H --> I["Review logs,<br/>health checks,<br/>and<br/>application<br/>behavior"]
    I --> J["Update<br/>this<br/>reference"]

    %% Pastel fills with category-specific colored outlines.

    classDef source fill:#E8F0FE,stroke:#2563EB,stroke-width:1.5px,color:#23345B
    classDef discovery fill:#EDE9FE,stroke:#7C3AED,stroke-width:1.5px,color:#3B267A
    classDef validation fill:#DDF5E5,stroke:#059669,stroke-width:1.5px,color:#16452B
    classDef decision fill:#FFF2CC,stroke:#D97706,stroke-width:1.5px,color:#7C3E00
    classDef action fill:#F1F5F9,stroke:#64748B,stroke-width:1.5px,color:#334155
    classDef maintenance fill:#E0F7FA,stroke:#0891B2,stroke-width:1.5px,color:#164E63

    class A source
    class B,C discovery
    class D,H validation
    class E decision
    class F,G,I action
    class J maintenance

    %% Neutral connectors remain legible across themes.

    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

For each configuration variable, establish:

- Where it is declared and where it is read.
- Which service consumes it.
- Whether it is required or optional.
- Whether a default exists and whether that default is safe in production.
- Whether it is used at build time, runtime, or both.
- Whether the application validates it.
- Whether a change requires an image rebuild, a container restart, or both.

Avoid undocumented duplicate values across multiple configuration files.

## 3. Configuration sources

The inspected repository includes the following configuration sources. Confirm their presence and current contents in the active checkout before making changes.

| Source | Purpose | Handling requirements |
|---|---|---|
| `.env.example` | Example environment configuration | Use representative, non-sensitive placeholders. |
| `.env.compose` | Compose-related configuration | Do not place real credentials in a tracked file. |
| `frontend/.env.local.example` | Frontend environment example | Keep values suitable for local development. |
| `frontend/.env.local` | Local frontend configuration, when present | Keep local-only values out of source control. |
| `docker-compose.yaml` | Local service definitions and environment configuration | Keep defaults development-only. |
| `docker-compose.prod.yaml` | Production-oriented service configuration | Supply deployment-specific settings securely. |
| Application settings modules | Service-specific runtime configuration | Verify names, defaults, parsing, and validation. |
| `zensical.toml` | Documentation-site configuration | Keep documentation-build settings separate from application runtime settings. |

!!! note "A configuration file is not the whole contract"
    A value declared in one file is not necessarily available to every service. Services may use different environment-loading mechanisms, and a setting may be passed to a container without being consumed by the application.

## 4. Configuration by component

### 4.1 Frontend

The frontend is a Next.js application. The inspected API client defines its base URL as follows:

```typescript
const BASE_URL = process.env.NEXT_PUBLIC_API_URL ?? "http://localhost:8000";
```

The frontend constructs API requests under `/api/...`.

| Setting | Observed behavior | Considerations |
|---|---|---|
| `NEXT_PUBLIC_API_URL` | Defines the frontend API base URL when supplied | Verify the final URL for each deployment environment. |
| `http://localhost:8000` | Fallback in the inspected API client | Appropriate only when the browser can reach the API at that address. |

!!! warning "Browser-side `localhost`"
    In a browser, `localhost` refers to the computer running the browser—not the REST API container. A URL that works from inside a container may not be reachable from a user's browser.

For production, configure the frontend to use the intended browser-accessible API origin or the appropriate relative path, based on how the application constructs its requests.

Next.js public environment variables can be embedded in the client bundle during the build. Verify how the Docker build receives `NEXT_PUBLIC_API_URL`; do not assume that changing a container environment variable after the frontend bundle has been built will update that bundle.[^next-public]

[^next-public]: The build-time behavior of this setting must be confirmed against the current frontend Dockerfile and build configuration for the target deployment.

### 4.2 REST API gateway

The REST API is implemented with FastAPI and listens on port `8000` in the inspected configuration.

Observed behavior includes:

- A Redis-backed rate limiter is initialized during application startup.
- CORS origins are derived from `settings.ALLOWED_HOSTS`.
- API documentation endpoints are enabled only in development according to the inspected application entry point.
- The gateway communicates with internal application services through HTTP and RabbitMQ-based service calls.

Confirm the exact required environment variables for Redis, CORS, authentication, database access, and messaging against the REST API settings implementation.

Do not assume that `ALLOWED_HOSTS` has the same meaning as a similarly named setting in another framework. Verify how this project's CORS configuration consumes the value and how it is parsed.

### 4.3 Internal service URLs

The following internal HTTP service URLs were observed in the inspected configuration:

| Service | Observed URL |
|---|---|
| Chat | `http://chat:8001` |
| Session | `http://session:8002` (configured URL; current entry point is a RabbitMQ worker, not an HTTP server) |
| RAG | `http://rag:8004` (configured URL; current entry point is a RabbitMQ worker, not an HTTP server) |
| User | `http://user:8005` (configured URL; current entry point is a RabbitMQ worker, not an HTTP server) |
| Integrations | `http://integrations:8006` |

These are configured internal container-network URLs, not necessarily public endpoints or valid HTTP destinations. Chat configuration references RAG, User, and Integrations service URLs; however, the current RAG, User, and Session entry points are RabbitMQ consumers and do not start HTTP servers. Treat HTTP calls to those worker containers as unresolved until a separate HTTP listener is identified.

!!! danger "Verify that the destination serves HTTP"
    The Session, RAG, and User entry points inspected during the architecture review run RabbitMQ workers rather than conventional HTTP servers. An HTTP URL in configuration does not prove the service exposes a reachable endpoint. Before relying on a call, verify the running process, listening server, and mounted route.

!!! warning "Unresolved health URL"
    REST API settings include `HEALTH_SERVICE_URL` with a default pointing at `health:8003`, but neither inspected Compose file defines a `health` service. Do not treat this as an available service until the deployment supplies one or the setting is removed/redirected.

When changing a service address, review callers, Compose service names, container ports, network configuration, and health checks together.

**Chat model-provider and memory settings** are read by `chat/package/app/settings.py`:

| Variable name | Purpose | Required status |
|---|---|---|
| `LLM_PROVIDER` | Selects the model provider; OpenRouter is the configured default, with OpenAI and Ollama paths supported | Optional; default applies when unset |
| `LLM_API_KEY` | Credential for the selected provider when it requires an API key | Required for providers that require a key; never place the value in documentation |
| `OPENROUTER_BASE_URL` | OpenRouter API base URL | Optional when OpenRouter is selected |
| `OLLAMA_BASE_URL` | Ollama server URL | Optional when Ollama is selected |
| `MODEL_NAME` | Default response model identifier; source default is `qwen/qwen3.5-9b` | Optional; source default applies |
| `AUTO_ROUTER_ENABLED`, `AUTO_ROUTER_MODEL_ALIAS` | Enables the local LiteLLM response Auto Router and names its router alias; it is opt-in | Optional; disabled by default |
| `MODEL_NAME_SIMPLE`, `MODEL_NAME_MEDIUM`, `MODEL_NAME_COMPLEX` | Response-model deployments used by the Auto Router tiers | Optional; each falls back to `MODEL_NAME` |
| `PLANNER_MODEL`, `PLANNER_FALLBACK_MODEL` | Primary model for the model-driven agent loop (source default `openai/gpt-oss-120b`) and one optional fallback tried once after primary failure | Optional; primary source default applies, empty fallback disables fallback |
| `CONTEXT_WINDOW`, `MAX_TOKENS`, `PLANNER_MAX_TOKENS` | Context and generation budget controls | Optional; source defaults apply |
| `PLANNER_REASONING_EFFORT`, `ANSWER_REASONING_MODE`, `OPENROUTER_REASONING_EFFORT` | Reasoning controls for planner and answer-generation requests | Optional; provider/model support determines effective behavior |
| `AGENT_MAX_ITERATIONS`, `MAX_EXECUTION_STEPS`, `MAX_EXECUTION_WALL_SECONDS`, `MAX_PARALLEL_STEPS`, `EXECUTION_STEP_TIMEOUT_SECONDS` | Bounds model/tool iterations, execution steps, wall time, parallelism, and per-step timeout | Optional; source defaults apply |
| `AGENT_MAX_REFORMULATIONS`, `AGENT_MAX_ARGUMENT_RETRIES`, `PROVIDER_MAX_RETRIES`, `PROVIDER_RETRY_BASE_SECONDS`, `PROVIDER_RETRY_MAX_SECONDS`, `PROVIDER_CIRCUIT_FAILURE_THRESHOLD`, `PROVIDER_CIRCUIT_OPEN_SECONDS` | Bounded reformulation, argument correction, provider retries, and circuit-breaker behavior | Optional; source defaults apply |
| `CONFIRMATION_TTL_SECONDS` | Expiry window for pending action approvals | Optional; source default is 900 seconds |
| `RATE_LIMIT_ENABLED`, `RATE_LIMIT_FAIL_CLOSED_WRITES`, `INTEGRATION_READ_RATE_LIMIT`, `PLUGIN_CALL_TIMEOUT` | Chat tool-call rate limiting, Redis failure behavior, read-call cap, and tool timeout | Optional; source defaults apply |
| `MEMORY_TTL`, `LEDGER_MAX_ENTRIES`, `LEDGER_MAX_PAGE_ITEMS`, `LEDGER_MAX_SHOWN_IDS` | Expiry and bounded-size controls for Redis-backed Chat working memory and its tool-result/pagination ledger | Optional; source defaults apply (`MEMORY_TTL` defaults to seven days) |
| `CONVERSATION_SUMMARY_ENABLED`, `CONVERSATION_SUMMARY_MIN_TURNS`, `CONVERSATION_SUMMARY_TIMEOUT_SECONDS`, `CONVERSATION_SUMMARY_MAX_CHARS`, `CONVERSATION_SUMMARY_MAX_MESSAGES` | Controls durable rolling conversation summaries | Optional; source defaults apply |
| `USER_MEMORY_ENABLED_DEFAULT`, `USER_MEMORY_MAX_ACTIVE`, `USER_MEMORY_CONTEXT_MAX_ITEMS`, `USER_MEMORY_CONTEXT_MAX_CHARS` | Defaults and bounds for durable user-memory behavior | Optional; source defaults apply (50 active facts, up to 20 context items, and 1,800 context characters) |

The `MODEL_NAME_*` values configure the response Auto Router tiers only when `AUTO_ROUTER_ENABLED` is true; the dedicated `PLANNER_MODEL` call remains separate from that response router. `CONFIRMATION_TTL_SECONDS` applies to pending-action records and does not itself authorize an operation. Provider credentials, endpoint reachability, selected model availability, reasoning support, and effective runtime values must be verified in the deployment environment.

### 4.4 RabbitMQ

RabbitMQ provides inter-service messaging. The worker settings read the RabbitMQ connection URL through `RABBIT_URL`. The development Compose environment supplies a local connection configuration; do not copy connection strings or development credentials into documentation or production configuration.

The inspected code references the following exchanges:

| Exchange | Observed purpose |
|---|---|
| `wl_user_exchange` | User worker messaging |
| `wl_session_exchange` | Session worker messaging |
| `wl_chat_exchange` | Chat worker messaging |
| `wl_rag_exchange` | RAG worker messaging |
| `wl_integrations_exchange` | Integrations messaging |

The shared communication implementation uses RabbitMQ request/reply messaging, including reply queues and correlation IDs.

| Variable name | Purpose | Required status |
|---|---|---|
| `RABBIT_URL` | RabbitMQ connection URL for workers and message clients | Optional environment override; a reachable broker is required for message-driven services |
| `RABBIT_HOST`, `RABBIT_PORT` | Broker host and port components in Compose configuration | Optional when Compose defaults are accepted |
| `RABBIT_USER`, `RABBIT_PASS`, `RABBIT_VHOST` | Broker authentication and virtual-host selection in Compose configuration | Optional environment overrides; use deployment-managed credentials for production |

The inspected settings define exchanges including `wl_rest_api_exchange`, `wl_user_exchange`, `wl_session_exchange`, `wl_chat_exchange`, `wl_rag_exchange`, and `wl_integrations_exchange`. Verify the active bindings and consumers at runtime; an exchange declaration alone does not establish a running service or consumer.

For production:

- Use dedicated credentials with appropriate permissions.
- Keep credentials out of committed files.
- Confirm publishers and consumers use compatible exchange and queue declarations.
- Test behavior during broker restarts and temporary connection failures.
- Do not expose the management interface publicly without a documented requirement and appropriate access controls.

### 4.5 PostgreSQL and pgvector

The local Compose configuration uses the `pgvector/pgvector:pg16` image. The inspected host mapping is `5433:5432`: the database container listens on port `5432`, while the host exposes it on port `5433`.

Use an address appropriate to the caller:

- A process running on the host can use the configured host mapping.
- A container on the same Compose network should normally use the PostgreSQL service name and container port.

The production Compose configuration references `POSTGRES_USER` and `POSTGRES_PASSWORD`.

The relational model declarations are maintained in `sharedlib/sharedlib/db/models.py`; User and Session maintain separate Alembic histories. RAG initializes the configured pgvector table, extensions, and indexes. The primary variable names include `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_DB`, `PGVECTOR_DSN`, and `PGVECTOR_TABLE`. Required status depends on the component and enabled database path; verify the consuming service settings before deployment.

!!! warning "Database credentials"
    Never use a local development password as a production credential.

### 4.6 Redis

Redis 7 is used by the local Compose configuration. Source call sites show Redis use for the REST API rate limiter, Chat's expiring working-memory state, RAG retrieval caching, Integrations response caching, and short-lived OAuth state/token mappings.

| Variable name | Purpose | Required status |
|---|---|---|
| `REDIS_URL` | Redis connection URL used by application clients | Optional environment override; a reachable Redis instance is required for features that depend on it |
| `REDIS_HOST`, `REDIS_PORT` | Redis host and port in Compose configuration | Optional when Compose defaults are accepted |
| `LIMITER_REDIS_URI` | Redis connection used by the REST API rate limiter | Optional environment override; Redis must be reachable when the limiter is enabled |
| `MEMORY_TTL` | Lifetime of Chat's expiring Redis memory state | Optional; application default applies when unset |

Verify authentication, database index, timeout, reconnection, cache failure behavior, and production persistence requirements against the active environment. Do not assume every service uses Redis for the same purpose merely because Redis is available on the Compose network.

### 4.7 Integrations and OAuth

The Integrations service contains integration, webhook, MCP, and OAuth-related routes. The inspected Gmail client also sends an HTTP request to the User service when persisting a refreshed token.

OAuth configuration may involve provider-specific client identifiers, client secrets, redirect URIs, access tokens, and refresh tokens.

For provider credentials and OAuth flows:

- Keep secrets outside committed configuration.
- Use the redirect URI registered for the correct environment.
- Separate development and production OAuth applications where appropriate.
- Never log authorization codes, access tokens, refresh tokens, or client secrets.
- Confirm token encryption, storage, refresh, and revocation behavior.
- Verify that token-persistence calls reach an actual server and a mounted endpoint.

The inspected User application entry point starts a RabbitMQ listener. The existence of an OAuth-related router in the codebase does not, by itself, prove the User process exposes its HTTP endpoints. The Gmail client still references a User-service HTTP token-persistence path; align that caller with a mounted server or the worker contract before relying on token save/refresh behavior.

The RAG worker also reads `RAG_SIG_REQUIRED` and `INTERNAL_SECRET` to validate HMAC signatures on incoming RabbitMQ messages. `RAG_SIG_REQUIRED` defaults to `false`; in that mode, missing or invalid signatures are logged but the message is accepted. In addition, if `INTERNAL_SECRET` is blank or equals the source placeholder `change-me-internal-secret`, the verifier accepts the message without checking the signature even when `RAG_SIG_REQUIRED=true`. The placeholder string is documented here only to identify the unsafe source default; never use it as a deployed secret.

!!! danger "RAG message-signature enforcement is not enabled by the source defaults"
    Configure a non-placeholder `INTERNAL_SECRET` consistently for the publisher and RAG consumer, set `RAG_SIG_REQUIRED=true`, and verify rejection of missing and invalid signatures in an isolated environment. A setting name or successful RabbitMQ connection does not prove that message authentication is enforced.

| Variable name | Purpose | Required status |
|---|---|---|
| `RAG_SIG_REQUIRED` | Requires valid HMAC signatures on incoming RAG RabbitMQ messages | Optional; defaults to `false` (warn-and-accept) and must be explicitly enabled for enforcement |
| `INTERNAL_SECRET` | Shared secret used to sign and verify internal RabbitMQ message signatures | Must be set to a non-placeholder value for signature verification; never document its value |

### 4.8 Encryption configuration

The inspected User worker invokes `assert_encryption_key()` during startup. This indicates that encryption configuration is important to the User service's initialization.

The User service reads `TOKEN_ENCRYPTION_KEY`; OAuth token fields are stored in encrypted form by the shared model layer. The key must be supplied through the deployment environment and must not be logged or committed. Confirm rotation and recovery procedures before production use.

Production requirements:

- Generate a cryptographically strong key in the format required by the application.
- Store it in an approved secrets-management system.
- Never commit the key or paste it into documentation, issue trackers, or logs.
- Ensure every component that must decrypt stored data uses the correct key.
- Define a controlled rotation and recovery process.
- Understand the impact of key loss before deploying encryption-dependent storage.

Do not replace an existing encryption key casually. Previously encrypted data may become unreadable if the application does not support key rotation or multiple active keys.

## 5. Environment-specific configuration

=== "Local development"

    Local development uses Compose-provided database and broker configuration. Never reproduce connection strings or credential values in documentation. Use dedicated, non-default secrets for deployed environments.

    Before starting the application, verify that:

    - Docker and Docker Compose are available.
    - Required environment variables are defined.
    - Service names and internal ports match the Compose configuration.
    - Required infrastructure services start successfully.
    - The frontend points to an API address reachable by the browser.
    - OAuth callback URLs match the local application configuration.
    - Local secrets and credential files are excluded from Git.

=== "Production"

    Production must use explicitly provisioned values for the deployed environment. The inspected production Compose file references these variables:

    | Variable | Observed purpose |
    |---|---|
    | `POSTGRES_USER` | PostgreSQL user configuration |
    | `POSTGRES_PASSWORD` | PostgreSQL password configuration |
    | `RABBIT_USER` | RabbitMQ user configuration |
    | `RABBIT_PASS` | RabbitMQ password configuration |
    | `ECR_REGISTRY` | Container image registry configuration |
    | `TAG` | Container image tag configuration |

    This list is not exhaustive. Inspect the full production Compose file and relevant application settings to identify all required values.

    Before release:

    - Validate the production Compose configuration.
    - Check that required variables are present.
    - Confirm secrets are injected through the approved deployment mechanism.
    - Verify image tags refer to the intended release.
    - Confirm the frontend API URL is correct for production.
    - Test connectivity and readiness for required dependencies.
    - Confirm TLS and reverse-proxy configuration separately.

## 6. Safe configuration validation

### 6.1 Validate Compose configuration

Run these commands from the repository root. They validate Compose configuration syntax and interpolation; they do not prove application behavior or deployment readiness.

=== "Local Compose"

    ```bash
    docker compose -f docker-compose.yaml config --quiet
    ```

=== "Production-oriented Compose"

    ```bash
    docker compose -f docker-compose.prod.yaml config --quiet
    ```

If a command fails because a required variable is missing, identify the variable in the relevant configuration and supply the intended value through the appropriate environment-specific mechanism.

!!! warning "Rendered configuration can contain secrets"
    Avoid pasting the full rendered Compose configuration into public issue trackers or chat messages. Interpolated output can contain sensitive values.

### 6.2 Inspect environment-variable references

From the repository root, use the following search as a discovery aid:

```bash
rg -n 'os\.getenv|os\.environ|BaseSettings|SettingsConfigDict|load_dotenv|process\.env|env_file|environment:' \
  --glob '*.py' \
  --glob '*.ts' \
  --glob '*.tsx' \
  --glob '*.js' \
  --glob '*.yaml' \
  --glob '*.yml' \
  --glob '*.toml' \
  --glob '!.venv/**' \
  --glob '!node_modules/**'
```

Review the results manually. This search is not a complete inventory: configuration may be loaded indirectly, declared in other formats, or passed through helper functions. Do not share unredacted output if it includes credentials or secret values.

## 7. Secret-management requirements

Treat the following as sensitive configuration:

- LLM provider API keys.
- Database passwords.
- RabbitMQ credentials.
- OAuth client secrets.
- OAuth access and refresh tokens.
- Encryption keys.
- Signing keys and session secrets.
- Any credential used to access an external service.

Required practices:

1. Keep actual secrets out of tracked source files and documentation.
2. Use placeholders in example files.
3. Restrict production secret access to the services and people that need it.
4. Rotate exposed or potentially compromised credentials.
5. Review Git history when a credential has previously been committed.
6. Remove credentials from current tracked files, while recognizing that deletion does not erase Git history.
7. Avoid printing secret values in application logs, shell output, or diagnostic reports.
8. Verify `.gitignore` rules are effective; ignore rules do not remove files that are already tracked.
9. Use a documented process for secret rotation and recovery.

!!! danger "If a credential was committed"
    Removing the file is not sufficient by itself. Revoke or rotate the credential with its issuing provider, then assess repository history, remote branches, clones, logs, and other locations where it may persist.

## 8. Configuration change procedure

Use this process whenever a configuration variable, endpoint, credential, or deployment setting changes:

1. Identify the setting's declaration and every consumer.
2. Determine whether it is a build-time value, runtime value, or both.
3. Update the relevant example and environment-specific configuration.
4. Check that the change does not introduce a secret into source control.
5. Validate Compose and application settings.
6. Rebuild affected images if build-time configuration changed.
7. Restart or redeploy affected services as required.
8. Test the relevant application flow.
9. Review logs and health checks for startup or connection errors.
10. Update this document if the configuration contract changed.

Avoid changing several unrelated settings at once while troubleshooting. Smaller, isolated changes make failures easier to identify.

## 9. Configuration inventory completion checklist

Use this checklist to finish and maintain the full configuration inventory.

- [ ] Enumerate all variables declared in the Compose files.
- [ ] Enumerate application settings for REST API, Chat, Session, RAG, User, and Integrations components.
- [ ] Record the exact environment-variable name for each setting.
- [ ] Record its owning service, purpose, required/optional status, and default.
- [ ] Identify secrets and document only their storage mechanism—not their values.
- [ ] Verify environment-variable parsing and validation.
- [ ] Verify the frontend API URL in local and production builds.
- [ ] Verify RabbitMQ exchange, queue, and connection configuration.
- [ ] Verify PostgreSQL and Redis connection settings.
- [ ] Verify OAuth and encryption settings.
- [ ] Confirm each documented HTTP endpoint is served by a running HTTP application.
- [ ] Test startup behavior when a required variable is missing.
- [ ] Confirm production credentials differ from development credentials.
- [ ] Review previously committed credentials and complete necessary rotations.

## :material-book-multiple-outline: 10. Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      Understand the overall system architecture, core components, service responsibilities, and architectural relationships.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore architecture <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◇</span>
    <strong class="wl-doc-card__title">System Design</strong>
    <p class="wl-doc-card__description">
      Review logical system design, service boundaries, component interactions, and key architectural decisions.
    </p>
    <a class="wl-doc-card__link" href="../architecture/system-design.md">
      Review system design <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⤳</span>
    <strong class="wl-doc-card__title">Data Flow</strong>
    <p class="wl-doc-card__description">
      Trace request processing, information exchange, and communication across application services.
    </p>
    <a class="wl-doc-card__link" href="../architecture/data-flow.md">
      Explore data flow <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">Database Architecture</strong>
    <p class="wl-doc-card__description">
      Examine database structures, data models, persistence mechanisms, and storage relationships.
    </p>
    <a class="wl-doc-card__link" href="../architecture/database.md">
      Review database architecture <span aria-hidden="true">→</span>
    </a>
  </div>
</div>
