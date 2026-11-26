---
title: Third-Party Integrations
description: Integration architecture, provider inventory, authentication, read-only enforcement, and operational readiness requirements for WhiteLotusAI.
---

# :material-connection: Third-Party Integrations

This document describes the third-party integrations represented in WhiteLotusAI's source code and establishes the documentation, security, and verification requirements for enabling them.

It serves as the entry point for provider-specific documentation, integration architecture, authentication and authorization, data protection, operational reliability, and testing.

!!! info "Documentation status"

    **Status:** Source-inspected baseline.

    Plugin registration and tool definitions provide evidence of implementation, not proof of successful runtime operation, complete authorization controls, or production readiness. Claims of availability and security compliance must be supported by verification evidence.

## 1. Integration inventory

WhiteLotusAI contains plugin implementations for six external services.

| Integration | Backend registration | Frontend catalogue | Read-only compliance |
|---|---|---|---|
| :material-jira: Jira | Registered | Listed as live | Not verified |
| :material-slack: Slack | Registered | Listed as live | Not verified |
| :material-google-drive: Google Drive | Registered | Listed as live | Not verified |
| :material-gmail: Google Gmail | Registered | Listed as live | Not verified |
| :material-calendar: Google Calendar | Registered | Listed as live | Not verified |
| :material-microsoft-teams: Microsoft Teams | Registered | Listed as live | Not verified |

!!! warning "Registration does not mean availability"

    The frontend's `live` property is a catalogue setting. It does not prove that a provider is connected, its credentials are valid, its permissions are sufficient, or its operations are reachable.

    The frontend catalogue marks Microsoft Teams as live and the backend provider is registered. This is catalogue and source evidence only; verify OAuth configuration, tenant consent, connection state, and provider API behavior before claiming runtime availability.

### :material-transit-connection-horizontal: Understanding integration status

| Status | Meaning |
|---|---|
| Registered | The relevant plugin is registered in the inspected application code. |
| Listed | The frontend catalogue displays the integration. |
| Connected | The user's provider account has an established connection. |
| Tested | Relevant functional and security tests have been executed with recorded results. |
| Verified | Required behavior, authorization controls, and applicable acceptance criteria have passed review. |

These states are independent. Documentation must report each state accurately rather than treating them as interchangeable.

## 2. Integration architecture

WhiteLotusAI separates plugin orchestration from provider-specific integration handling. The chat service registers plugins and their tools, while the integrations service contains provider-related clients, handlers, OAuth routes, and token-management functionality.

The precise execution path can vary by provider and operation. The following diagram illustrates the conceptual flow; it is not a claim that every provider follows an identical runtime path.

```mermaid
flowchart TD
    U["User request"] --> C["Chat service"]
    C --> A["Response to user"]

    C --> R["Plugin registry"]

    R -.-> M["Connectivity\n and\n tool metrics"]
    R --> D{"Tool available\n and\n authorized?"}

    D -- No --> X["Reject\n or\n report\n unavailable"]

    D -- Yes --> P["Plugin tool\n dispatch"]
    P --> I["Integration client\n or\n handler"]
    I --> E["External provider\n API"]
    E --> V["Validate provider\n response"]
    V --> C

    classDef app fill:#EDE9FE,stroke:#7C3AED,color:#312E81
    classDef policy fill:#FEF3C7,stroke:#D97706,color:#78350F
    classDef provider fill:#D1FAE5,stroke:#059669,color:#064E3B
    classDef reject fill:#FEE2E2,stroke:#DC2626,color:#7F1D1D
    class U,C,R,P,V,A,M app
    class D policy
    class I,E provider
    class X reject
```

The diagram uses conventional Mermaid flowchart syntax and restrained node styling. Validate its rendering against the project's configured Mermaid version and both documentation themes.

### :material-account-cog-outline: Execution responsibilities

1. **Registration:** The chat service registers plugin implementations during startup.
2. **Discovery:** Plugin definitions expose tool names, descriptions, and operation categories.
3. **Availability and permissions:** The registry evaluates relevant connectivity and permission information when determining tool availability.
4. **Dispatch:** The framework routes a tool call to its corresponding plugin implementation.
5. **Provider communication:** Integration clients or handlers interact with provider APIs or relevant internal integration endpoints.
6. **Response handling:** Results and errors return through the applicable execution path.

The exact enforcement points, response transformations, and internal service boundaries must be verified for each supported execution path.

## 3. Authentication and credential management

External integrations can require OAuth authorization, API credentials, provider tokens, or provider-specific configuration. The repository contains OAuth-related routes and token-management code, but this does not establish that all providers share the same authorization flow or token lifecycle.

For each provider, document and verify the following:

- **Authentication:** Supported authorization flows and account types.
- **Configuration:** Required environment variables and credential sources.
- **Permissions:** Exact OAuth scopes or API permissions.
- **Consent:** User authorization and consent handling.
- **Token protection:** Storage location, encryption, and access restrictions.
- **Token lifecycle:** Expiration, refresh, revocation, and invalid-token behavior.
- **Isolation:** User-level and tenant-level credential separation.
- **Disconnection:** Account unlinking and credential-removal behavior.
- **Failure handling:** Behavior when credentials are missing, expired, revoked, or invalid.

!!! danger "Protect credentials"

    Never commit live credentials, refresh tokens, access tokens, client secrets, or other sensitive configuration to source control.

    Use separate credentials for development, testing, and production. Documentation examples and diagnostic output must use sanitized values.

### :material-shield: Safe configuration example

The following is an illustrative environment-variable template, not a complete provider configuration. Use only the variables actually supported by the relevant implementation.

```dotenv
# Illustrative placeholders only
PROVIDER_CLIENT_ID=<your-client-id>
PROVIDER_CLIENT_SECRET=<your-client-secret>
PROVIDER_REDIRECT_URI=<your-registered-redirect-uri>
```

Keep secrets in an approved secret-management mechanism for the deployment environment. Do not place actual secret values in Markdown, screenshots, test fixtures, or issue reports.

## 4. Read-only operating requirement

The documented product requirement is **read-only provider access**, but the current implementation is not globally read-only.

The provider HTTP handlers expose read operations and write/destructive operations. Examples include sending, replying to, and modifying email; creating or deleting calendar events; posting, editing, or deleting Slack/Teams messages; creating, updating, commenting on, or deleting Jira issues; and creating, moving, updating, copying files or changing Drive permissions.

The Chat plugin framework categorizes tools as `READ`, `WRITE`, `DESTRUCTIVE`, and `UTILITY`. The current category defaults allow `READ` and `UTILITY`, require confirmation for `WRITE` and `DESTRUCTIVE`, and deny unknown categories. The registry also evaluates per-user/tenant permission records and persists pending actions for the confirmation lifecycle.

That control applies to the Chat tool-dispatch path. It does not establish equivalent confirmation or read-only denial for every direct Integrations HTTP route. Do not describe the platform or all six providers as strictly read-only until direct routes and alternate paths are covered by enforcement and negative tests.

!!! danger "Release-blocking security requirement"

    Do not describe WhiteLotusAI as read-only compliant until backend enforcement and the applicable security tests demonstrate that write-capable and destructive operations cannot execute through any supported path.

### :material-gavel: Required enforcement controls

| Control | Acceptance requirement |
|---|---|
| Central policy | A trusted backend policy explicitly denies write and destructive operations for the read-only release. |
| Dispatch enforcement | Every applicable tool-dispatch boundary enforces the policy. |
| Complete coverage | All registered tools and supported execution paths are covered. |
| Confirmation resistance | A caller-supplied or accepted confirmation cannot override the read-only restriction. |
| Composite execution | Composite or chained tool execution cannot bypass policy enforcement. |
| MCP execution | Applicable Model Context Protocol (MCP) execution paths enforce equivalent restrictions. |
| Read authorization | Read operations remain subject to user authorization and data-isolation controls. |
| Regression coverage | Automated tests detect regressions when tool definitions or dispatch logic change. |
| Evidence | Test results, exceptions, and unresolved limitations are documented. |

### :material-pencil-remove-outline: Read-only enforcement flow

```mermaid
flowchart TD
    A["Incoming\n tool request"] --> B["Resolve\n registered tool"]
    B --> C{"Tool exists\n and\n is authorized?"}
    C -- No --> X["Reject request"]
    C -- Yes --> D{"Operation\n permitted by\n read-only\n policy?"}
    D -- No --> X
    D -- Yes --> E["Execute\n authorized\n read operation"]
    E --> F["Validate result\n and\n enforce\n data boundaries"]
    F --> G["Return permitted\n response"]

    classDef process fill:#EDE9FE,stroke:#7C3AED,color:#312E81
    classDef decision fill:#FEF3C7,stroke:#D97706,color:#78350F
    classDef reject fill:#FEE2E2,stroke:#DC2626,color:#7F1D1D
    classDef success fill:#D1FAE5,stroke:#059669,color:#064E3B
    class A,B,E,F process
    class C,D decision
    class X reject
    class G success
```

The diagram represents the required policy behavior, not evidence that the current implementation already enforces it.

### :material-shield-check: Minimum security tests

- [ ] Every registered write-capable and destructive tool has been inventoried.
- [ ] Write and destructive calls are rejected by backend policy.
- [ ] Confirmation flags, user prompts, and model-generated arguments cannot bypass the restriction.
- [ ] Direct, composite, and applicable MCP dispatch paths enforce the same policy.
- [ ] Unauthorized read requests are rejected.
- [ ] User A cannot retrieve User B's provider data.
- [ ] Negative tests verify that rejected operations do not reach the provider.
- [ ] Automated regression tests cover policy enforcement.

Until these checks pass, describe the system as containing read-capable integrations alongside additional write-capable code, with strict read-only compliance **not yet verified**.

## 5. Provider-specific documentation

Each provider page must contain an operation-level inventory. A generic statement that an integration is supported is insufficient to establish its actual capabilities or security posture.

| Required field | Documentation requirement |
|---|---|
| Provider | Official service name and relevant provider documentation |
| Implementation | Plugin, client, handler, and configuration locations |
| Availability | Registered, frontend-listed, connected, and tested states |
| Authentication | Supported flow and credential requirements |
| Permissions | Exact scopes or API permissions verified against source and configuration |
| Read operations | Every implemented read-capable tool |
| Write operations | Every write-capable tool, including operations blocked by policy |
| Destructive operations | Operations that delete, revoke, or materially change user data |
| Data handling | Retrieved data, persistence, logging, retention, and deletion |
| Reliability | Timeouts, pagination, retries, rate limits, and error handling |
| Testing | Test coverage, executed results, and known limitations |
| Ownership | Responsible engineering owner and review date |

### :material-folder-account-outline: Provider documentation directory

Use the individual provider pages for detailed operation matrices, configuration, testing, and troubleshooting.

| Provider | Documentation focus |
|---|---|
| [:material-jira: Jira](jira.md) | Issue retrieval, projects, search, and project permissions |
| [:material-slack: Slack](slack.md) | Conversations, messages, search, and workspace permissions |
| [:material-google-drive: Google Drive](google-drive.md) | File discovery, metadata, content access, and sharing permissions |
| [:material-gmail: Google Gmail](gmail.md) | Mailbox access, message retrieval, labels, attachments, and mail permissions |
| [:material-calendar: Google Calendar](google-calendar.md) | Event retrieval, calendars, time ranges, and calendar permissions |
| [:material-microsoft-teams: Microsoft Teams](microsoft-teams.md) | Team and channel access, messages, and availability verification |

!!! note "Verify documentation paths"

    The filenames above are suggested links based on the provider pages expected in this section. Confirm that each target exists in the repository and matches the navigation configured in `zensical.toml`. Update the links if the actual filenames differ.

Do not assume a tool is usable simply because it appears in a source file. Verify registration, dispatch reachability, credentials, provider permissions, and runtime behavior.

## 6. Reliability and error handling

External providers introduce dependencies outside WhiteLotusAI's direct control. Each integration must document its actual reliability behavior rather than inheriting assumptions from another provider's implementation.

Review and test:

- Authentication and connection failures.
- Expired, revoked, and invalid credentials.
- Network timeouts and interrupted requests.
- Provider rate limits and throttling responses.
- Pagination, result limits, and partial responses.
- Invalid or missing resource identifiers.
- Provider errors and internal error mapping.
- Retry behavior, backoff limits, and duplicate-operation risks.
- Logging that could expose credentials or user data.

Document timeout values, retry policies, and rate-limit handling only after verifying the implementation. Avoid promising retries or recovery behavior that has not been tested.

## 7. Data protection and privacy

Integration data must be processed according to the application's authorization, data-protection, and retention requirements.

The implementation review must establish:

- Which provider data is retrieved and passed to the language model.
- Whether retrieved content is persisted, and where.
- Whether credentials and tokens are protected in transit and at rest.
- Whether user and tenant boundaries are enforced across requests and stored data.
- Whether logs, traces, metrics, and error reports may contain sensitive information.
- How account disconnection, token revocation, and deletion requests are handled.
- Which operations can modify remote user data.
- Whether provider content is treated as untrusted input when supplied to an AI model.

!!! warning "Avoid unsupported compliance claims"

    Do not claim compliance with a privacy or security standard solely because an integration uses OAuth, encrypts tokens, or has permission checks. Claims require an appropriate assessment and documented evidence of the relevant controls.

## 8. Integration testing requirements

Testing must cover functional behavior, authorization, failure handling, and the read-only security boundary.

### :material-clipboard-check-outline: Functional test checklist

- [ ] Plugin registration and tool discovery.
- [ ] Successful authorization and connection for each provider.
- [ ] Representative read operations for each provider.
- [ ] Missing and invalid credentials.
- [ ] Expired and revoked credentials.
- [ ] Provider errors and unavailable services.
- [ ] Pagination and rate-limit handling, where applicable.
- [ ] User-specific authorization and data isolation.
- [ ] Account disconnection and token-revocation behavior.
- [ ] Sensitive-data logging review.

### :material-security: Read-only security checklist

- [ ] Every write-capable and destructive operation is identified.
- [ ] Backend policy rejects prohibited operations.
- [ ] Confirmation cannot override the policy.
- [ ] All supported dispatch paths enforce the restriction.
- [ ] Applicable MCP execution paths respect the restriction.
- [ ] Read operations cannot bypass user authorization.
- [ ] Rejected operations do not modify remote resources.
- [ ] Regression tests run after relevant changes.

Use mocked provider responses for unit tests and controlled test accounts for integration tests. Avoid test cases that send messages to real users or modify real user data.

### :material-file-certificate-outline: Recording verification evidence

For every test run, record the relevant details:

| Field | Example or requirement |
|---|---|
| Provider | The integration under test |
| Environment | Local, CI, staging, or another identified environment |
| Test suite | Exact test file, command, or test-run identifier |
| Result | Passed, failed, blocked, or not run |
| Evidence | Link to the test report or CI job |
| Limitations | Missing credentials, mocks, skipped cases, or unresolved defects |
| Review date | Date of the verification |
| Reviewer | Responsible engineer or reviewer |

A test plan is not evidence of execution. Mark tests as passed only when the corresponding run and results can be verified.

## 9. Integration readiness checklist

An integration must not be declared verified until the applicable requirements have been completed and supported by evidence.

- [ ] Provider implementation and configuration reviewed.
- [ ] Authentication flow tested.
- [ ] Required scopes and API permissions documented.
- [ ] All implemented operations inventoried and categorized.
- [ ] Read-only policy enforced and tested for the intended release.
- [ ] Token refresh, expiration, and revocation behavior tested.
- [ ] Provider failures and timeouts tested.
- [ ] User-data isolation verified.
- [ ] Sensitive-data logging reviewed.
- [ ] Automated test results recorded.
- [ ] Known limitations and operational instructions documented.
- [ ] Frontend availability matches the verified implementation state.
- [ ] Provider documentation and security documentation updated.

## 10. Review and maintenance

Review this document whenever an integration is added, removed, enabled, disabled, or materially changed.

Changes to tool definitions, OAuth scopes, token handling, permission policies, provider clients, and dispatch logic must trigger a review of the affected provider documentation and relevant security tests.

The following documentation areas must remain consistent:

- Integration overview and provider-specific pages.
- Product Feature Catalogue and user-facing availability.
- Architecture and service-responsibility documentation.
- Security and read-only enforcement requirements.
- Testing Strategy and recorded verification results.
- Release notes and known limitations.

### :material-account-wrench-outline: Maintenance workflow

```mermaid
flowchart TD
    A["Integration\n change"] --> B["Review source\n and\n permissions"]
    B --> C["Update provider\n documentation"]
    C --> D["Run functional\n and\n security tests"]
    D --> E{"Acceptance\n criteria met?"}
    E -- No --> F["Record blockers\n and\n limitations"]
    F --> B
    E -- Yes --> G["Record evidence\n and\n review"]
    G --> H["Align catalogue\n and\n release status"]

    classDef process fill:#EDE9FE,stroke:#7C3AED,color:#312E81
    classDef decision fill:#FEF3C7,stroke:#D97706,color:#78350F
    classDef blocked fill:#FEE2E2,stroke:#DC2626,color:#7F1D1D
    classDef complete fill:#D1FAE5,stroke:#059669,color:#064E3B
    class A,B,C,D process
    class E decision
    class F blocked
    class G,H complete
```

## :material-book-multiple-outline: 11. Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">Read-Only Integration Security Policy</strong>
    <p class="wl-doc-card__description">
      Server-side enforcement, approved operations, prohibited mutations, and security acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../security/read-only-integration-policy.md">
      Explore Read-Only Integration Policy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▦</span>
    <strong class="wl-doc-card__title">Read-Only Integration Test Plan</strong>
    <p class="wl-doc-card__description">
      Provider-specific test scenarios, OAuth validation, authorization checks, and write-prevention verification.
    </p>
    <a class="wl-doc-card__link" href="../testing/read-only-integration-test-plan.md">
      Explore Read-Only Integration Test Plan <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🛡</span>
    <strong class="wl-doc-card__title">Security Overview</strong>
    <p class="wl-doc-card__description">
      Security architecture, trust boundaries, credential protection, identity management, and data isolation.
    </p>
    <a class="wl-doc-card__link" href="../security/overview.md">
      Explore Security Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚖</span>
    <strong class="wl-doc-card__title">Threat Model</strong>
    <p class="wl-doc-card__description">
      Prompt injection, privilege escalation, unauthorized data access, credential exposure, and required mitigations.
    </p>
    <a class="wl-doc-card__link" href="../security/threat-model.md">
      Explore Threat Model <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

!!! tip "Recommended review order"

    Start with the integration inventory, review the provider-specific operation matrices, verify the central read-only enforcement boundary, and then record functional and security test evidence before changing any integration's release status.

---

*Maintenance note: Update this document alongside changes to provider implementations, authorization policies, and integration tests. Record the review date and verification evidence in the appropriate engineering documentation.*
