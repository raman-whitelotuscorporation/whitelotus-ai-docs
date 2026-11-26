---
title: Troubleshooting Guide
description: Diagnose, investigate, and resolve common WhiteLotusAI application, database, integration, AI workflow, and deployment failures.
---

# :material-wrench-clock: Troubleshooting Guide

This guide provides a consistent, evidence-driven approach to diagnosing and resolving failures across WhiteLotusAI. It covers application startup, database connectivity, OAuth integrations, AI orchestration, HTTP errors, and deployment infrastructure.

The objective is to identify the underlying cause, restore expected behavior safely, and document the resolution so that the issue can be prevented from recurring.

!!! warning "Protect sensitive information"
    Never include passwords, access tokens, refresh tokens, private keys, complete connection strings, or other secrets in logs shared for debugging, issue reports, or documentation. Redact sensitive values before sharing diagnostic output.

## 1. Scope and diagnostic principles

Use this guide when investigating:

- Application startup failures or unexpected service termination.
- Database connectivity, migration, or query failures.
- OAuth authorization and third-party integration errors.
- AI orchestration, tool selection, or authorization failures.
- Unexpected HTTP responses or API timeouts.
- Docker, networking, configuration, and deployment problems.

Follow these principles throughout the investigation:

- **Evidence first:** Capture the exact error before changing configuration.
- **Reproducibility:** Establish the conditions under which the failure occurs.
- **Least privilege:** Use the minimum access required for diagnosis.
- **Controlled changes:** Make one targeted change at a time whenever practical.
- **Verified recovery:** Confirm that the original failure is resolved and related functionality still works.

## 2. Standard diagnostic workflow

Use the following workflow for incidents that do not have an established, service-specific runbook.

```mermaid
flowchart TD
    A["Capture error\n and\n timestamp"] --> B["Identify\n affected service\n and\n environment"]
    B --> C["Inspect logs\n and\n configuration"]
    C --> D["Check\n dependencies\n and\n connectivity"]
    D --> E{"Root cause\n identified?"}
    E -- "No" --> F["Collect additional\n evidence"]
    F --> C
    E -- "Yes" --> G["Apply a\n controlled fix"]
    G --> H["Run\n regression checks"]
    H --> I{"Recovery verified?"}
    I -- "No" --> F
    I -- "Yes" --> J["Document\n resolution\n and\n prevention"]

    classDef start fill:#dbeafe,stroke:#2563eb,color:#172554
    classDef process fill:#e0f2fe,stroke:#0284c7,color:#0c4a6e
    classDef decision fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef success fill:#dcfce7,stroke:#16a34a,color:#14532d

    class A,J start
    class B,C,F,G,H process
    class E,I decision
    class J success
```

The diagram uses explicit text and node colors to improve readability in supported Mermaid renderers. If your documentation theme overrides diagram colors, verify legibility in both light and dark modes.

### :material-stethoscope: Diagnostic checklist

- [ ] Record the exact error message and timestamp, including the timezone.
- [ ] Identify the environment, affected service, application version, and recent changes.
- [ ] Inspect application and dependency logs around the failure.
- [ ] Verify required configuration keys without printing their secret values.
- [ ] Check dependency availability, network connectivity, and service health.
- [ ] Reproduce the problem in a safe environment where possible.
- [ ] Identify the root cause before implementing a permanent fix.
- [ ] Apply the change through the appropriate review and deployment process.
- [ ] Run relevant regression tests and confirm recovery.
- [ ] Record the cause, resolution, verification evidence, and preventive actions.

## 3. Common issues at a glance

Use this table to identify the first diagnostic area to investigate. These are troubleshooting starting points, not confirmed root causes.

| Symptom | Initial checks | Next action |
|---|---|---|
| Service fails to start | Configuration, dependencies, startup logs, port conflicts | Identify the earliest startup error |
| API is unreachable | Service status, port mapping, network, proxy, firewall | Test connectivity at each network boundary |
| Database connection fails | Host, port, credentials, database status, network rules | Test connectivity from the affected service environment |
| OAuth callback fails | Redirect URI, client configuration, callback logs | Compare provider configuration with the actual callback |
| Integration returns unauthorized | Granted scopes, token expiry, revocation, user authorization | Verify the authorization flow and token availability |
| AI agent selects the wrong tool | Intent resolution, registry entries, routing conditions | Trace the request through the orchestration workflow |
| AI tool execution is rejected | Tool arguments, authorization policy, read-only restrictions | Determine whether rejection is expected or caused by a defect |
| API returns an unexpected status | Route, request schema, middleware, exception handling | Reproduce the request and inspect the response contract |
| Container repeatedly restarts | Container logs, exit code, health checks, resource limits | Find the failure preceding the restart |
| Requests time out | Dependency latency, queue processing, network, retry behavior | Locate the slowest or stalled component |

## 4. Application startup failures

Startup failures may originate from configuration, dependency incompatibilities, invalid startup commands, unavailable infrastructure, or resource constraints.

### :material-magnify-scan: Investigation checklist

1. Read the earliest relevant error in the service logs. Later exceptions may be consequences of the original failure.
2. Confirm that required environment variables exist and use the expected formats.
3. Check the runtime and dependency versions against the project's declared requirements.
4. Verify that the required ports are available and mapped correctly.
5. Confirm that dependent services, such as the database, Redis, or RabbitMQ, are reachable when needed.
6. Inspect database migration failures and initialization errors.
7. Check container exit codes, health checks, and memory or CPU pressure.
8. Compare the failing deployment with the last known working version.

### :material-console: Example diagnostic commands

Run commands from the appropriate project or deployment directory. Replace placeholders with the actual service names and port numbers.

=== "Docker Compose"

    ```bash
    # List services and their current state
    docker compose ps

    # Inspect recent logs for a specific service
    docker compose logs --tail=200 <service_name>

    # Follow logs while reproducing the issue
    docker compose logs -f <service_name>
    ```

=== "Linux service"

    ```bash
    # Inspect service status
    systemctl status <service_name> --no-pager

    # Inspect recent service logs
    journalctl -u <service_name> -n 200 --no-pager

    # Follow service logs
    journalctl -u <service_name> -f
    ```

These commands are diagnostic examples. Use the actual service manager and deployment configuration for your environment.

## 5. Database failures

Investigate database errors in the context of the service that initiates the connection. A database can be healthy while remaining unreachable from a particular container or host.

| Failure category | What to inspect | Recommended next step |
|---|---|---|
| Connection refused | Host, port, listener status, port mapping | Verify that the database is listening and reachable |
| Connection timeout | Routing, firewall, network policy, DNS | Test connectivity from the application's runtime environment |
| Authentication failure | Credential source, user permissions, secret rotation | Validate the configured identity without exposing the credential |
| Database or relation missing | Database selection, migrations, schema version | Inspect migration status and expected schema |
| Connection pool exhaustion | Concurrent requests, pool limits, leaked connections | Review pool metrics and connection lifecycle |
| Slow queries | Query plan, indexes, lock contention, database load | Capture representative query diagnostics safely |

### :material-clipboard-check-outline: Recommended checks

- Verify the configured hostname, port, database name, and credential source.
- Confirm that the database accepts connections from the application environment.
- Check migration history and schema compatibility with the running application.
- Inspect connection pool utilization and database resource pressure.
- Review database logs for authentication failures, connection limits, locks, and query errors.

!!! danger "Do not expose database credentials"
    Never paste a full database URL, password, or unredacted environment file into a ticket. Share only the relevant configuration keys and redact sensitive values.

## 6. OAuth and integration failures

OAuth issues commonly arise from mismatched redirect URIs, missing permissions, expired or revoked credentials, incomplete callback handling, or provider API changes.

### :material-clipboard-text-search-outline: Investigation procedure

1. Identify the integration and the exact stage at which the failure occurs.
2. Confirm that the configured client ID and redirect URI correspond to the intended environment.
3. Compare the requested OAuth scopes with the permissions actually granted.
4. Inspect callback and token-refresh errors without logging token values.
5. Verify whether the user has disconnected the integration or revoked access.
6. Check provider rate limits, API availability, and relevant error responses.
7. Confirm that the requested operation is permitted by the application's authorization policy.

| Symptom | Likely investigation area |
|---|---|
| Redirect URI mismatch | Exact callback URL, scheme, hostname, path, and provider registration |
| Missing refresh token | OAuth consent parameters, prior grant, token persistence |
| Token refresh failure | Expiration, revocation, client configuration, provider response |
| Permission denied | Granted scopes, user access, resource-level permissions |
| Rate-limit response | Provider quotas, retry guidance, request volume |
| Integration works locally but fails in production | Environment-specific callback URLs, secrets, network access, configuration |

!!! note "Read-only integration boundary"
    Read-only access is a product/security requirement, not a platform-wide implementation guarantee. Chat dispatch classifies tools as `READ`, `WRITE`, `DESTRUCTIVE`, or `UTILITY` and requires confirmation for the latter two categories. Direct Integrations HTTP routes include mutations and are not proven to share that confirmation gate. Do not use a direct write route as a troubleshooting workaround; verify the route, policy coverage, and provider side effects first.

## 7. AI orchestration and tool execution failures

AI workflow issues require tracing the request through the orchestration pipeline rather than assuming that every failure originates in the language model.

### :material-format-list-numbered: Diagnostic sequence

1. **Input validation:** Check whether the request was parsed and validated correctly.
2. **Intent resolution:** Determine whether the request was mapped to the intended operation.
3. **Workflow routing:** Inspect conditional branches, state transitions, and error-handling paths.
4. **Tool registry:** Confirm that the selected tool is registered and its declared arguments match the execution request.
5. **Authorization:** Verify the user's identity, permissions, and applicable operation restrictions.
6. **Argument validation:** Check required fields, types, and provider-specific constraints.
7. **Provider execution:** Inspect connectivity, timeouts, rate limits, and upstream responses.
8. **Result handling:** Confirm that provider output is validated and errors are propagated correctly.

### :material-graph-outline: Request-to-tool diagnostic model

```mermaid
flowchart TD
    A["User request"] --> B["Validate input"]
    B --> C["Resolve intent"]
    C --> D["Select\n registered tool"]
    D --> E{"Authorized\n operation?"}
    E -- "No" --> F["Reject safely"]
    E -- "Yes" --> G["Validate\n arguments"]
    G --> H["Execute provider\n read"]
    H --> I["Validate result"]
    I --> J["Return response"]
    F --> K["Record safe \ndiagnostic context"]
    J --> K

    classDef input fill:#dbeafe,stroke:#2563eb,color:#172554
    classDef processing fill:#e0f2fe,stroke:#0284c7,color:#0c4a6e
    classDef decision fill:#fef3c7,stroke:#d97706,color:#78350f
    classDef rejected fill:#fee2e2,stroke:#dc2626,color:#7f1d1d
    classDef output fill:#dcfce7,stroke:#16a34a,color:#14532d

    class A,B input
    class C,D,G,H,I processing
    class E decision
    class F rejected
    class J,K output
```

The diagram represents the intended diagnostic model, not proof that every runtime path currently implements these exact stages.

!!! warning "Authorization failures are not ordinary retry conditions"
    Do not disable access checks, trust unvalidated model-generated confirmation flags, or automatically retry rejected operations with broader permissions. Investigate the authorization decision and correct the underlying defect if the rejection is unintended.

### :material-folder-search-outline: Evidence to collect

Capture the request correlation ID, workflow stage, selected tool identifier, validation outcome, authorization result, execution duration, and sanitized provider error where available.

Do not record raw access tokens, sensitive document contents, private email bodies, or other confidential payloads merely to make debugging easier.

## 8. HTTP errors and API behavior

Troubleshoot HTTP errors by identifying the specific route and its actual response contract. Do not assume that all services return the same error schema.

| Status or symptom | Common areas to inspect | Diagnostic action |
|---|---|---|
| `400 Bad Request` | Malformed input, validation rules | Compare the request with the endpoint's expected schema |
| `401 Unauthorized` | Missing, invalid, or expired credentials | Inspect authentication middleware and token validation |
| `403 Forbidden` | Role, resource permissions, policy enforcement | Verify the authorization decision |
| `404 Not Found` | Route prefix, endpoint path, resource identifier | Confirm the registered route and target resource |
| `409 Conflict` | Duplicate operation, conflicting state | Inspect current resource state and conflict handling |
| `422 Unprocessable Entity` | Request schema, required fields, field types | Inspect validation details and the submitted payload |
| `429 Too Many Requests` | Rate limits, quotas, request bursts | Check limiter configuration and retry guidance |
| `500 Internal Server Error` | Unhandled exceptions, dependency failures | Inspect server-side logs using the request correlation ID |
| `502` or `503` | Upstream availability, proxy configuration, overloaded service | Check gateway logs and the health of the upstream service |
| `504 Gateway Timeout` | Slow dependency, stalled worker, timeout mismatch | Trace request duration across service boundaries |

These are general HTTP troubleshooting guidelines. The observed status code and response body must be confirmed against the actual implementation.

### :material-shield-check: Reproduce a request safely

```bash
# Inspect an endpoint response without printing credentials
curl -sS -D - -o /dev/null \
  "http://localhost:<port>/<health_or_test_path>"
```

Replace the path with a known, appropriate endpoint in your environment. A `404` from `/` does not, by itself, prove that the service is unavailable; the application may not define a root route.

Avoid placing tokens directly in shell commands, where they may be captured in shell history or process information.

## 9. Docker and deployment failures

Inspect the complete path between the client, gateway, application, and dependencies before concluding that a deployment is unavailable.

### :material-clipboard-check-outline: Deployment checklist

- [ ] Confirm the intended image tag or application revision.
- [ ] Inspect container state, restart count, and recent logs.
- [ ] Verify environment-variable injection and required configuration.
- [ ] Check exposed ports, host mappings, and container networking.
- [ ] Confirm that health checks target valid application endpoints.
- [ ] Verify dependency availability and startup ordering.
- [ ] Inspect CPU, memory, disk, and connection limits.
- [ ] Confirm reverse-proxy and TLS configuration where applicable.
- [ ] Compare the deployed configuration with the expected environment.
- [ ] Re-run the relevant health and regression checks after recovery.

### :material-docker: Docker commands

```bash
# Check running and stopped containers
docker ps -a

# Inspect a container's recent output
docker logs --tail=200 <container_name>

# Inspect exit state and health information
docker inspect <container_name>

# Check resource consumption
docker stats --no-stream
```

Use these commands with the appropriate permissions. Container inspection can expose environment variables and other sensitive metadata; review output before sharing it.

## 10. Incident escalation

Escalate promptly through the organization's incident-response process when any of the following occurs:

- Suspected exposure of customer data, credentials, or confidential documents.
- An unauthorized operation or unexpected write operation.
- Suspected credential compromise or unexplained token activity.
- Persistent production unavailability or widespread service degradation.
- Repeated failures of authentication, authorization, or other security controls.
- Evidence of data corruption or unexplained changes to stored records.

For potential security incidents, prioritize containment and preservation of relevant evidence over routine debugging. Follow the established incident-response and credential-rotation procedures; do not independently delete logs or make destructive changes.

### :material-clipboard-check-outline: Incident handoff checklist

Include the following information where available:

| Field | Required information |
|---|---|
| Incident summary | Concise description of the observed failure |
| Impact | Affected users, services, operations, and duration |
| Environment | Development, staging, or production |
| Timeline | First observed occurrence and subsequent events, with timezone |
| Evidence | Sanitized logs, correlation IDs, relevant metrics |
| Recent changes | Deployment, configuration, migration, or dependency changes |
| Actions taken | Changes made, rollback status, and observed outcomes |
| Remaining risks | Unresolved impact, security concerns, and dependencies |
| Verification | Tests performed and evidence of recovery |

## 11. Resolution and preventive follow-up

An incident should not be considered resolved solely because an error disappears temporarily.

Before closing an issue:

1. Confirm that the original failure can no longer be reproduced under the same conditions.
2. Run relevant regression tests and verify affected service interactions.
3. Confirm authentication and authorization, and record whether the tested execution path is covered by the Chat confirmation gate or a separately verified server-side read-only control.
4. Record the root cause, corrective action, and verification evidence.
5. Add a regression test or monitoring improvement where appropriate.
6. Update this guide when the investigation reveals a recurring failure mode or a change to the supported architecture.

!!! success "Definition of recovery"
    Recovery is verified when the affected behavior works as expected, relevant regression checks pass, and no unresolved security or data-integrity concern remains. Document any outstanding limitations before closing the incident.
---

## :material-book-multiple-outline: Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      System components, service responsibilities, infrastructure boundaries, and inter-service communication.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore Architecture Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚖</span>
    <strong class="wl-doc-card__title">Threat Model</strong>
    <p class="wl-doc-card__description">
      Security threats, trust boundaries, authentication risks, authorization failures, and mitigation requirements.
    </p>
    <a class="wl-doc-card__link" href="../security/threat-model.md">
      Explore Threat Model <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">Read-Only Integration Test Plan</strong>
    <p class="wl-doc-card__description">
      Integration troubleshooting, verification scenarios, OAuth failures, authorization testing, and read-only enforcement.
    </p>
    <a class="wl-doc-card__link" href="../testing/read-only-integration-test-plan.md">
      Explore Read-Only Integration Test Plan <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">♞</span>
    <strong class="wl-doc-card__title">Quality Assurance &amp; Testing Strategy</strong>
    <p class="wl-doc-card__description">
      Regression testing, AI workflow validation, integration reliability, security testing, and release acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../testing/strategy.md">
      Explore Testing Strategy <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

---

*Maintenance note: Update this guide when verified incidents, architecture changes, or regression findings materially change the recommended diagnostic procedure. Documentation alone does not establish that a control or recovery procedure has been implemented or tested.*