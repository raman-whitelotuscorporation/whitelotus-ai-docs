---
title: Security Overview
description: WhiteLotusAI security objectives, trust boundaries, read-only integration requirements, credential protection, and verification criteria.
---

# :material-shield-home: Security Overview

WhiteLotusAI combines AI orchestration with enterprise integrations that may access confidential emails, documents, calendar events, issues, and collaboration data. Security must therefore be enforced by trusted application components rather than delegated to the AI model or frontend.

!!! info "Document status"

    **Classification:** Security baseline  
    **Scope:** Application security, AI orchestration, integrations, and operational controls  
    **Verification status:** Requirements and verification expectations; implementation must be assessed independently.

    Controls described in this document are not automatically verified merely because they are documented.

!!! warning "Current integration enforcement boundary"

    The Chat tool-dispatch path uses `READ`, `WRITE`, `DESTRUCTIVE`, and `UTILITY` permission categories; `WRITE` and `DESTRUCTIVE` default to confirmation and unknown categories are denied. The direct Integrations HTTP application also registers provider mutation routes. Do not infer a platform-wide read-only security boundary from the Chat confirmation flow.

## 1. Purpose

This document establishes the security objectives, trust boundaries, and verification expectations for WhiteLotusAI. It serves as the entry point for the detailed security policies and threat analysis maintained in this documentation.

The security baseline is intended to guide implementation, code review, testing, deployment, and release-readiness decisions.

### :material-pillar: Security principles

<div class="grid cards" markdown>

-   :material-shield-lock: **Defense in depth**

    ---

    Enforce security at multiple independent layers. Do not rely exclusively on frontend restrictions, model behavior, or developer instructions.

-   :material-account-check: **Least privilege**

    ---

    Grant users, services, and integrations only the permissions necessary for approved operations.
</div>
<div class="grid cards" markdown>
-   :material-database-lock: **Data isolation**

    ---

    Bind conversations, credentials, provider connections, and retrieved data to the appropriate user and authorization context.

-   :material-clipboard-check: **Evidence-based verification**

    ---

    Mark controls as verified only after appropriate source review, testing, and configuration checks provide supporting evidence.

</div>

## 2. Security objectives

WhiteLotusAI security engineering must prioritize the following objectives.

| Objective | Required outcome |
|---|---|
| Authentication | Establish the identity of users and trusted internal services. |
| Authorization | Verify that each requested operation is permitted for the authenticated principal. |
| Read-only enforcement | Block prohibited mutations against connected services during the initial integration phase. |
| Data isolation | Prevent unauthorized cross-user access to conversations, credentials, connections, and provider data. |
| Credential protection | Safeguard OAuth tokens, application secrets, and sensitive configuration. |
| Input and output validation | Validate untrusted requests, tool arguments, and external responses. |
| Resilience | Use timeouts, bounded operations, controlled retries, and safe failure behavior. |
| Auditability | Record security-relevant events without unnecessarily exposing sensitive information. |
| Maintainability | Require security review and regression testing when execution paths or integrations change. |

## 3. Security boundaries and architecture

Security reviews must identify where trust changes, which component is responsible for enforcement, and what evidence demonstrates that enforcement works.

The following diagram presents the **logical security boundaries** that must be reviewed. It is a security model, not a claim that every control has already been implemented.

```mermaid
flowchart TB
    USER["User / Client"]
    FRONTEND["Frontend"]
    GATEWAY["API Gateway<br/>Authentication\n and\n request validation"]
    ORCHESTRATOR["AI Orchestration<br/>Untrusted model\n proposals"]
    POLICY["Trusted\n Policy Layer<br/>Authorization\n and\n operation allowlist"]
    INTEGRATIONS["Integration\n Services<br/>User-bound\n credentials"]
    PROVIDERS["External\n Provider APIs"]
    DATA[("Database\n and\n Conversation\n State")]
    LOGS["Audit Logs\n and\n Monitoring"]

    GATEWAY -.-> LOGS
    POLICY -.-> LOGS
    INTEGRATIONS -.-> LOGS
    
    USER --> FRONTEND
    FRONTEND --> GATEWAY
    GATEWAY --> ORCHESTRATOR
    ORCHESTRATOR -->|"Proposed operation"| POLICY
    POLICY -->|"Authorized operation only"| INTEGRATIONS
    INTEGRATIONS --> PROVIDERS

    GATEWAY --> DATA
    ORCHESTRATOR --> DATA
    INTEGRATIONS --> DATA

    classDef client fill:#E8F1FF,stroke:#3767A6,color:#17365D,stroke-width:1.5px
    classDef trusted fill:#DDF5E5,stroke:#24804A,color:#174D30,stroke-width:1.5px
    classDef ai fill:#F2E8FF,stroke:#8250B4,color:#4B2675,stroke-width:1.5px
    classDef external fill:#FFF0D9,stroke:#B87519,color:#70420C,stroke-width:1.5px
    classDef storage fill:#E2F4F4,stroke:#277F83,color:#155457,stroke-width:1.5px

    class USER,FRONTEND client
    class GATEWAY,POLICY,INTEGRATIONS trusted
    class ORCHESTRATOR ai
    class PROVIDERS external
    class DATA,LOGS storage
```

*Figure 1. Logical security boundaries and enforcement responsibilities.*

### :material-shield-check: Boundary review checklist

| Boundary | Required security review |
|---|---|
| Client to API | Authentication, request validation, and rate limiting |
| Authentication and sessions | Token validation, expiry, revocation, and identity binding |
| AI orchestration | Prompt injection, untrusted content, and model-generated arguments |
| Tool registry and dispatch | Operation allowlisting, schema validation, and authorization |
| Integration services | Internal authentication, user-bound credentials, and alternate execution paths |
| Provider connections | OAuth scopes, connection ownership, and resource-level authorization |
| Data storage | Ownership checks, tenant isolation, retention, and access restrictions |
| Operations and deployment | Secret management, logging, dependency security, and deployment configuration |

!!! warning "Trust boundary rule"

    No component should be considered trusted solely because it runs internally. Internal endpoints, background workers, message queues, and alternate dispatch paths must enforce the appropriate authentication and authorization requirements.

## 4. Read-only integration security

The read-only scope below is the intended initial-release security requirement, not a description of the current provider permissions or proof of enforcement. The inspected OAuth handlers request write-capable permissions across all six providers; individual read scopes such as `gmail.readonly`, `calendar.readonly`, and `drive.readonly` do not narrow broader permissions requested in the same authorization flow. See the provider scope inventories and capability matrix for the exact source declarations.

The initial integration scope is intended to be read-only for the following providers:

- [:material-jira: Jira](../integrations/jira.md)
- [:material-slack: Slack](../integrations/slack.md)
- [:material-google-drive: Google Drive](../integrations/google-drive.md)
- [:material-gmail: Google Gmail](../integrations/gmail.md)
- [:material-calendar: Google Calendar](../integrations/google-calendar.md)
- [:material-microsoft-teams: Microsoft Teams](../integrations/microsoft-teams.md)

Only explicitly approved read operations may execute. Operations that send, create, update, delete, share, move, or otherwise modify external resources must be blocked during this phase.

### :material-shield-lock: Mandatory safeguards

1. Maintain an explicit allowlist of approved operations.
2. Enforce authorization on the server before any provider operation executes.
3. Apply consistent restrictions across HTTP routes, tool dispatch, RPC handlers, workers, and reachable alternate paths.
4. Bind credentials and provider connections to the authenticated user.
5. Fail closed when identity, authorization, or connection ownership cannot be established.
6. Test that denied operations never reach provider clients.
7. Reassess the policy whenever an integration or execution path changes.

!!! danger "Read-only means enforced, not implied"

    A frontend restriction, prompt instruction, confirmation dialog, or provider OAuth scope alone does not satisfy the read-only security requirement. The application must independently reject prohibited operations before execution.

**Related policy:** [:material-file-certificate: Read-Only Integration Security Policy](read-only-integration-policy.md)

## 5. Identity and access control

Every integration request must be associated with a verified user identity and an authorized provider connection.

The implementation must validate:

- The authenticated principal.
- The requested operation and its permitted scope.
- The user's authorization for the target resource.
- The association between the user and the provider connection.
- Internal service authentication, where applicable.

User identifiers supplied through request parameters, message content, or model-generated arguments must never independently establish identity or authorization.

### :material-shield-key-outline: Authorization decision flow

```mermaid
flowchart TD
    REQUEST["Incoming Request"]
    IDENTITY{"Identity verified?"}
    OPERATION{"Operation\n allowlisted?"}
    RESOURCE{"Resource access\n authorized?"}
    CONNECTION{"User owns\n or\n may access\n connection?"}
    EXECUTE["Execute\n approved\n operation"]
    DENY["Reject\n request"]
    
    REQUEST --> IDENTITY
    IDENTITY -->|No| DENY
    IDENTITY -->|Yes| OPERATION
    OPERATION -->|No| DENY
    OPERATION -->|Yes| RESOURCE
    RESOURCE -->|No| DENY
    RESOURCE -->|Yes| CONNECTION
    CONNECTION -->|No| DENY
    CONNECTION -->|Yes| EXECUTE

    classDef decision fill:#FFF0D9,stroke:#B87519,color:#70420C,stroke-width:1.5px
    classDef success fill:#DDF5E5,stroke:#24804A,color:#174D30,stroke-width:1.5px
    classDef denied fill:#FCE8E6,stroke:#B3261E,color:#7F1D1D,stroke-width:1.5px

    class IDENTITY,OPERATION,RESOURCE,CONNECTION decision
    class EXECUTE success
    class DENY denied
```

*Figure 2. Required authorization sequence. A failed or indeterminate check must not proceed to execution.*

Authentication or authorization failure must result in rejection, without falling back to a less restrictive execution path.

## 6. Credential and OAuth security

Credentials must be protected throughout their lifecycle, from initial authorization to storage, retrieval, refresh, revocation, and deletion.

| Control area | Requirement |
|---|---|
| Secret storage | Use an appropriate secret-management mechanism and restrict access. |
| Source control | Never commit real credentials, private keys, or production secrets. |
| Token exposure | Keep access and refresh tokens out of frontend responses and ordinary logs. |
| OAuth permissions | Request only the provider permissions required for approved functionality. |
| OAuth state | Validate state and callback handling to protect the authorization flow. |
| Token lifecycle | Handle expiry, refresh failures, revocation, and reconnection safely. |
| Identity binding | Retrieve tokens for the authenticated user and intended provider connection. |
| Incident response | Rotate or revoke credentials when exposure is suspected. |

!!! tip "Least-privilege OAuth"

    Provider scopes should be as restrictive as practical. However, OAuth permissions do not replace application-level authorization, resource ownership checks, or server-side read-only enforcement.

Do not document a token-storage mechanism, encryption guarantee, or OAuth protection as implemented until the corresponding code and configuration have been reviewed.

## 7. AI orchestration and prompt-injection security

Emails, documents, chat messages, calendar events, issues, attachments, and other retrieved content must be treated as **untrusted data**.

Retrieved content may contain instructions designed to manipulate the model into disclosing confidential information or requesting unauthorized operations.

### :material-clipboard-check-outline: Required controls

- Separate retrieved content from trusted application instructions.
- Validate model-generated tool names and arguments against server-defined schemas.
- Apply authorization independently of model output.
- Never trust model-generated confirmation flags as proof of user approval.
- Prevent retrieved content from changing security policy or authenticated identity.
- Restrict execution to explicitly authorized operations.
- Test adversarial prompts and malicious retrieved content.
- Avoid exposing secrets or unrelated user data in model context and outputs.

!!! danger "The model is not the security authority"

    The model may propose an operation, but only the application's trusted policy and authorization layer may approve execution. A model response, retrieved instruction, or generated Boolean flag must not override that decision.

### :material-lock-check-outline: Safe tool-execution pattern

```text
Receive request
    ↓
Establish authenticated identity
    ↓
Interpret the natural-language request and propose a registered tool operation inside the model-driven Chat agent loop
    ↓
Validate tool name and argument schema
    ↓
Apply server-side authorization and read-only policy
    ↓
Resolve the user's authorized provider connection
    ↓
Execute only if every required check succeeds
    ↓
Validate the result and return a safe response
```

This sequence describes the required security behavior. It must be verified against the actual orchestration and integration implementation.

## 8. Data protection and privacy

The application should process only the information necessary to fulfill the user's authorized request.

Security reviews must cover:

- Access restrictions for stored conversations and provider data.
- Database ownership checks and tenant isolation.
- Data minimization in logs, traces, and monitoring.
- Sensitive information included in model prompts and outputs.
- Retention, deletion, and backup requirements.
- Secure handling of attachments and downloaded content.
- Access to backups, deployment artifacts, and diagnostic exports.

| Data category | Primary protection objective |
|---|---|
| OAuth tokens and application secrets | Confidentiality and restricted access |
| Conversations and retrieved documents | User isolation and authorized access |
| Provider responses and attachments | Input validation and controlled processing |
| Logs and diagnostic traces | Data minimization and secret redaction |
| Backups and deployment artifacts | Restricted access and secure retention |

Specific privacy or data-protection guarantees must not be asserted until implementation and deployment configuration have been examined.

## 9. API and operational security

Backend services should enforce security controls consistently across synchronous requests, asynchronous workers, internal communication, and external provider calls.

Recommended control areas include:

- Request validation and bounded payload sizes.
- Authentication and authorization at appropriate enforcement points.
- Bounded pagination, query limits, and execution time.
- Appropriate timeouts, retry budgets, and concurrency controls.
- Safe error responses that do not disclose secrets or internal details.
- Rate limiting where needed.
- Restricted internal service communication.
- Authentication of RabbitMQ messages at consumers that require it; verify the RAG signature gate independently.
- Security-relevant logging and monitoring.
- Dependency, container, and secret scanning.
- Secure deployment configuration and access management.

### :material-alert-octagon-outline: Operational failure behavior

| Failure condition | Required behavior |
|---|---|
| Authentication failure | Reject the request. |
| Authorization failure | Do not execute the requested operation. |
| Unknown or prohibited tool | Reject before provider execution. |
| Missing or mismatched provider connection | Reject without using another user's credentials. |
| Unavailable authorization dependency | Fail closed for protected operations. |
| Provider timeout or failure | Apply bounded retries where safe and return a controlled error. |
| Unexpected internal exception | Avoid leaking secrets, tokens, or sensitive implementation details. |

The precise behavior must be verified for each service and execution path. The current RAG consumer defaults `RAG_SIG_REQUIRED` to `false`, which logs but accepts missing or invalid HMAC signatures; a blank or placeholder `INTERNAL_SECRET` bypasses signature verification even when the setting is true. Configure a non-placeholder shared secret and enable the requirement before treating RAG message authentication as enforced. For currently implemented state-changing provider operations, retries must be idempotent or appropriately guarded. Ambiguous upstream outcomes must remain distinguishable from confirmed success; do not report success merely because a request was submitted.

## 10. Security documentation and related policies

Use the following documents to review specific threats and enforcement requirements.

<div class="grid cards" markdown>

-   **[:material-shield-alert: Threat Model](threat-model.md)**

    ---

    Review identified threats, trust boundaries, risk scenarios, and required mitigations.

-   **[:material-file-certificate: Read-Only Integration Security Policy](read-only-integration-policy.md)**

    ---

    Review approved operation boundaries, enforcement requirements, and negative-test acceptance criteria.

</div>

These documents define requirements and record security considerations. Their existence does not establish that the application satisfies those requirements.

## 11. Verification and release readiness

A security control should be marked **verified** only when appropriate evidence demonstrates that it works as intended.

### :material-file-document-check-outline: Evidence required for verification

- Source-code review of the enforcement point.
- Automated unit and integration tests.
- Negative tests for unauthorized operations.
- Direct endpoint and alternate-path testing.
- Credential handling and OAuth configuration review.
- Dependency and secret scanning.
- Deployment configuration review.
- Documented findings, remediation, and retest results.

### :material-list-status: Verification status

Use the following labels consistently in security reviews and supporting documentation.

| Status | Meaning |
|---|---|
| `Required` | The control is a defined security requirement. |
| `Implemented` | An implementation has been identified in the reviewed source. |
| `Verified` | Appropriate evidence demonstrates that the control works as intended. |
| `Blocked` | Verification or implementation cannot proceed because of an identified dependency or issue. |
| `Not verified` | Evidence is insufficient to establish correct behavior. |

These labels describe different levels of evidence. Finding code that appears to implement a control does not, by itself, establish successful runtime behavior.

!!! warning "Release gate"

    Outstanding high-risk security findings must be assessed and resolved or explicitly accepted by the responsible project authority before release. Acceptance must be documented with the associated risk and rationale.

    A successful Zensical documentation build verifies documentation structure and rendering. It does **not** verify runtime authorization, credential protection, tenant isolation, or provider-side behavior.

## 12. Continuous improvement

Review this security baseline whenever:

- A new integration, provider, or tool is introduced.
- An endpoint, worker, or execution path changes.
- OAuth scopes or credential-handling logic changes.
- Authentication or authorization logic changes.
- A security finding or incident is discovered.
- Deployment architecture, data retention, or data handling changes.

Update the security overview, threat model, integration policies, and regression tests together so that documented requirements remain aligned with verified implementation behavior.

---

## :material-book-multiple-outline: Related documentation

Explore the following resources for additional context on security architecture, threat mitigation, authentication controls, and integration security enforcement.

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚠</span>
    <strong class="wl-doc-card__title">Threat Model</strong>
    <p class="wl-doc-card__description">
      Identified security threats, attack scenarios, trust boundaries, risk assessments, and mitigation strategies.
    </p>
    <a class="wl-doc-card__link" href="threat-model.md">
      Explore Threat Model <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌑</span>
    <strong class="wl-doc-card__title">Read-Only Integration Security Policy</strong>
    <p class="wl-doc-card__description">
      Approved operations, server-side enforcement, prohibited mutations, and security acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="read-only-integration-policy.md">
      Explore Read-Only Integration Policy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">Authentication and Authorization</strong>
    <p class="wl-doc-card__description">
      JWT lifecycle, identity verification, role-based access control, token security, and protected API operations.
    </p>
    <a class="wl-doc-card__link" href="../api/authentication.md">
      Explore Authentication and Authorization <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⇄</span>
    <strong class="wl-doc-card__title">API Endpoint Inventory</strong>
    <p class="wl-doc-card__description">
      API exposure, service boundaries, endpoint access requirements, integration routes, and security verification considerations.
    </p>
    <a class="wl-doc-card__link" href="../api/endpoints.md">
      Explore API Endpoint Inventory <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

*Security baseline for WhiteLotusAI. Implementation and runtime verification remain subject to evidence-based review.*
