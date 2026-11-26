---
title: Documentation Audit and Governance
description: Audit findings, evidence requirements, remediation priorities, and governance standards for WhiteLotusAI documentation.
tags:
  - governance
  - documentation
  - audit
  - quality-assurance
---

# :material-text-box-search-outline: Documentation Audit and Governance

This document establishes the audit baseline, verification requirements, outstanding investigation items, and maintenance process for WhiteLotusAI documentation.

It helps the engineering team maintain documentation that is accurate, traceable to the implementation, security-conscious, and suitable for ongoing beta development.

## :material-clipboard-text-search-outline: Audit overview

| Attribute | Details |
|---|---|
| **Audit scope** | Architecture, application services, infrastructure, security, configuration, and documentation quality |
| **Audit type** | Expanded source-inspected documentation refresh |
| **Documentation generator** | Zensical |
| **Overall status** | Expanded source review completed; runtime and test verification remain outstanding |
| **Latest reported build** | Not run in this review; Zensical could not be installed because package-index access was unavailable |
| **Production verification** | Pending |
| **Audit owner** | To be assigned |
| **Next review** | Before the next beta release or significant deployment change |

!!! warning "Audit status and limitations"

    This is an expanded source-inspected documentation review, not a certification of production readiness, security compliance, or end-to-end operation.

    A successful documentation build confirms that the documentation can be generated under the configuration used for that build. It does not prove that application services, integrations, security controls, or deployment procedures work correctly. The strict build was not run during this review because the environment could not retrieve the Zensical dependency from the package index.

## 1. Purpose and scope

The audit covers the following areas:

- Architecture and service responsibilities.
- Data flow and inter-service communication.
- Database and infrastructure documentation.
- Docker deployment and configuration.
- Security and credential management.
- Verification evidence and documentation quality.
- Outstanding engineering questions that affect documentation accuracy.

The audit register records observations and follow-up actions. Findings must remain open until the relevant evidence supports closure, remediation, or an explicitly documented deferral.

## 2. Audit principles

All documentation and audit findings must follow these principles.

1. **Evidence before claims.** Every implementation-specific statement must be supported by source code, configuration, a test result, or another identified source.
2. **Separate observation from conclusion.** A configured port, declared route, or health check does not prove that the corresponding behavior works.
3. **Preserve uncertainty.** Mark unresolved behavior as pending verification rather than filling gaps with assumptions.
4. **Distinguish documentation from remediation.** Recording a problem does not mean it has been fixed.
5. **Protect sensitive information.** Audit records must not contain actual credentials, tokens, encryption keys, or other secrets.
6. **Track security risks responsibly.** A potential misconfiguration is an investigation item, not proof of an exploit.
7. **Maintain traceability.** Findings should identify the relevant file, component, verification method, and follow-up action.
8. **Review changes continuously.** Documentation must evolve alongside the implementation.

## 3. Documentation scope and status

The following pages form the initial documentation baseline.

| Document | Path | Current status |
|---|---|---|
| Architecture Overview | `docs/architecture/overview.md` | Drafted; source-inspected baseline |
| System Design | `docs/architecture/system-design.md` | Drafted; source-inspected baseline |
| Data Flow | `docs/architecture/data-flow.md` | Drafted; source-inspected baseline |
| Database Architecture | `docs/architecture/database.md` | Drafted; source-inspected baseline |
| Docker Deployment | `docs/deployment/docker.md` | Drafted; source-inspected baseline |
| Configuration Reference | `docs/engineering/configuration.md` | Drafted; source-inspected baseline |
| Documentation Audit | `docs/governance/documentation-audit.md` | Active audit register |

No successful strict Zensical build result is available for the current documentation revision. Earlier build reports, if any, apply only to the documentation state at the time of those runs and must not be treated as current validation.

Each page's technical status must be upgraded only after its claims have been reviewed against the relevant implementation and, where necessary, verified through tests or runtime evidence.

## 4. Audit status definitions

Use the following statuses consistently throughout the audit register.

| Status | Meaning |
|---|---|
| **Not started** | Work has not begun. |
| **In progress** | Investigation or implementation is underway. |
| **Drafted** | Documentation exists but requires further verification. |
| **Verified** | The stated behavior has been checked against the relevant source or configuration. |
| **Tested** | The specified test has been executed and its result recorded. |
| **Remediation required** | A confirmed issue needs correction. |
| **Verification required** | Evidence is insufficient to establish the expected behavior or condition. |
| **Blocked** | Verification cannot proceed because a dependency or decision is missing. |
| **Deferred** | Work has been intentionally postponed with a documented reason. |

!!! note "Verification is not testing"

    **Verified** and **Tested** describe different kinds of evidence. Source inspection may establish that a route is declared, while a runtime test is needed to establish that the route is reachable and behaves as expected.

    A finding may require both source verification and runtime testing before closure.

## 5. Findings register

The following findings are based on repository observations recorded during the initial documentation review. They are investigation and verification items, not declarations that every identified condition is exploitable or that remediation has been implemented.

### 5.1 Deployment and configuration

| ID | Finding | Evidence area | Required follow-up | Status |
|---|---|---|---|---|
| AUD-001 | Some application health checks test for a Python process rather than actual service readiness. | Local Compose health checks | Replace or supplement process checks with meaningful readiness checks. | Remediation required |
| AUD-002 | Nginx source configuration defines HTTP and HTTPS server blocks, TLS 1.2/1.3, redirect handling, and proxy locations; certificate provisioning and renewal are not demonstrated by configuration alone. | `docker-compose.prod.yaml`, `nginx/nginx.conf` | Verify deployed certificate files, Certbot execution, renewal scheduling, and external TLS behavior. | Verification required |
| AUD-003 | Session, RAG, and User entry points start RabbitMQ consumers; Compose still declares port mappings and settings contain HTTP URL defaults for these workers. | Service entry points, Compose files, `settings.py`, proxy/client callers | Remove unused mappings or implement and verify an HTTP listener; resolve callers that target worker URLs over HTTP. | Remediation required |
| AUD-004 | The frontend has a localhost API fallback. | `frontend/src/lib/api.ts` | Verify the API URL used by each environment and the frontend build process. | Verification required |
| AUD-005 | The RAG service is configured to run as root in the inspected Compose files. | `docker-compose.yaml`, `docker-compose.prod.yaml` | Assess filesystem permissions and adopt a non-root execution model where feasible. | Remediation required |
| AUD-006 | Local Compose includes development credentials. | `docker-compose.yaml` | Ensure production credentials are separate and local defaults cannot be deployed unintentionally. | Verification required |
| AUD-007 | Application startup dependencies include conditions that do not guarantee full readiness. | Compose dependency declarations | Test dependency startup, recovery, and failure behavior. | Verification required |

### 5.2 Application integration and communication

| ID | Finding | Evidence area | Required follow-up | Status |
|---|---|---|---|---|
| AUD-008 | Gmail token persistence uses a User-service HTTP endpoint, but the current User entry point starts a RabbitMQ worker and does not mount an HTTP application. | `integrations/package/app/managers/gmail_client.py`, User entry point | Implement a reachable persistence interface or change the caller to the supported worker contract; verify token save and refresh flows. | Remediation required |
| AUD-009 | An OAuth-related HTTP router exists in the User codebase but is not mounted by the current RabbitMQ-only User entry point. | User application entry point and OAuth token handler | Confirm whether the router is obsolete or should be served by a separate application; align callers and route ownership. | Remediation required |
| AUD-010 | The Chat service uses permissive wildcard CORS settings together with credentials. | `chat/package/app/main.py` | Review browser-origin requirements and define an explicit, tested origin policy. | Remediation required |
| AUD-011 | Integrations uses wildcard CORS origins. | `integrations/package/app/main.py` | Confirm the intended browser-access model and restrict origins where appropriate. | Verification required |
| AUD-012 | The REST API uses a catch-all proxy router after explicitly included routers. | REST API application and proxy modules | Test route precedence, authentication boundaries, and forwarding behavior. | Verification required |
| AUD-013 | RabbitMQ RPC request/reply behavior is central to worker communication. | Shared communication implementation | Test correlation IDs, reply queues, timeouts, reconnection, and worker failure scenarios. | Verification required |

### 5.3 Credentials and repository history

| ID | Finding | Evidence area | Required follow-up | Status |
|---|---|---|---|---|
| AUD-014 | The repository history has contained actual-looking LLM API keys in an example environment file. | `.env.example` and Git history | Identify affected credentials, revoke or rotate them as appropriate, and review exposure. | Remediation required |
| AUD-015 | An OAuth client JSON file was historically tracked in Git. | Repository history and current Git status | Rotate or replace affected credentials as appropriate and review reachable history. | Remediation required |
| AUD-016 | Deleting a credential file or adding it to `.gitignore` does not remove historical copies. | Git history and ignore rules | Verify current tracking, rotate exposed credentials, and evaluate history cleanup. | Verification required |
| AUD-017 | The current configuration inventory is not yet exhaustive. | Application settings and Compose files | Complete a variable-by-variable inventory with ownership and validation rules. | In progress |

### 5.4 Integration OAuth scope inventory

| ID | Finding | Evidence area | Required follow-up | Status |
|---|---|---|---|---|
| AUD-018 | The current provider OAuth requests contain write-capable permissions alongside individual read scopes: Gmail requests compose, modify, and full-mailbox access; Calendar requests `calendar.events`; Drive requests the broad `drive` scope; Jira requests `write:jira-work`; Slack requests `chat:write` and `channels:join`; Teams requests message/chat write permissions. | `integrations/package/app/handlers/integration_handlers.py`, `integrations/package/app/mcp/oauth.py`, `chat/package/app/plugins/teams/plugin.py` | Review the complete requested and actually granted scopes for each flow. A `*.readonly` scope in the same request does not constrain a broader scope. Implement and test the approved operation allowlist separately from OAuth consent. | Remediation required |
| AUD-019 | Several diagrams and feature descriptions represented intent classification as a separate LangGraph node. The current graph registers `load_context`, `agent_loop`, and `llm`; natural-language decisions and repeated model/tool iterations occur inside `agent_loop`. | `chat/package/app/agent/graph.py`, `nodes.py`, `agent_loop.py`, `respond.py` | Keep diagrams aligned to the three graph nodes and describe model-driven tool selection inside the agent loop; retain separate authorization/approval enforcement before provider dispatch. | Documentation corrected; runtime testing required |
| AUD-020 | Two independent Redis limiters exist. REST limits authenticated `POST /api/chat/stream` with a sorted-set sliding window; Chat limits each tenant/user/plugin/tool with a counter and 60-second TTL. The `.env.example` disables the REST limiter while the REST settings default enables it. | `rest_api/package/app/api/proxy.py`, REST settings, `chat/package/app/plugins/ratelimit.py`, Chat settings, `.env.example` | Verify effective deployment values, threshold behavior, tenant isolation, Redis-down behavior, and that direct Integrations routes are not incorrectly assumed to be covered by the Chat tool limiter. | Verification required |
| AUD-021 | The GitLab `test` stage runs Ruff only; each Ruff invocation is non-blocking because it is followed by `|| true`. The pipeline does not run pytest or the service Makefile `test` targets. | `.gitlab-ci.yml`, service Makefiles | Add blocking lint and test jobs or maintain an independently recorded test gate before production releases. | Remediation required |
| AUD-022 | Dockerfiles contain HTTP health checks for some components, but Session and RAG entry points are RabbitMQ workers without HTTP apps; Compose overrides several image health checks with process-presence checks. Process checks do not prove message-consumer readiness. | Service Dockerfiles, `docker-compose.yaml`, `docker-compose.prod.yaml`, worker entry points | Align image and Compose health checks with the actual process model and measure dependency/consumer readiness where required. | Remediation required |
| AUD-023 | The Session, User, and RAG Makefiles still declare Uvicorn `package.app.main:app` run targets, but their current module entry points run RabbitMQ worker loops. | `session/Makefile`, `user/Makefile`, `rag/Makefile`, respective `config/run.sh` and `package/app/main.py` | Correct the Makefile targets or document the container startup scripts as the supported worker launch path. | Remediation required |
| AUD-024 | The previous test inventory undercounted service and repository test modules and included a root `test_gmail.sh` path that is not present in this checkout. The current scan finds 70 `test_*.py` modules and five standalone shell test scripts. | Service `package/tests/`, `tests/`, `plugin/test_mcp.sh` | Reconcile inventory counts when files change and distinguish file discovery from executed/passing tests. | Documentation corrected |
| AUD-025 | The frontend setup guide cited Node.js 22, while `.nvmrc` and all frontend Docker stages use Node.js 24. The Docker page also described HTTPS directives as absent although Nginx has a TLS server block. | `frontend/.nvmrc`, `frontend/Dockerfile`, `frontend/package.json`, `nginx/nginx.conf`, production Compose | Keep runtime versions and TLS descriptions aligned with source; validate the actual certificate and renewal/reload behavior in deployment. | Documentation corrected; runtime testing required |
| AUD-026 | The schema page omitted the source-declared upload extension list, legacy binary formats, archive limits, and default 20 MB upload limit. | `rest_api/package/app/document_extractor.py`, REST settings | Recheck the upload-size environment value and Nginx body limit together for each deployment. | Documentation corrected |
| AUD-027 | The root README claims Next.js 14 / React 18 and Node.js 20+, while the frontend package, `.nvmrc`, and Dockerfile declare Next.js 16.4.6, React 19, and Node.js 24. The README also describes an older frontend/runtime baseline. | `README.md`, `frontend/package.json`, `frontend/.nvmrc`, `frontend/Dockerfile` | Update the root README in a separately authorized source-documentation change; keep version-specific guidance aligned with package and image declarations. | Open; outside this docs-only patch scope |
| AUD-028 | Repository-level tests import `package.app.agent.dag_runtime`, `plan_ir`, `plan_repair`, `planner`, `planner_provider_policy`, and `time_service`, but the inspected checkout contains no matching module files or package directories. The 70-file inventory therefore does not prove that every test can be imported or collected. | `tests/`, `chat/package/app/agent/` | Reconcile the intended source/test revision and restore, replace, or remove stale imports; record actual pytest collection and execution results separately. | Verification required |
| AUD-029 | Earlier Gmail, Jira, and Slack documentation referenced provider handler modules that are absent from this checkout; the actual provider route declarations are centralized in `integration_handlers.py`. | `integrations/package/app/handlers/integration_handlers.py`, provider integration pages | Keep all provider source references aligned to the centralized handler module and recheck route registration when handlers are refactored. | Documentation corrected |
| AUD-030 | RAG message HMAC verification is warn-and-accept by default because `RAG_SIG_REQUIRED=false`; a blank or placeholder `INTERNAL_SECRET` causes the verifier to accept messages without checking the signature even when enforcement is enabled. | `rag/package/app/main.py`, `rag/package/app/settings.py`, `sharedlib/sharedlib/security.py` | Supply a non-placeholder shared secret, enable `RAG_SIG_REQUIRED`, and verify that missing and invalid signatures are rejected before treating RAG message authentication as enforced. | Remediation required |
| AUD-031 | Four repository shell workflows contain hard-coded login credentials. Their validity has not been established; the scripts can authenticate against configured application services and should not be run as checked in. | `tests/test_plugin_connections.sh`, `tests/test_e2e_plugin_connect.sh`, `tests/test_gcal.sh`, `tests/connect_google_cal.sh` | Remove embedded credential literals, load dedicated test credentials securely from the environment, isolate all target services, and rotate any credential that may remain valid. | Remediation required |


!!! danger "OAuth scope names do not establish a read-only connection"

    The provider handlers request combined scope sets. The documentation now records those complete declarations, including separate Gmail MCP OAuth scopes and Slack bot/user-token scopes. This is source inspection of requested permissions; actual grants on existing connections and tenant consent still require runtime inspection.

!!! danger "Credential exposure requires independent assessment"

    Historical exposure findings must be assessed even if the files have since been deleted.

    A potentially exposed credential must not be considered safe solely because it is absent from the current working tree or ignored by Git. Confirm appropriate revocation or rotation with the credential provider and assess the exposure.

    Never place actual credential values, secret contents, private keys, or unredacted environment dumps in this register.

## 6. Prioritization and remediation workflow

The following sequence is the recommended investigation order. It is not a substitute for a formal security risk assessment or incident-response process.

### 6.1 Priority 1 — Credential exposure and production security

- Investigate and rotate potentially exposed credentials.
- Confirm that production secrets are supplied securely.
- Verify the intended public network exposure.
- Resolve the HTTPS configuration gap before representing the deployment as HTTPS-ready.
- Review permissive CORS configuration.
- Assess container privileges.

### 6.2 Priority 2 — Runtime correctness

- Verify the User OAuth token persistence path.
- Resolve mismatches between HTTP service URLs and actual service entry points.
- Improve readiness checks.
- Test RabbitMQ worker communication and failure recovery.
- Verify frontend API URL handling.

### 6.3 Priority 3 — Documentation completeness

- Complete the environment-variable inventory.
- Verify database initialization, migrations, and persistence procedures.
- Add evidence for runtime and integration tests.
- Review the remaining documentation pages for accuracy and consistency.
- Define the documentation release and review process.

### 6.4 Audit lifecycle

The following workflow describes the expected lifecycle of an audit finding.

```mermaid
flowchart TD
    A["Identify finding"] --> B["Collect source\n or\n configuration\n evidence"]
    B --> C["Assess impact\n and\n priority"]
    C --> D["Assign owner\n and\n follow-up"]
    D --> E["Implement\n remediation\n or\n investigate"]
    E --> F["Verify the change"]
    F --> G{"Acceptance\n criteria met?"}
    G -- "No" --> E
    G -- "Yes" --> H["Record evidence\n and\n update status"]
    H --> I["Close, defer,\n or\n continue\n monitoring"]

    classDef evidence fill:#e8f1ff,stroke:#4678b8,color:#172b4d
    classDef action fill:#e5f5ed,stroke:#398568,color:#143d2c
    classDef decision fill:#fff0d9,stroke:#b98235,color:#55370d
    classDef terminal fill:#eee8ff,stroke:#8065b0,color:#33234f

    class A,B evidence
    class C,D,E,F action
    class G decision
    class H,I terminal
```

The diagram is a process model, not evidence that any particular finding has been resolved.

## 7. Verification evidence requirements

Every finding must contain enough evidence for another engineer to reproduce or independently review the conclusion.

### 7.1 Source-based findings

Record the following information:

- Relevant repository path.
- Configuration key, function, route, or code section.
- Observation made and its technical implications.
- Verification date.
- Reviewer, where applicable.
- Follow-up action and current status.

### 7.2 Runtime findings

In addition to source evidence, record:

- Environment tested, such as local, staging, or production.
- Command or test procedure.
- Expected behavior.
- Observed result.
- Relevant logs or test output, with secrets removed.
- Final outcome: passed, failed, or blocked.

!!! warning "Closure requires evidence"

    Do not mark a finding as resolved solely because a code change has been committed. Verify the relevant behavior after the change and record the result.

### 7.3 Evidence record template

Use the following template when recording a new finding or updating an existing one.

| Field | Required information |
|---|---|
| Finding ID | Unique identifier, such as `AUD-018` |
| Observation | Concise, evidence-based description |
| Evidence | File path, configuration reference, test result, or sanitized log |
| Environment | Environment in which verification occurred |
| Owner | Assigned person or team |
| Priority | Relative remediation urgency |
| Action | Required investigation, fix, or verification |
| Status | One of the defined audit statuses |
| Last reviewed | Date of the latest evidence review |
| Closure evidence | Verification result and reference, when applicable |

## 8. Recommended verification commands

Run repository commands from the appropriate project root. Review output before sharing it, especially when configuration files or environment variables may contain secrets.

### 8.1 Documentation build

```bash
cd WhitelotusAI_docs

zensical build --clean --strict
git diff --check
```

These commands check documentation generation and Git whitespace errors. They do not test application behavior.

### 8.2 Docker Compose validation

```bash
docker compose -f docker-compose.yaml config --quiet

docker compose -f docker-compose.prod.yaml config --quiet
```

The production validation may require the appropriate environment variables.

The `--quiet` flag avoids printing the fully rendered Compose configuration, which may contain sensitive values. Still, review the validation environment and avoid publishing secrets from command output or logs.

A successful configuration check does not establish that the containers start, dependencies become ready, or application endpoints work.

### 8.3 Repository state and change review

```bash
git status --short
git diff --check
git diff --stat
```

Use these commands to review outstanding changes, whitespace errors, and change scope. Do not discard unrelated work while cleaning up documentation.

### 8.4 Tracked credential-related paths

```bash
git ls-files -- \
  .env \
  .env.compose \
  .env.example \
  frontend/.env.local \
  frontend/.env.local.example
```

This command lists matching tracked paths. It does not inspect Git history or establish that credentials are safe.

A broader history review may be necessary when credentials were previously committed. Coordinate history rewriting with repository maintainers because rewriting shared history can disrupt collaborators and does not revoke credentials.

## 9. Documentation acceptance criteria

Use the following checklist before approving a documentation change.

- [ ] The page purpose and scope are clear.
- [ ] Implementation-specific statements have identifiable evidence.
- [ ] Terminology agrees with the repository.
- [ ] Paths, service names, and configuration references are correct.
- [ ] Diagrams agree with the documented architecture.
- [ ] Unknowns and limitations are explicitly identified.
- [ ] Secrets and other sensitive values are excluded.
- [ ] Links to related pages resolve.
- [ ] The strict documentation build succeeds.
- [ ] Changes have been reviewed for accidental unrelated edits.

A page should be marked **Verified** only after its claims have been checked against the relevant implementation. Claims about operational behavior require appropriate runtime evidence.

## 10. Ongoing documentation governance

### 10.1 Ownership

Assign an owner for each major documentation area.

| Area | Suggested owner |
|---|---|
| Architecture | Technical lead or architecture owner |
| API and application services | Backend engineering owner |
| Frontend | Frontend engineering owner |
| Infrastructure and deployment | DevOps or platform owner |
| Security findings | Designated security reviewer |
| Documentation build and navigation | Documentation maintainer |

These are recommended responsibilities. Actual ownership must be assigned by the project team.

### 10.2 Change management

When a code or configuration change affects documented behavior:

1. Identify affected documentation pages.
2. Update the relevant technical explanation and diagrams.
3. Review linked pages for consistency.
4. Run the strict documentation build.
5. Review the diff for unrelated changes and accidental secret exposure.
6. Record any newly discovered audit findings.
7. Obtain the required review before merging.

Documentation should be reviewed alongside the implementation change rather than postponed until the end of a release.

### 10.3 Review cadence

Use these review triggers:

- **Every relevant pull request:** Update affected documentation.
- **Every beta release:** Review architecture, configuration, deployment, and known issues.
- **After a security incident or credential exposure:** Review security guidance and affected integration documentation.
- **After infrastructure changes:** Revalidate service addresses, ports, health checks, persistence, and deployment procedures.
- **Periodically:** Reassess unresolved findings and remove obsolete documentation.

Set a formal recurring review interval once the project establishes its release and maintenance cadence.

## 11. Audit completion record

### Documentation content refresh — 2026-11-26

The documentation was reconciled with the inspected repository snapshot. The refresh corrected the service topology and port interpretation, REST API route groups, provider catalogue status, direct integration mutation exposure, Chat permission/confirmation categories, PostgreSQL/pgvector configuration, Redis working-memory versus durable-memory ownership, and Nginx source configuration. The deeper review also identified hard-coded login credentials in four shell workflows, corrected the current documentation-build status, and corrected a stale description that implied provider mutations were only a future-phase concern. This is a source-based documentation update; it is not a runtime verification or security certification. See the changelog entry dated 2026-11-26.

!!! warning "Remaining implementation verification"

    The configured User, Session, and RAG HTTP URL discrepancies, Gmail token-persistence path, direct integration mutation enforcement, hard-coded shell-test credentials, runtime TLS certificate lifecycle, and production health/readiness behavior remain verification or remediation items.


Maintain a concise record for each audit cycle. Update it only when new evidence is available.

| Field | Value |
|---|---|
| Audit scope | WhiteLotusAI beta documentation and inspected repository configuration |
| Audit type | Expanded source-inspected documentation refresh |
| Documentation generator | Zensical |
| Latest reported build result | Not run during this review; Zensical dependency installation was blocked by unavailable package-index access |
| Application integration tests | Not established by the documentation build |
| Production deployment verification | Pending |
| Security remediation verification | Pending for applicable findings |
| Audit owner | To be assigned |
| Next review | Before the next beta release or significant deployment change |

The current review has no successful strict-build result to report. Earlier build records, if any, are historical and do not prove that this revision builds or that the application or production deployment is operational.

## :material-book-multiple-outline: Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      System architecture, service responsibilities, component boundaries, and inter-service communication.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore Architecture Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">♞</span>
    <strong class="wl-doc-card__title">Quality Assurance &amp; Testing Strategy</strong>
    <p class="wl-doc-card__description">
      Testing standards, verification evidence, regression coverage, security testing, and release acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../testing/strategy.md">
      Explore Testing Strategy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🛡</span>
    <strong class="wl-doc-card__title">Security Overview</strong>
    <p class="wl-doc-card__description">
      Security objectives, trust boundaries, credential protection, access controls, and security verification requirements.
    </p>
    <a class="wl-doc-card__link" href="../security/overview.md">
      Explore Security Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚖</span>
    <strong class="wl-doc-card__title">Threat Model</strong>
    <p class="wl-doc-card__description">
      Identified security threats, risk scenarios, mitigation requirements, and outstanding security verification activities.
    </p>
    <a class="wl-doc-card__link" href="../security/threat-model.md">
      Explore Threat Model <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

**The objective is not to make the project appear complete. It is to make its actual state understandable, testable, and maintainable.**
