---
title: Release Notes and Changelog
description: Verified WhiteLotusAI releases, security updates, compatibility requirements, and the roadmap for future multi-agent orchestration.
---

# :material-newspaper-variant-outline: Release Notes and Changelog

This document records notable WhiteLotusAI releases, including new capabilities, behavioral changes, bug fixes, security updates, compatibility requirements, and known limitations.

It also documents proposed future capabilities that may shape subsequent releases. Published release records and future roadmap items are maintained separately to distinguish verified implementation from planned development.

!!! info "Release documentation policy"
    Only include changes that have been merged and verified against the relevant implementation, test results, or release evidence. A planned feature is not a completed change, and documentation alone does not establish that a feature has been implemented.

## :material-list-status: Release status

| Field | Current policy |
|---|---|
| Project | WhiteLotusAI |
| Organization | Whitelotus Corporation |
| Current section | Unreleased |
| Published release records | No published release details established in this document |
| Verification standard | Merged changes supported by implementation or test evidence |
| Change traceability | Link to commits, merge requests, issues, or release records where available |

!!! warning "Unreleased changes"
    The **Unreleased** section is a staging area for verified changes intended for a future release. Do not use placeholder entries as evidence of completed work. When no verified changes are available, explicitly state that none are recorded.

## :material-book-open-variant: How to read this changelog

| Category | What it records |
|---|---|
| **Added** | New user-facing capabilities, APIs, integrations, or operational features |
| **Changed** | Updates to existing behavior, defaults, workflows, or interfaces |
| **Fixed** | Corrected defects and regressions |
| **Security** | Security fixes, authorization changes, vulnerability mitigations, and security-relevant configuration updates |
| **Deprecated** | Features or interfaces scheduled for removal |
| **Removed** | Features, APIs, or configuration options removed from a release |
| **Compatibility and migration** | Supported runtime versions, dependency changes, API compatibility, and migration requirements |
| **Known limitations** | Confirmed defects, restrictions, or unsupported scenarios that remain unresolved |

---

## :material-clock-outline: Unreleased

<small>Changes being prepared for the next release. This section is not a published release record.</small>

### :material-plus-circle: Added

- No verified additions recorded.

### :material-swap-horizontal-bold: Changed

- **2026-11-26 — Documentation source refresh:** Updated architecture, API, integration, configuration, database, security, deployment, and testing references to match the inspected repository. Corrected the six-provider catalogue (including Microsoft Teams `live: true`), Chat permission categories, direct provider mutation routes, RabbitMQ worker boundaries, and PostgreSQL/pgvector plus Redis memory ownership. Re-audited every provider OAuth declaration and corrected the documented Gmail, Calendar, Drive, Jira, Slack, and Teams scope inventories, including write-capable grants and the separate Gmail MCP and Slack user-token flows. A second source pass also corrected the full registered operation inventories and operation categories, model-driven LangGraph flow, separate REST/Chat rate limiters, upload-format limits, Node.js 24 frontend toolchain, Nginx TLS directives, current GitLab CI test-stage behavior, worker Makefile/entry-point mismatches, and test inventory. A further cross-check corrected the ORM class and Alembic paths/counts, documented the PostgreSQL/Redis/pending-action memory boundaries, removed references to non-existent per-provider handler modules, and recorded the stale test imports and root README/frontend-version discrepancy as verification findings. The RAG RabbitMQ HMAC verification default and placeholder-secret bypass are now called out as security limitations. A further shell-script credential scan identified hard-coded login credentials in four repository workflows; the scripts are flagged as unsafe to execute until sanitized, with no credential values reproduced. The audit also corrects a stale security description that treated current provider mutations as a future-phase possibility. The strict Zensical build was not run in this environment because package-index access was unavailable. Documentation-only change; no application behavior is changed by this patch.

### :material-wrench: Fixed

- No verified fixes recorded.

### :material-shield-lock: Security

- No verified security updates recorded.

### :material-alert-remove-outline: Deprecated

- No approved deprecations recorded.

### :material-delete-circle: Removed

- No verified removals recorded.

### :material-file-replace-outline: Compatibility and migration

- No verified compatibility or migration changes recorded.

### :material-alert-rhombus-outline: Known limitations

- Source inspection does not prove end-to-end runtime behavior or release readiness.
- User, Session, and RAG Compose port mappings do not correspond to HTTP listeners in their current entry points. Their Makefile `run` targets still attempt to launch Uvicorn applications, unlike the worker startup scripts.
- The GitLab `test` stage runs non-blocking Ruff commands and does not execute pytest; a successful pipeline is not a passing test report.
- The current code registers state-changing provider tools and Integrations HTTP operations. Chat confirmation is not global read-only enforcement.
- The REST gateway and Chat tool registry use separate Redis limiters; `.env.example` disables the REST limiter even though its source default is enabled.
- Nginx has a TLS 1.2/1.3 listener and Certbot renewal loop in production config, but certificate issuance, renewal success, and Nginx reload remain deployment verification tasks.
- Gmail token persistence still references a User-service HTTP path that is not served by the current User entry point.
- Direct Integrations HTTP routes expose state-changing operations; the Chat tool confirmation flow is not evidence of platform-wide read-only enforcement.
- Production certificate provisioning/renewal and meaningful application readiness checks require environment-level verification.

!!! TIP
    
    Update this section only when changes have been implemented, merged, and verified. Include references to the relevant issues, merge requests, commits, or test evidence whenever available.

---

## :material-telescope: Future roadmap

This section describes proposed capabilities under consideration for future WhiteLotusAI releases. These items are forward-looking implementation goals, not commitments to specific release dates.

Roadmap entries must remain separate from verified release notes until the relevant functionality has been implemented, reviewed, and verified.

### :material-hubspot: Multi-agent orchestration

**:material-target: Objective:** Evolve WhiteLotusAI toward a modular, multi-agent architecture that coordinates specialized agents, registered tools, and conditional workflows through controlled execution paths.

The intended architecture will support task decomposition, agent coordination, knowledge retrieval, conditional routing, workflow state management, observability, and human oversight while preserving existing authentication, authorization, security, and read-only integration requirements.

#### :material-compass-outline: Planned capabilities

| Capability | Intended behavior | Status |
|---|---|---|
| Specialized agents | Separate responsibilities for intent classification, planning, knowledge retrieval, integration operations, and response synthesis where appropriate | Planned |
| Visual workflow authoring | Provide a visual interface to define, inspect, and maintain multi-step AI workflows | Under consideration |
| Workflow orchestration | Coordinate sequential, conditional, and parallel execution of approved tasks | Planned |
| Agent-to-agent coordination | Pass validated outputs between agents through defined input and output contracts | Planned |
| Conditional routing | Select execution paths using validated intent, policy decisions, and execution results | Planned |
| Tool registry integration | Allow agents to discover and invoke only registered, authorized tools | Planned |
| Human approval gates | Provide review checkpoints for sensitive or policy-controlled workflows | Planned |
| Execution observability | Record workflow state, step outcomes, errors, latency, and traceable execution events | Planned |
| Recovery and retries | Define bounded retries, timeouts, failure propagation, and safe recovery behavior | Planned |
| Workflow versioning | Track workflow definition changes across environments and deployments | Planned |
| Resource management | Control concurrency, execution duration, and model or service resource consumption | Planned |

!!! warning "Security and implementation boundary"
    Multi-agent coordination must not bypass authentication, authorization, tool validation, or integration security boundaries. An agent must not independently grant permissions, fabricate successful tool results, or expand the approved capabilities of a registered integration.

    Existing read-only integration restrictions must remain enforced at the appropriate execution boundaries, regardless of which agent initiates a request.

### :material-hubspot: Proposed multi-agent execution model

The following diagram illustrates a conceptual future architecture. It is a design proposal, not a verified representation of the current runtime.

```mermaid
flowchart TD
    U["User request"] --> G["Authenticated\n API gateway"]
    G --> P["Policy\n and\n intent evaluation"]
    P --> O["Workflow\n orchestrator"]

    O -.-> L["Execution trace\n and\n audit events"]

    O --> PL["Planning agent"]
    PL --> R{"Select\n execution path"}

    R --> I["Integration agent"]
    I --> T["Registered tool\n and\n authorization\n checks"]
    T --> V 

    R --> K["Knowledge\n retrieval\n agent"]
    K --> V["Validate agent\n outputs"]
    
    R --> A["Specialist\n analysis\n agent"]
    A --> V

    V --> D{"Policy\n and\n result checks"}
    D -- "Rejected\n or\n failed" --> E["Controlled\n failure\n handling"]
    E --> F

    D -- "Additional work required" --> O
    
    D -- "Complete" --> S["Response\n synthesis"]
    S --> F["Final response"]

    T -.-> L
    E -.-> L

    classDef boundary fill:#e8eaf6,stroke:#5c6bc0,color:#20254a
    classDef orchestration fill:#ede7f6,stroke:#7e57c2,color:#311b5d
    classDef agent fill:#e0f2f1,stroke:#00897b,color:#004d40
    classDef decision fill:#fff3e0,stroke:#ef9a35,color:#5c3510
    classDef audit fill:#eceff1,stroke:#607d8b,color:#263238

    class U,G,P boundary
    class O,PL,S orchestration
    class K,I,A,T,V agent
    class R,D decision
    class L audit
```

The proposed model separates orchestration from individual agent responsibilities. The orchestrator controls task execution, while policy enforcement and tool authorization remain independent security boundaries.

#### :material-transit-connection-variant: Proposed implementation phases

| Phase | Focus | Expected outcome |
|---|---|---|
| Phase 1 — Architecture | Define agent responsibilities, execution contracts, workflow state, and trust boundaries | Reviewed architecture specification |
| Phase 2 — Orchestration foundation | Implement task routing, workflow execution, bounded retries, timeouts, and error handling | Testable orchestration foundation |
| Phase 3 — Agent and tool integration | Connect specialized agents to the approved tool registry and knowledge retrieval layer | Controlled agent execution |
| Phase 4 — Workflow authoring | Evaluate visual workflow authoring, validation, versioning, and deployment | Maintainable workflow definitions |
| Phase 5 — Governance and observability | Add execution tracing, audit events, policy enforcement, and operational metrics | Observable and reviewable workflows |
| Phase 6 — Verification and rollout | Test authorization, isolation, recovery, concurrency, and resource consumption | Evidence-based release decision |

These phases are provisional. Their order, scope, and acceptance criteria may change following architecture review and implementation experiments.

#### :material-pillar: Design principles

- **Explicit execution contracts:** Define inputs, outputs, responsibilities, and failure semantics for every agent and workflow step.
- **Least privilege:** Grant agents only the capabilities required for their assigned tasks.
- **Independent policy enforcement:** Do not rely solely on a language model or agent to decide whether an operation is authorized.
- **Bounded execution:** Limit retries, execution duration, recursion, parallelism, and resource consumption.
- **Traceability:** Maintain appropriate execution identifiers and structured logs without exposing secrets or unnecessary sensitive content.
- **Recoverability:** Handle partial failures, timeouts, and duplicate execution safely.
- **Incremental adoption:** Preserve existing interfaces and working capabilities unless an approved change explicitly requires otherwise.
- **Evidence-based delivery:** Promote roadmap items into release notes only after implementation and verification.

#### :material-clipboard-check-outline: Roadmap acceptance criteria

Before a multi-agent capability is considered ready for release, verify that:

- [ ] Agent responsibilities and execution contracts are documented.
- [ ] Authentication and authorization are enforced at the appropriate boundaries.
- [ ] Agents can invoke only approved, registered tools.
- [ ] Read-only integration restrictions cannot be bypassed through agent routing.
- [ ] Invalid outputs, timeouts, and partial failures are handled safely.
- [ ] Retries, parallel execution, and resource consumption are bounded.
- [ ] Execution events are traceable without unnecessarily exposing sensitive data.
- [ ] Automated tests and relevant integration tests have passed.
- [ ] Deployment, configuration, monitoring, and rollback requirements are documented.

These are proposed acceptance criteria; they do not imply that the capabilities or tests currently exist.

### :material-school-outline: Promotion from roadmap to release

A roadmap item may be moved into **Unreleased** only after the relevant implementation has been completed and merged, acceptance criteria have been verified, and the release description is supported by evidence.

Until those conditions are met, the roadmap remains a planning record and must not be interpreted as a delivery commitment.

---

## :material-book-check-outline: Published releases

Published releases must appear in reverse chronological order, with the newest release first.

### :material-history: Release history

| Version | Release date | Summary | Release notes |
|---|---|---|---|
| No published release entries recorded | — | No release details established in this document | — |

Update this table when a release has been formally published. Do not infer a version number or release date from a branch name, commit date, deployment, or documentation update.

## :material-form-select: Release entry template

Copy this template when documenting a new release. Replace the placeholders with verified information and remove sections that genuinely do not apply.

```markdown
## :material-calendar-range: [vX.Y.Z] — YYYY-MM-DD

**:material-list-status: Status:** Published  
**:material-account-tie-crown: Release owner:** [Name or team]
**:material-source-commit: Release commit:** [Commit SHA or link]

### :material-text-box-check-outline: Summary

Briefly describe the purpose and impact of this release.

### :material-plus-circle: Added

- [New capability] ([issue or merge request])

### :material-swap-horizontal-bold: Changed

- [Behavioral change and its impact] ([issue or merge request])

### :material-wrench: Fixed

- [Defect corrected and affected component] ([issue or merge request])

### :material-shield-lock: Security

- [Security improvement and relevant advisory, if public]

### :material-alert-remove-outline: Deprecated

- [Feature or configuration scheduled for removal]

### :material-delete-circle: Removed

- [Removed capability or interface]

### :material-file-replace-outline: Compatibility and migration

- **Runtime requirements:** [Verified versions]
- **Configuration changes:** [New or modified variables]
- **Database changes:** [Migration requirements, if applicable]
- **Integration changes:** [Provider or permission changes]
- **Breaking changes:** [Explicitly state none, or describe them]

### :material-alert-rhombus-outline: Known limitations

- [Confirmed remaining limitation and workaround, if available]

### :material-arrow-up-circle-outline: Upgrade procedure

1. [Backup or preparation step]
2. [Deployment and migration step]
3. [Post-deployment verification step]

### :material-backup-restore: Rollback considerations

Describe the supported rollback procedure and any database, schema, token, or configuration constraints.

### :material-file-certificate: Verification evidence

- **Tests:** [Executed test suites and results]
- **Implementation:** [Commit, merge request, or source reference]
- **Deployment:** [Environment and verification record, if applicable]

### :material-bookshelf: References

- [Issue or merge request]
- [Commit or release record]
```

## :material-clipboard-text-play-outline: Release preparation workflow

Use the following workflow to keep release notes consistent with engineering and deployment practices.

```mermaid
flowchart TD
    A["Collect\n merged changes"] --> B["Review\n implementation\n and\n scope"]
    B --> C["Verify tests\n and\n release evidence"]
    C --> D{"Evidence\n sufficient?"}

    D -- "No" --> E["Investigate\n or\n mark as\n unverified"]
    E --> B

    D -- "Yes" --> F["Draft categorized\n release notes"]
    F --> G["Review\n compatibility\n and\n security impact"]
    G --> H["Approve\n and\n publish release"]
    H --> I["Archive\n release record\n and\n references"]

    classDef input fill:#e8eaf6,stroke:#5c6bc0,color:#20254a
    classDef review fill:#fff3e0,stroke:#ef9a35,color:#5c3510
    classDef verified fill:#e0f2f1,stroke:#00897b,color:#004d40
    classDef publish fill:#ede7f6,stroke:#7e57c2,color:#311b5d

    class A,E input
    class B,C,D,G review
    class F,H,I verified
```

The workflow describes the expected release process. It does not assert that a particular release has completed these steps.

## :material-checkbox-multiple-marked-outline: Release quality checklist

Before publishing a release entry, confirm the following.

- [ ] All included changes are merged into the intended release baseline.
- [ ] Descriptions accurately reflect implemented behavior.
- [ ] Automated test results and relevant verification evidence are available.
- [ ] Security-sensitive changes have been reviewed appropriately.
- [ ] Breaking changes and configuration requirements are clearly identified.
- [ ] Database migrations and integration permission changes are documented where applicable.
- [ ] Known limitations are confirmed and not merely speculative.
- [ ] Links to issues, merge requests, commits, and advisories are valid.
- [ ] Upgrade and rollback guidance reflects the actual deployment procedure.
- [ ] The version, release date, and release owner have been confirmed.
- [ ] Documentation reflects the release that is actually being published.

## :material-numeric-3-box-multiple-outline: Versioning and change classification

When semantic versioning is adopted for a release, use the following convention consistently.

| Version component | Intended use |
|---|---|
| **MAJOR** | Incompatible changes to supported public interfaces or behavior |
| **MINOR** | Backward-compatible capabilities or functionality |
| **PATCH** | Backward-compatible fixes and maintenance changes |

For example, `1.4.2` identifies major version 1, minor version 4, and patch version 2. This is an illustrative example, not a statement that WhiteLotusAI has adopted or published that version.

Do not assign version numbers mechanically. Evaluate the impact on documented APIs, integrations, configuration, data migrations, and user workflows before deciding whether a change is breaking.

## :material-account-wrench-outline: Maintenance and ownership

- **Engineering:** Supply accurate change descriptions and supporting implementation or test references.
- **Security reviewers:** Validate security-related release statements and disclosure constraints.
- **Release owner:** Confirm version, publication date, compatibility information, and release readiness.
- **Documentation maintainers:** Keep this changelog aligned with the published release and relevant operational documentation.

Update this document as part of the release process rather than reconstructing changes retrospectively.

---

*Documentation principle: release notes describe verified product behavior; roadmap entries describe intended future capabilities. Neither should substitute for implementation evidence, test results, or deployment verification.*
