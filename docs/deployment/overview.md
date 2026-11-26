---
title: Deployment Overview
description: Deployment principles, release lifecycle, configuration security, operational verification, and rollback requirements for WhiteLotusAI.
---

# :material-rocket-launch-outline: Deployment Overview

> **Deployment status:** Reference deployment guide. The actual deployment topology, service commands, health checks, and infrastructure configuration must be verified against the repository and deployment environment before release approval.

This guide establishes a consistent approach to deploying, validating, monitoring, and rolling back **WhiteLotusAI**. It defines the operational requirements for reproducible releases while distinguishing documented deployment practices from implementation details that still require verification.

!!! info "Scope and evidence"

    This page describes the deployment lifecycle and its operational requirements. It does not certify that a particular environment, health endpoint, infrastructure resource, or automated rollback mechanism is implemented.

    Validate all implementation-specific details against the relevant Dockerfiles, Compose configuration, CI/CD workflows, environment templates, and infrastructure definitions.

## 1. Deployment objectives

A reliable deployment should satisfy the following objectives:

<div class="grid cards" markdown>

-   :material-repeat: **Reproducibility**

    ---

    Build versioned artifacts from controlled source revisions and use explicit configuration for each environment.

-   :material-shield-check: **Security**

    ---

    Protect credentials, enforce least privilege, and avoid exposing internal services unnecessarily.

</div>
<div class="grid cards" markdown>

-   :material-chart-line: **Observability**

    ---

    Verify application health, inspect logs, and monitor errors and resource consumption.

-   :material-backup-restore: **Recoverability**

    ---

    Preserve required data, document rollback constraints, and identify a known-good release.

</div>

Development, staging, and production must use appropriately isolated credentials, configuration, and data. Production deployment should proceed only when the required validation and recovery procedures are understood.

## 2. Deployment inventory

Before deploying a release, establish the actual runtime topology and record the evidence supporting it.

| Area | Information to verify | Expected evidence |
|---|---|---|
| Application runtime | Entrypoints, commands, runtime versions | Dockerfiles, service definitions |
| Service topology | Required services, dependencies, network boundaries | Docker Compose, container orchestration configuration |
| Network exposure | Public ports, internal ports, ingress rules | Port mappings, proxy and firewall configuration |
| Data persistence | Database, volumes, migrations, backup and restore | Database configuration, migration scripts, backup procedures |
| AI dependencies | Model runtime, model artifacts, embedding dependencies, provider credentials | Model configuration, application settings |
| Configuration | Required environment-variable names and defaults | Environment templates, configuration validation |
| Health and readiness | Implemented checks and dependency readiness | Health-check definitions, application code |
| Resource allocation | CPU, memory, storage, concurrency limits | Container limits, infrastructure configuration |
| Observability | Logs, metrics, alerts, error reporting | Logging configuration, monitoring definitions |
| Recovery | Previous artifact, migration compatibility, rollback steps | Release records, deployment runbooks |

!!! warning "Verify before documenting"

    Do not assume that every service has an HTTP health endpoint or that every application component runs as a separate container. Document only the topology supported by the current source and deployment configuration.

### :material-server-network: Source-backed deployment topology

| Component | Development configuration | Production configuration |
|---|---|---|
| REST API | Host port `8000` | Internal port `8000`, reached through Nginx `/api/` |
| Chat | Container port `8001` | Internal HTTP service; not published directly |
| Integrations | Host port `8006` | Internal HTTP service; not published directly |
| Session, RAG, User | Compose maps `8002`, `8004`, and `8005`; current entry points are RabbitMQ workers, not HTTP listeners | Internal RabbitMQ workers; Compose health checks inspect process presence |
| Frontend | Run separately on port `3000` in the documented local workflow | Internal port `3000`, reached through Nginx `/` |
| Documentation | Development docs service maps `3001` | Internal port `3001`, reached through Nginx `/docs/` |
| Data services | PostgreSQL container `5432` (host mapping `5433`), Redis `6379`, RabbitMQ `5672` (management `15672`) | Internal Compose network; only Nginx publishes `80` and `443` |

Production Nginx configuration includes HTTP-to-HTTPS redirect, TLS 1.2/1.3, the Let's Encrypt certificate paths, and proxy locations for the frontend, API, and docs. The Certbot container runs a renewal loop. Certificate issuance, renewal success, and Nginx reload after renewal still require deployment verification.

The GitLab pipeline is restricted to `main`. It builds/pushes the eight application images to ECR and deploys the production Compose file over SSH to an EC2 host. Its `test` stage only runs Ruff commands with `|| true`; it does not execute pytest. The pipeline therefore does not provide a passing automated-test gate.

## 3. Release lifecycle

The following workflow defines the recommended release process. Individual steps may be automated by CI/CD, but automation must be verified rather than assumed.

```mermaid
flowchart TD
    A["Review\n and\n merge change"] --> B["Run tests\n and\n security checks"]
    B --> C{"Quality gates\n pass?"}
    C -- "No" --> X["Resolve issues\n and\n rerun checks"]
    X --> B
    C -- "Yes" --> D["Build\n and\n identify\n immutable\n artifact"]
    D --> E["Validate\n configuration\n and\n secrets"]
    E --> F["Back up\n persistent data\n when\n required"]
    F --> G["Deploy\n to controlled\n environment"]
    G --> H["Run smoke\n and\n integration checks"]
    H --> I{"Release healthy?"}
    I -- "No" --> J["Investigate\n and\n roll back\n when\n appropriate"]
    I -- "Yes" --> K["Promote\n or\n approve release"]
    K --> L["Record outcome\n and\n follow-up actions"]

    classDef process fill:#e8f0ff,stroke:#5575b8,color:#172554,stroke-width:1px
    classDef decision fill:#fff0cc,stroke:#b7791f,color:#78350f,stroke-width:1px
    classDef success fill:#d9fbe8,stroke:#23865b,color:#14532d,stroke-width:1px
    classDef failure fill:#ffe4e6,stroke:#be5363,color:#881337,stroke-width:1px

    class A,B,D,E,F,G,H,K,L process
    class C,I decision
    class X,J failure
```

!!! tip "Release discipline"

    Promote the same verified artifact between environments whenever the deployment architecture permits it. Environment-specific behavior should be controlled through configuration, not by rebuilding different application binaries from the same source revision.

### :material-traffic-light-outline: Release gates

| Gate | Required verification | Acceptance condition |
|---|---|---|
| Source | Reviewed changes and recorded revision | Changes are approved for release |
| Quality | Automated tests and configured quality checks | Required checks pass |
| Security | Secret handling, dependency checks, access controls | No unresolved release-blocking findings |
| Artifact | Build identifier, version, provenance where available | Artifact is identifiable and reproducible to the extent supported |
| Configuration | Required variables and external dependencies | Configuration validates without disclosing secrets |
| Data safety | Backup and migration assessment | Recovery requirements are addressed |
| Runtime | Startup, readiness, logs, and resource behavior | Application operates within defined limits |
| Functional | Representative user workflows and integration checks | Critical workflows behave as expected |
| Recovery | Rollback artifact and procedure | Recovery path is documented and feasible |

## 4. Environment and configuration management

Maintain separate configuration for each deployment environment. Store non-secret defaults in version-controlled templates and inject credentials through an approved secret manager or protected runtime environment.

### :material-pillar: Configuration principles

- Keep development, staging, and production credentials separate.
- Grant each service only the permissions it requires.
- Validate required variables before starting the application.
- Keep database URLs, signing keys, OAuth secrets, and internal service credentials out of source control.
- Avoid exposing secret values in logs, command output, error messages, or build artifacts.
- Rotate credentials according to the organization's security policy.
- Document variable names, purposes, required status, and ownership without publishing their values.

!!! danger "Never embed secrets in images"

    Do not place credentials in source files, Docker build arguments, image layers, committed `.env` files, or public documentation. Use build-time secret mechanisms when a build genuinely requires sensitive input, and prefer runtime injection for application credentials.

### :material-shield-check-outline: Example: safe configuration validation

The following example illustrates how a deployment pipeline can check that required variables are present without printing their values. Adapt the variable names to the application's actual configuration contract.

```bash
#!/usr/bin/env bash
set -euo pipefail

required_vars=(
  DATABASE_URL
  JWT_SECRET_KEY
  INTERNAL_SERVICE_SECRET
)

missing=0

for name in "${required_vars[@]}"; do
  if [[ -z "${!name:-}" ]]; then
    printf 'ERROR: Required variable is missing: %s\n' "$name" >&2
    missing=1
  fi
done

if [[ "$missing" -ne 0 ]]; then
  printf 'Configuration validation failed.\n' >&2
  exit 1
fi

printf 'Required configuration variables are present.\n'
```

!!! note "Illustrative configuration"

    The variable names above are examples, not a declaration of the repository's verified environment-variable requirements. Reconcile this list with the actual application settings and deployment templates before using it in CI/CD.

### :material-server-security: Environment responsibilities

=== "Development"

    - Support local debugging and rapid iteration.
    - Use non-production credentials and test data.
    - Allow diagnostic logging appropriate to the environment.
    - Validate service startup and integration behavior.

=== "Staging"

    - Mirror relevant production settings and service dependencies.
    - Validate release artifacts and migration behavior.
    - Test authentication, authorization, and representative integrations.
    - Exercise recovery procedures where practical.

=== "Production"

    - Use approved secrets and restricted access.
    - Expose only required public endpoints.
    - Enable appropriate monitoring, alerting, and log retention.
    - Protect persistent data and follow the approved release procedure.

## 5. Startup, health, and readiness

A running container is not necessarily a ready application. Deployment verification should distinguish process startup from application readiness and successful dependency communication.

| Verification layer | What to establish | Failure response |
|---|---|---|
| Process | The configured command starts successfully | Inspect exit status and startup logs |
| Application | The application can accept its intended workload | Inspect runtime errors and readiness checks |
| Dependencies | Required databases, queues, caches, and providers are reachable | Verify network access, credentials, and dependency status |
| Functional | A representative request completes successfully | Inspect application traces and integration errors |
| Operational | Resource use and error rates remain within acceptable limits | Investigate saturation, retries, and unexpected load |

Where supported, use health checks with meaningful timeouts and retry policies. Avoid declaring readiness solely because a TCP port is open.

For asynchronous workers, readiness should reflect the worker's ability to initialize required dependencies and process its intended workload. Do not introduce a health endpoint solely for documentation purposes; confirm the implementation first.

## 6. Smoke testing after deployment

Run a small, repeatable set of checks immediately after deployment. The exact commands depend on the actual service interfaces and environment.

- [ ] Confirm that expected application processes and containers are running.
- [ ] Verify implemented health and readiness checks.
- [ ] Confirm that required dependencies are reachable.
- [ ] Inspect startup logs for configuration errors, repeated retries, or unexpected crashes.
- [ ] Validate authentication and authorization using an approved test account.
- [ ] Run a representative read-only integration workflow.
- [ ] Confirm that failed requests are handled safely and do not expose secrets.
- [ ] Review resource consumption, request latency, and error rates.
- [ ] Confirm that the previous release and recovery instructions remain identifiable.

!!! warning "Read-only integration validation"

    For integrations intended to be read-only, validate representative retrieval workflows without sending messages, modifying records, deleting data, or changing provider state. A successful OAuth connection alone does not establish that read-only policy enforcement is effective.

## 7. Database changes and persistent data

Database migrations and persistent storage changes require explicit consideration before release.

1. Identify schema and data changes introduced by the release.
2. Determine whether the migration is backward-compatible with the currently deployed application.
3. Confirm that required backups exist and that restoration procedures are understood.
4. Apply migrations using the repository's supported migration mechanism.
5. Verify the resulting schema and critical application workflows.
6. Record any migration that cannot safely be reversed.

Prefer backward-compatible, staged migrations when application versions may overlap during deployment. A database rollback is not always equivalent to rolling back an application image.

!!! danger "Do not assume migrations are reversible"

    Reverting an application artifact may not restore a database to its previous state. Destructive schema changes and data transformations require a separately assessed recovery strategy.

## 8. Rollback and recovery

Rollback should restore a known-good application state without compromising data integrity or security.

### :material-backup-restore: Rollback procedure

1. **Detect:** Identify the release-blocking failure using health checks, logs, monitoring, or failed smoke tests.
2. **Assess:** Determine whether the failure is application-related, configuration-related, dependency-related, or caused by a data migration.
3. **Contain:** Stop further promotion and prevent additional risky changes.
4. **Restore:** Redeploy the known-good artifact and compatible configuration when safe.
5. **Validate:** Recheck readiness, critical workflows, and representative read-only integration behavior.
6. **Record:** Document the cause, recovery actions, impact, and corrective work.

Keep the following information available for each release:

| Recovery item | Required record |
|---|---|
| Previous release | Version, source revision, and immutable artifact identifier |
| Configuration | Versioned non-secret configuration and secret references |
| Data changes | Migration identifiers, compatibility notes, backup references |
| Recovery steps | Approved commands or deployment workflow |
| Verification | Health checks and representative functional tests |
| Ownership | Responsible operator and escalation contact |

!!! tip "Rollback is complete only after validation"

    A successful redeployment command does not prove recovery. Confirm application readiness, dependency connectivity, and the critical user workflows affected by the release.

## 9. Resource planning and operational limits

Set resource allocations based on measured workload, model requirements, dependency behavior, and the target infrastructure.

Consider the following when defining deployment capacity:

- **CPU and memory:** Include application workers, model inference, embedding generation, and background processing.
- **Storage:** Account for logs, uploaded documents, vector data, model artifacts, and database growth.
- **Concurrency:** Establish limits for simultaneous requests, provider calls, and background jobs.
- **Network:** Account for internal service communication and external provider dependencies.
- **Timeouts and retries:** Avoid retry patterns that amplify outages or exhaust available resources.
- **Scaling:** Confirm that persistent state, message processing, and session handling support the intended scaling strategy.

Do not select production limits solely from development-machine measurements. Validate resource consumption under representative workloads in an environment comparable to the intended deployment target.

## 10. Release records and evidence

Maintain a release record for traceability and incident investigation.

| Field | Description |
|---|---|
| Release identifier | Version or release tag |
| Source revision | Commit SHA or equivalent immutable revision |
| Artifact identifier | Image digest or build artifact checksum |
| Environment | Development, staging, or production |
| Deployment time | Timestamp with timezone |
| Operator or pipeline | Responsible person or automation identity |
| Validation result | Quality gates, smoke tests, and health checks |
| Migration status | Applied migrations and relevant compatibility notes |
| Outcome | Promoted, rolled back, or blocked |
| Follow-up | Incidents, outstanding risks, and corrective actions |

The release record should reference relevant evidence, such as CI/CD job results, deployment logs, security checks, migration records, and recovery validation. Do not include raw secrets, access tokens, or sensitive production data.

## 11. Repository verification references

Before treating this guide as an implementation-specific runbook, map each deployment claim to its actual source.

| Evidence area | Suggested repository inspection |
|---|---|
| Container builds | `Dockerfile` files and build configuration |
| Service topology | `docker-compose.yml`, Compose overrides, or orchestration manifests |
| Runtime configuration | `.env.example`, settings modules, and environment templates |
| Health checks | Container health-check definitions and application readiness code |
| Database changes | Migration directories and migration configuration |
| CI/CD | `.gitlab-ci.yml` and referenced pipeline configuration |
| Infrastructure | Infrastructure-as-code files, proxy configuration, and deployment scripts |
| Operations | Logging, monitoring, backup, and recovery configuration |

Use the actual repository paths in the final documentation once verified. A file's existence does not by itself establish that its behavior is correct or exercised in production.

## 12. Deployment readiness checklist

Use this checklist as a release review aid.

- [ ] The release artifact and source revision are identifiable.
- [ ] Required tests and security checks have passed.
- [ ] Environment configuration is validated and secrets are protected.
- [ ] Network exposure and access permissions have been reviewed.
- [ ] Persistent data and migration risks have been assessed.
- [ ] Resource limits and external dependencies are understood.
- [ ] Implemented health and readiness checks have been verified.
- [ ] Representative smoke tests have passed.
- [ ] A known-good artifact and feasible rollback procedure are available.
- [ ] The release record contains validation results and outstanding risks.

---

## :material-book-multiple-outline: 13. Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🐳</span>
    <strong class="wl-doc-card__title">Docker Deployment</strong>
    <p class="wl-doc-card__description">
      Container-based deployment instructions, service startup, environment setup, and infrastructure considerations.
    </p>
    <a class="wl-doc-card__link" href="docker.md">
      Explore Docker Deployment <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">☁</span>
    <strong class="wl-doc-card__title">AWS Deployment</strong>
    <p class="wl-doc-card__description">
      AWS deployment procedures, cloud infrastructure configuration, service provisioning, and operational requirements.
    </p>
    <a class="wl-doc-card__link" href="aws.md">
      Explore AWS Deployment <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚙</span>
    <strong class="wl-doc-card__title">Deployment Configuration</strong>
    <p class="wl-doc-card__description">
      Environment variables, application settings, configuration validation, and secure runtime configuration.
    </p>
    <a class="wl-doc-card__link" href="../engineering/configuration.md">
      Explore Configuration <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      System components, service boundaries, communication patterns, and infrastructure responsibilities.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore Architecture <span aria-hidden="true">→</span>
    </a>
  </div>

</div>

!!! success "Release acceptance principle"

    A deployment is ready for promotion when the artifact is traceable, required checks pass, configuration and data risks are addressed, critical workflows are verified, and a practical recovery path is documented.
