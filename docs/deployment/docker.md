---
title: Docker Deployment
description: Docker Compose deployment guide for WhiteLotusAI, covering local development, production orchestration, networking, health checks, security, and operational verification.
---

# :material-docker: Docker Deployment

Deploy and validate WhiteLotusAI using Docker Compose. This guide covers the inspected development and production-oriented configurations, service dependencies, network routing, persistent storage, and operational safeguards.

!!! info "Documentation status"

    **Status:** Initial source-inspected baseline.

    The configuration observations in this guide are not proof of successful container startup, production readiness, working HTTPS, or end-to-end application behavior. Verify each deployment in its intended environment before treating it as operational.

## 1. Deployment overview

WhiteLotusAI uses Docker Compose to orchestrate application services and supporting infrastructure. The repository contains two primary Compose configurations:

- `docker-compose.yaml` — local development and service orchestration.
- `docker-compose.prod.yaml` — production-oriented orchestration, including the frontend, Nginx, and Certbot.

### :material-office-building-cog: Architecture

```mermaid

flowchart TB
    Client["Browser / Client"]

    subgraph Edge["Production-oriented entry point"]
        Nginx["Nginx<br/>Ports 80\n and\n 443 configured"]
        Frontend["Next.js Frontend<br/>Port 3000"]
        API["FastAPI\n REST Gateway<br/>Port 8000"]
        Certbot["Certbot Certificate\n management"]
    end

    subgraph App["Application services"]
        Chat["Chat\n Service<br/>Port 8001"]
        Integrations["Integrations\n Service<br/>Port 8006"]
        Session["Session Worker"]
        RAG["RAG Worker"]
        User["User Worker"]
    end

    subgraph Infra["Shared infrastructure"]
        PostgreSQL[("PostgreSQL\n +\n pgvector")]
        Redis[("Redis")]
        RabbitMQ[("RabbitMQ")]
    end

    Client --> Nginx
    Nginx --> Frontend
    Nginx --> API

    API --> Chat
    API --> Integrations
    API <--> RabbitMQ
    Chat <--> RabbitMQ
    Integrations <--> RabbitMQ
    RabbitMQ --> Session
    RabbitMQ --> RAG
    RabbitMQ --> User

    API --> Redis
    Integrations --> Redis
    API -. "Database access;\n verify" .-> PostgreSQL

    Certbot -. "Certificate lifecycle" .-> Nginx

    classDef entry fill:#E8F1FE,stroke:#356AC3,color:#172B4D,stroke-width:1.5px
    classDef application fill:#DDF5E5,stroke:#25804B,color:#16452B,stroke-width:1.5px
    classDef infrastructure fill:#FFF2CC,stroke:#B8860B,color:#4D3B00,stroke-width:1.5px
    classDef verification fill:#FCE8E6,stroke:#C5221F,color:#5F1512,stroke-width:1.5px

    class Client,Nginx,Frontend,API entry
    class Chat,Integrations,Session,RAG,User application
    class PostgreSQL,Redis,RabbitMQ infrastructure
    class Certbot verification

    style Edge fill:transparent,stroke:#2563eb,stroke-width:1px
    style App fill:transparent,stroke:#059669,stroke-width:1px
    style Infra fill:transparent,stroke:#B8860B,stroke-width:1px

```

!!! warning "Interpret the architecture carefully"

    This diagram is a conceptual overview of the inspected configuration, not a validated runtime topology. In particular, Session, RAG, and User are implemented as RabbitMQ workers in the inspected source, despite port declarations that may appear in Compose. Confirm actual service communication paths against the current configuration and code.

## 2. Deployment files

| File | Responsibility |
|---|---|
| `docker-compose.yaml` | Local application and infrastructure orchestration |
| `docker-compose.prod.yaml` | Production-oriented services, reverse proxy, and certificate tooling |
| `frontend/Dockerfile` | Frontend container build and startup |
| `nginx/nginx.conf` | Reverse-proxy and request-routing configuration |

Before modifying deployment behavior, inspect the current files and their referenced environment variables. Compose files, Dockerfiles, and application configuration can change independently.

## 3. Local development deployment

### 3.1 Infrastructure services

The inspected local Compose configuration defines the following infrastructure containers.

| Component | Image or implementation | Host port | Container port |
|---|---|---:|---:|
| PostgreSQL | `pgvector/pgvector:pg16` | `5433` | `5432` |
| Redis | Redis 7 | `6379` | `6379` |
| RabbitMQ | RabbitMQ 3.13 Management | `5672` | `5672` |
| RabbitMQ Management UI | RabbitMQ Management | `15672` | `15672` |

These are the inspected port mappings, not guarantees of public accessibility or production security. The PostgreSQL image includes pgvector support; actual schema creation, migrations, indexes, and vector-store initialization must be verified separately.

### 3.2 Application services

| Service | Port declared in Compose | Inspected implementation |
|---|---:|---|
| Frontend | `3000` | Next.js application |
| REST API | `8000` | FastAPI gateway |
| Chat | `8001` | FastAPI service |
| Session | `8002` | RabbitMQ worker |
| RAG | `8004` | RabbitMQ worker |
| User | `8005` | RabbitMQ worker |
| Integrations | `8006` | FastAPI service |

!!! warning "Worker ports are not necessarily HTTP endpoints"

    The inspected Session, RAG, and User entry points start message listeners rather than HTTP servers. A port mapping does not establish that an HTTP endpoint exists. Confirm whether these mappings are required before changing them.

### 3.3 Validate and start the stack

Run commands from the repository root.

=== "Validate configuration"

    ```bash
    docker compose -f docker-compose.yaml config
    ```

    Renders and validates the Compose configuration. It does not prove that application services are ready or that external credentials work.

=== "Build and start"

    ```bash
    docker compose -f docker-compose.yaml up --build -d
    ```

    Builds the required images and starts the configured services in detached mode.

=== "Check service state"

    ```bash
    docker compose -f docker-compose.yaml ps
    ```

    Inspect container states, published ports, and health information when available.

### 3.4 Inspect logs

View the latest logs:

```bash
docker compose -f docker-compose.yaml logs --tail=200
```

Follow logs continuously:

```bash
docker compose -f docker-compose.yaml logs -f
```

Inspect a specific service using its actual Compose service name:

```bash
docker compose -f docker-compose.yaml logs -f rest_api
```

Replace `rest_api` if the service is named differently in the current configuration.

### 3.5 Stop the development stack

Stop containers and remove Compose-managed networks:

```bash
docker compose -f docker-compose.yaml down
```

Named volumes are ordinarily retained. To remove them as well:

```bash
docker compose -f docker-compose.yaml down --volumes
```

!!! danger "Persistent data deletion"

    Use `down --volumes` only when you intentionally want to delete data stored in the associated volumes. Database records and other persistent development data may be permanently lost. Inspect the volume configuration and back up any required data first.

## 4. Startup order and health checks

The inspected local Compose configuration declares dependencies between infrastructure and application services.

| Service group | Observed dependency relationship |
|---|---|
| User and Session | Depend on infrastructure services |
| RAG | Depends on infrastructure and Session being reported healthy |
| Chat | Depends on infrastructure, RAG being started, and Integrations being started |
| Integrations | Depends on Redis being healthy |
| REST API | Depends on infrastructure and application services being started |

The exact dependency conditions must be checked against the current Compose file.

### :material-heart-broken-outline: Health checks are not readiness guarantees

The production Compose health checks for application services use a Python-process check based on `/proc/*/cmdline`. This establishes process presence, not HTTP readiness, dependency connectivity, or RabbitMQ consumer readiness. Some Dockerfiles also define HTTP health checks; Compose overrides those for deployed services. The Session and RAG Dockerfile HTTP probes are inconsistent with their current worker-only entry points, though the Compose process-check override is used by the provided Compose deployment.

A running process can still be unable to connect to RabbitMQ, initialize its model, access the database, or process requests.

Recommended improvements:

1. Add explicit health endpoints to HTTP services.
2. Define meaningful readiness checks for RabbitMQ workers.
3. Verify database, Redis, and RabbitMQ connectivity where appropriate.
4. Configure dependent services to react appropriately to failed readiness checks.
5. Test recovery after dependency restarts and temporary outages.

!!! tip "Operational rule"

    Treat container state, process health, application readiness, and end-to-end functionality as separate verification levels.

## 5. Production-oriented deployment

### 5.1 Reverse-proxy routing

The inspected `docker-compose.prod.yaml` includes the frontend, Nginx, and Certbot alongside application and infrastructure services.

The Nginx configuration routes requests to the following upstreams:

| Request path | Configured upstream | Purpose |
|---|---|---|
| `/` | `frontend:3000` | Frontend requests |
| `/api/` | `rest_api:8000` | API requests |

The `/api/` configuration includes settings intended to support streamed responses, including Server-Sent Events (SSE). Successful streaming must be tested through the deployed reverse proxy.

### 5.2 Validate production configuration

=== "Render configuration"

    ```bash
    docker compose -f docker-compose.prod.yaml config
    ```

    Supply required environment variables before validation. Inspect the resolved output locally and avoid publishing it if it contains credentials or other sensitive configuration.

=== "Inspect running services"

    ```bash
    docker compose -f docker-compose.prod.yaml ps
    ```

    Run this after deployment to inspect the production-oriented Compose project.

Do not start a production deployment until the following have been reviewed:

- [ ] Required environment variables are present and correct.
- [ ] Registry credentials and image tags are configured.
- [ ] Production database and message-broker credentials are unique.
- [ ] Persistent storage and backup procedures are defined.
- [ ] Services communicate using the correct container-network addresses.
- [ ] Nginx upstreams match the deployed service names.
- [ ] The frontend uses the intended public API URL.
- [ ] Health checks represent actual service readiness.
- [ ] Required database migrations and initialization steps are complete.

### 5.3 Environment variables and secrets

The inspected production configuration references variables including:

| Variable | Purpose |
|---|---|
| `POSTGRES_USER` | PostgreSQL username |
| `POSTGRES_PASSWORD` | PostgreSQL password |
| `RABBIT_USER` | RabbitMQ username |
| `RABBIT_PASS` | RabbitMQ password |
| `ECR_REGISTRY` | Container registry reference |
| `TAG` | Image tag |

This is not necessarily the complete environment-variable inventory. Derive the required set from the current Compose files, Dockerfiles, and application configuration.

!!! danger "Protect deployment secrets"

    - Do not commit passwords, private keys, OAuth secrets, or access tokens.
    - Do not reuse development credentials in production.
    - Restrict access to deployment logs and rendered configuration.
    - Use an approved secrets-management mechanism.
    - Rotate credentials if they are accidentally exposed.

A successful Compose configuration render does not establish that credentials are valid or external services are reachable.

## 6. Nginx and HTTPS

The production Nginx configuration contains an HTTP server on port `80` and a TLS server on port `443`. The HTTP server serves the ACME challenge location and redirects other requests to HTTPS. The TLS server references the mounted Let's Encrypt certificate and key paths, enables TLS 1.2 and TLS 1.3, and proxies `/api/` to the REST API, `/docs/` to the documentation service, and `/` to the frontend. It also sets `client_max_body_size 25m`.

The production Compose file publishes ports `80` and `443`, mounts persistent Certbot volumes into Nginx, and starts a Certbot container that runs `certbot renew --quiet` on a 12-hour loop.

!!! warning "Configured TLS is not proof of a valid certificate"
    TLS directives and a renewal loop are present in source configuration. They do not prove that DNS resolves to the host, that the referenced certificate has been issued, that renewal succeeds, or that Nginx reloads updated certificates after renewal. Validate these behaviors on the target deployment.

Before declaring HTTPS operational, verify:

1. The intended domain name and DNS records.
2. The certificate exists at the paths referenced by `nginx/nginx.conf`.
3. The ACME challenge route is reachable during issuance and renewal.
4. The HTTP-to-HTTPS redirect works from outside the deployment.
5. External HTTPS requests negotiate TLS 1.2 or TLS 1.3 successfully.
6. Certbot renewal completes successfully and Nginx reloads or restarts when renewed files need to be loaded.
7. The 25 MB Nginx request-body limit is consistent with the application upload limit.

## 7. Frontend container and API configuration

The frontend pins Node.js `24` in `.nvmrc`; its Dockerfile uses `node:24-alpine` for dependency installation, build, and runtime stages. The inspected `package.json` pins Next.js `16.4.6` and uses React 19. The image builds with standalone output, exposes port `3000`, and starts the application with:

```dockerfile
CMD ["node", "server.js"]
```

The frontend API client uses `NEXT_PUBLIC_API_URL`, with a development fallback of `http://localhost:8000`.

### :material-lan-check: Understand the networking boundary

| Request origin | Meaning of `localhost` | Appropriate target |
|---|---|---|
| User's browser | The user's own machine | Publicly reachable API origin or configured relative path |
| Frontend container | The frontend container itself | The appropriate Compose service name and internal port |
| REST API container | The REST API container itself | The relevant internal service address |

!!! warning "Next.js environment variables"

    Public Next.js variables can be embedded into browser assets during the build. Changing a runtime environment variable may not update a value already embedded in the bundle.

For production, verify that:

- The browser requests the intended API origin or relative path.
- Container-to-container traffic uses service names and internal ports.
- The deployed Nginx routes match the frontend's request paths.
- CORS and authentication settings match the actual request flow.
- The frontend is rebuilt when build-time public configuration changes, where required.

## 8. Development and production differences

| Area | Local development | Production-oriented configuration |
|---|---|---|
| Entry point | Configured service host-port mappings | Nginx reverse proxy |
| Credentials | Development defaults may be present | Environment-variable-based configuration |
| Frontend | Port `3000` configured | Nginx forwards to `frontend:3000` |
| API | Port `8000` configured | Nginx forwards `/api/` to `rest_api:8000` |
| TLS | Not used by the local Compose topology | Nginx has an HTTP redirect and a TLS 1.2/1.3 server block; Certbot renewal is configured, but certificate validity and Nginx reload after renewal require runtime verification |
| Readiness | Some checks verify process presence | Verify readiness checks for deployed services |
| Persistence | Depends on configured volumes | Confirm backups, retention, and recovery |

Maintain explicit configuration boundaries between development and production. Do not rely on development defaults to provide production security.

## 9. Production security and reliability checklist

Use this checklist during deployment review. Record test evidence rather than marking an item complete based solely on configuration inspection.

### :material-file-lock-outline: Configuration and access

- [ ] Production credentials are unique and stored securely.
- [ ] Development credentials are not reused in production.
- [ ] Publicly exposed ports are limited to intended entry points.
- [ ] PostgreSQL, Redis, and RabbitMQ are not unintentionally exposed to the public internet.
- [ ] Container privileges and filesystem permissions have been reviewed.
- [ ] The RAG service's root-user configuration has been reviewed for hardening.
- [ ] Logs do not expose credentials, tokens, or sensitive user data.

### :material-shield-sync-outline: Reliability and recovery

- [ ] Health checks test meaningful readiness conditions.
- [ ] Database and application data have defined backup procedures.
- [ ] Backup restoration has been tested.
- [ ] Image tags and build inputs are controlled and reproducible.
- [ ] Nginx upstreams and request routing have been tested.
- [ ] SSE responses work through the reverse proxy.
- [ ] HTTPS issuance, configuration, and renewal have been verified.
- [ ] Startup ordering and dependency recovery have been tested.
- [ ] Deployment and rollback procedures have been documented and tested.

## 10. Troubleshooting

### :material-server-off: Containers fail to start

Inspect service states and logs:

```bash
docker compose -f docker-compose.yaml ps
docker compose -f docker-compose.yaml logs --tail=200
```

Check for missing environment variables, image-build failures, dependency problems, port conflicts, and initialization errors.

### :material-alert-circle-check-outline: A container is running but the application is unavailable

A running container does not guarantee readiness. Inspect service logs, health checks, network connectivity, and the actual application entry point.

For Session, RAG, and User, verify RabbitMQ worker behavior rather than assuming their mapped ports provide HTTP endpoints.

### :material-monitor-cellphone-star: Frontend requests fail

Verify `NEXT_PUBLIC_API_URL`, browser network requests, Nginx routing rules, and REST API logs. Establish whether the request originates in the browser or another container.

### :material-email-alert-outline: Message processing fails

Inspect RabbitMQ availability, exchange and queue declarations, worker startup logs, credentials, and service-specific configuration. Confirm that publishers and consumers agree on the relevant exchange and queue names.

### :material-speedometer-slow: SSE responses stop or buffer unexpectedly

Review the Nginx `/api/` location configuration. Test the actual streaming endpoint through the reverse proxy, including long-running responses and connection interruption behavior.

SSE-related directives alone do not prove that streaming works end to end.

### :material-lock-remove-outline: HTTPS fails

Check DNS, certificate issuance, ACME challenge routing, certificate paths, Nginx TLS configuration, and renewal logs. Although the source config includes the TLS listener and certificate paths, verify issued certificates and renewal/reload behavior on the deployment.

## 11. Deployment verification record

Complete this table for the actual target environment. Replace each pending status with the observed result and link to relevant test evidence where appropriate.

| Verification item | Initial status | Evidence to record |
|---|---|---|
| Local Compose configuration validates | Pending verification | Command output or CI run |
| Local containers start successfully | Pending verification | Container states and logs |
| Application readiness checks are meaningful | Pending verification | Health-check results |
| Frontend-to-API requests succeed | Pending verification | Browser or integration test |
| RabbitMQ worker request/response flow succeeds | Pending verification | Integration test |
| Database persistence and recovery are tested | Pending verification | Backup and restore evidence |
| Production Compose configuration validates | Pending verification | Deployment validation |
| Nginx routing and SSE work | Pending verification | Endpoint test results |
| HTTPS issuance and renewal work | Pending verification | TLS and renewal test results |
| Rollback procedure is tested | Pending verification | Rollback evidence |

---

## :material-book-multiple-outline: Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      Understand the application components, service boundaries, infrastructure, and deployment relationships.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore Architecture <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◇</span>
    <strong class="wl-doc-card__title">System Design</strong>
    <p class="wl-doc-card__description">
      Review the system's structural design, application responsibilities, and major implementation components.
    </p>
    <a class="wl-doc-card__link" href="../architecture/system-design.md">
      Explore System Design <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚙</span>
    <strong class="wl-doc-card__title">Configuration Reference</strong>
    <p class="wl-doc-card__description">
      Review application settings, environment variables, service configuration, and configuration management.
    </p>
    <a class="wl-doc-card__link" href="../engineering/configuration.md">
      Explore Configuration <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">Database Architecture</strong>
    <p class="wl-doc-card__description">
      Understand database components, persistence responsibilities, and the data storage architecture.
    </p>
    <a class="wl-doc-card__link" href="../architecture/database.md">
      Explore Database Architecture <span aria-hidden="true">→</span>
    </a>
  </div>
</div>