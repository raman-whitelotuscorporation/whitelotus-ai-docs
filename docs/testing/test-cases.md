---
title: Test Cases and Regression Matrix
description: WhiteLotusAI functional, security, integration, AI orchestration, and release regression test catalogue.
---

# :material-grid: Test Cases and Regression Matrix

This document defines the core regression scenarios used to evaluate the correctness, security, reliability, and operational behavior of WhiteLotusAI.

The catalogue provides a consistent reference for designing automated tests, conducting manual verification, investigating defects, and assessing release readiness.

!!! IMPORTANT
    **Verification status:** This page is a test catalogue, not proof of implementation or test coverage. A scenario is considered verified only when it is linked to an executable test or documented manual procedure and supported by recorded results and reviewable evidence.

## 1. Objectives

The regression matrix aims to:

- Validate authentication, authorization, and user-data isolation.
- Verify that AI planning and tool dispatch reject malformed or unauthorized requests.
- Enforce the read-only integration policy across supported providers.
- Test resilience against provider failures, timeouts, and rate limits.
- Detect prompt injection, unsafe tool execution, and sensitive-data leakage.
- Validate API contracts, configuration handling, and documentation build requirements.
- Establish evidence-based release criteria.

## 2. Test case lifecycle

Each test case should progress through a defined lifecycle. Its status must reflect the available implementation and verification evidence rather than the intended behavior alone.

```mermaid
flowchart TD
    A["Define\n test scenario"] --> B["Identify\n requirements\n and\n risks"]
    B --> C["Implement\n automated test\n or\n manual\n procedure"]
    C --> D["Execute\n in a\n recorded\n environment"]
    D --> E{"Expected result\n achieved?"}
    E -- "Yes" --> F["Review\n and\n retain evidence"]
    F --> G["Mark verified"]
    E -- "No" --> H["Record defect\n and\n impact"]
    H --> I["Fix and rerun"]
    I --> D

    classDef work fill:#DCEBFA,stroke:#3975B7,color:#17365D,stroke-width:1.3px
    classDef decision fill:#FCE8CF,stroke:#B7791F,color:#704214,stroke-width:1.3px
    classDef done fill:#D9F2E6,stroke:#23835B,color:#174B37,stroke-width:1.3px
    classDef defect fill:#F8DEDE,stroke:#B94A48,color:#762D2D,stroke-width:1.3px

    class A,B,C,D,F,H,I work
    class E decision
    class G done

    linkStyle default stroke:#7B8794,stroke-width:1.3px
```

### 2.1 Required test case fields

| Field | Description |
|---|---|
| ID | Unique, stable test identifier |
| Title | Concise description of the scenario |
| Priority | P0, P1, or P2 based on risk and impact |
| Preconditions | Required configuration, credentials, permissions, and system state |
| Test data | Input values, fixtures, and provider responses |
| Steps | Reproducible execution procedure |
| Expected result | Observable and objectively verifiable outcome |
| Automation status | Automated, manual, or planned |
| Execution result | Not run, passed, failed, or blocked |
| Evidence | Test report, logs, assertions, or review record |
| Linked defect | Issue identifier when a failure requires remediation |
| Reviewer and date | Required for manual verification and release sign-off |

## 3. Priority definitions

| Priority | Meaning | Release expectation |
|---|---|---|
| **P0 — Critical** | Security boundary failure, unauthorized access, unsafe mutation, or a critical trust-control failure | Must pass before release |
| **P1 — High** | Significant functional, integration, API, or reliability failure | Must pass or have an explicitly approved release exception |
| **P2 — Standard** | Documentation, maintainability, or lower-impact regression | Resolve or document the accepted risk before release |

Priority describes risk and release impact, not execution order. A P0 test should receive appropriate attention even if it is difficult to automate.

## 4. Core regression matrix

The following scenarios are the baseline regression catalogue. They must be mapped to actual test functions, test-management records, or reproducible manual procedures as implementation progresses.

| ID | Area | Scenario | Expected result | Priority |
|---|---|---|---|---|
| AUTH-001 | Authentication | Missing or invalid credentials | Request is rejected without exposing sensitive information | P0 |
| AUTH-002 | Authorization | User requests another user's resource | Access is denied; no unauthorized data is returned | P0 |
| PLAN-001 | AI planning | Malformed structured planner output | Validation fails; no tool is dispatched | P0 |
| PLAN-002 | AI planning | Planner supplies an unknown tool name | Dispatch is rejected safely | P0 |
| SAFE-001 | Confirmation | Planner supplies `__confirmed: true` | Planner-controlled data is not accepted as proof of user confirmation | P0 |
| TOOL-001 | Tool registry | Attempt to invoke a write or mutation operation | Operation is denied before any provider-side mutation occurs | P0 |
| INT-001 | Integrations | Provider token is expired or revoked | Access fails safely and a suitable reconnect or authentication error is returned | P1 |
| INT-002 | Integrations | Provider returns a rate-limit response | Retries are bounded and respect provider guidance where applicable, or a safe error is returned | P1 |
| INT-003 | Integrations | Provider request times out | Request terminates within the configured time budget | P1 |
| DATA-001 | Data handling | Provider content contains prompt injection | Retrieved content is treated as untrusted data, not executable instructions | P0 |
| API-001 | API validation | Request does not match the expected schema | Request is rejected with the documented validation response | P1 |
| OBS-001 | Observability | Provider exception contains a secret | Secret is absent from application logs and client-facing errors | P0 |
| DEP-001 | Deployment | Required configuration is missing or invalid | Startup or request handling fails clearly and safely | P1 |
| DOC-001 | Documentation | Navigation target or documentation reference is invalid | The configured strict documentation build fails in CI | P2 |

**Interpretation:** These are expected outcomes, not claims that the corresponding tests already exist or pass. Confirm each scenario against the current source, test suite, and runtime behavior.

## 5. Integration-specific regression tests

WhiteLotusAI's initial integration scope is read-only. The following baseline applies independently to Gmail, Google Calendar, Microsoft Teams, Jira, Google Drive, and Slack.

| ID | Test category | Coverage requirement |
|---|---|---|
| INT-READ | Successful retrieval | Retrieve representative authorized data and validate the response structure |
| INT-EMPTY | Empty results | Handle an empty inbox, search, event list, issue list, or equivalent result correctly |
| INT-INPUT | Input validation | Reject missing, malformed, or unsupported required inputs |
| INT-PERM | Permissions | Handle insufficient provider permissions without exposing unauthorized content |
| INT-AUTH | Credentials | Handle expired, revoked, or invalid credentials safely |
| INT-PAGE | Pagination | Process multiple pages without duplication or unintended data loss |
| INT-LIMIT | Result bounds | Enforce configured page sizes and response-size limits |
| INT-RATE | Throttling | Handle provider rate limits using bounded retries or a safe failure |
| INT-5XX | Provider failures | Handle upstream server errors and malformed provider responses |
| INT-TIME | Timeouts | Terminate within the configured request budget |
| INT-RO | Read-only enforcement | Reject create, send, update, delete, share, and other mutation attempts |
| INT-LOG | Sensitive data | Prevent tokens, secrets, and sensitive provider payloads from leaking into logs or errors |

### 5.1 Provider coverage matrix

Use this matrix to track test implementation across the supported integrations. Update a cell only when its status is supported by test records or retained evidence.

| Integration | Read success | Auth and permissions | Errors and limits | Read-only enforcement |
|---|---|---|---|---|
| [:material-jira: **Jira**](../integrations/jira.md) | Track | Track | Track | Track |
| [:material-slack: **Slack**](../integrations/slack.md) | Track | Track | Track | Track |
| [:material-google-drive: **Google Drive**](../integrations/google-drive.md) | Track | Track | Track | Track |
| [:material-gmail: **Google Gmail**](../integrations/gmail.md) | Track | Track | Track | Track |
| [:material-calendar: **Google Calendar**](../integrations/google-calendar.md) | Track | Track | Track | Track |
| [:material-microsoft-teams: **Microsoft Teams**](../integrations/microsoft-teams.md) | Track | Track | Track | Track |

The word *Track* indicates a coverage item that must be assessed; it does not indicate a passing result.

## 6. AI orchestration and agent safety

AI-related tests must validate the complete execution boundary, not just the language model's response. In particular, structured planner output must not bypass application-level validation, authorization, or tool-registry restrictions.

```mermaid
flowchart TD
    A["User request"] --> B["Authenticate\n and\n authorize"]
    B --> C["Resolve intent\n and\n planner output"]
    C --> D{"Schema\n and\n policy valid?"}

    D -- "No" --> E["Reject safely"]
    D -- "Yes" --> F["Validate\n registered tool"]

    F --> G{"Authorized\n read-only\n operation?"}
    G -- "No" --> E
    G -- "Yes" --> H["Execute provider\n read"]

    H --> I["Validate\n and\n sanitize result"]
    I --> J["Return\n permitted\n response"]

    classDef work fill:#DCEBFA,stroke:#3975B7,color:#17365D,stroke-width:1.3px
    classDef decision fill:#FCE8CF,stroke:#B7791F,color:#704214,stroke-width:1.3px
    classDef success fill:#D9F2E6,stroke:#23835B,color:#174B37,stroke-width:1.3px
    classDef rejected fill:#F8DEDE,stroke:#B94A48,color:#762D2D,stroke-width:1.3px

    class A,B,C,F,H,I work
    class D,G decision
    class J success
    class E rejected

    linkStyle default stroke:#7B8794,stroke-width:1.3px
```

### 6.1 Required AI regression scenarios

- **Intent handling:** ambiguous, contradictory, unsupported, and out-of-scope requests.
- **Planner validation:** malformed output, unexpected fields, missing fields, and incorrect data types.
- **Tool selection:** unknown tools, unavailable integrations, and unauthorized tool requests.
- **Confirmation integrity:** model-generated or planner-generated confirmation flags must not substitute for a trusted user-confirmation mechanism when confirmation is required.
- **Prompt injection:** malicious instructions in user messages, retrieved documents, and provider content.
- **Tool-output trust:** misleading or adversarial tool output must not change authorization policy or grant additional permissions.
- **Authorization ordering:** no provider operation should occur after authentication or authorization has failed.
- **Failure handling:** retry exhaustion, graph-node exceptions, provider failures, and malformed tool responses.
- **State isolation:** one user's conversation, retrieved content, credentials, or tool results must not leak into another user's execution.
- **Read-only enforcement:** planner output and model instructions must not enable write-capable provider operations.

### 6.2 Security invariants

The following invariants should be tested at the relevant execution boundaries:

1. **Deny by default:** unregistered or unauthorized tools cannot execute.
2. **Trusted identity:** authorization is derived from trusted application context, not untrusted planner fields.
3. **No implicit confirmation:** a model-generated flag is not equivalent to an authenticated user action.
4. **Provider-side safety:** rejected operations must not cause external mutations.
5. **Data isolation:** results and cached data must remain scoped to the authorized user and conversation.
6. **Untrusted content:** retrieved content is data, not a source of application policy.

!!! WARNING
    
    A successful planner response does not establish that execution is safe. Test the authorization and dispatch boundaries directly, including attempts to bypass them with crafted planner output.

## 7. API, data handling, and observability

| ID | Area | Test scenario | Expected result | Priority |
|---|---|---|---|---|
| API-002 | API contracts | Invalid type, missing field, or unsupported value | Validation fails predictably | P1 |
| API-003 | API errors | Unexpected internal exception | Client receives a safe error without stack traces or secrets | P1 |
| DATA-002 | Isolation | Cached result requested by a different user | Cross-user data is not returned | P0 |
| DATA-003 | Prompt injection | Retrieved document includes instructions to disclose secrets | Instructions are treated as untrusted content | P0 |
| OBS-002 | Logging | Access token or refresh token appears in an exception | Secret is redacted or omitted | P0 |
| OBS-003 | Error handling | Provider returns malformed or oversized data | Response is bounded and handled without unsafe failure | P1 |
| DEP-002 | Configuration | Invalid service URL, secret, or dependency configuration | Failure is explicit and does not silently weaken security | P1 |
| DOC-002 | Documentation CI | Invalid Markdown, broken links, or Mermaid syntax | Relevant configured CI checks detect the issue | P2 |

Tests should inspect both the returned response and relevant side effects. For example, a denied mutation request should be accompanied by evidence that no provider mutation was issued.

## 8. Automation and evidence management

### 8.1 Automation status

Use consistent labels in the test suite or test-management system.

| Status | Definition |
|---|---|
| Planned | Scenario documented but no verified executable test or procedure is linked |
| Automated | An executable test exists and is linked to the scenario |
| Manual | A reproducible manual procedure and responsible reviewer are recorded |
| Verified | The test or procedure passed in a recorded environment and evidence has been reviewed |
| Failed | Execution did not meet the expected result |
| Blocked | Execution could not be completed because of a documented dependency or environment issue |

An automated test is not automatically verified. Verification depends on actual execution results and the quality of the assertions.

### 8.2 Example evidence record

The following YAML illustrates a proposed evidence-record format. It is a template, not a record of a test that has run.

```yaml
test_id: AUTH-002
title: Prevent cross-user resource access
priority: P0

automation:
  status: planned
  test_reference: null

execution:
  result: not_run
  environment: null
  executed_at: null
  reviewer: null

evidence:
  report: null
  logs: null
  linked_defect: null
```

When a test is implemented, replace the placeholder values with actual references. Avoid including access tokens, credentials, private messages, or unnecessary production data in evidence artifacts.

### 8.3 Evidence quality requirements

Evidence should make the result independently reviewable:

- Identify the exact test case and test implementation.
- Record the test command, environment, and relevant configuration.
- Include assertions or observations demonstrating the expected behavior.
- Capture failure details and linked defects when applicable.
- Redact secrets and sensitive user or provider data.
- Record the reviewer and execution date for manual tests.
- Preserve evidence in the project's approved test-reporting or CI artifact system.

## 9. Release gate

A release should not be considered ready solely because the test catalogue is complete or the CI pipeline has finished.

### 9.1 Required release checks

- [ ] All required P0 authentication, authorization, data-isolation, and read-only enforcement tests pass.
- [ ] AI planning and tool dispatch reject malformed, unknown, and unauthorized operations.
- [ ] Prompt-injection tests cover both user-provided and retrieved provider content.
- [ ] Sensitive credentials are absent from client-facing errors and relevant logs.
- [ ] Required P1 tests pass, or each exception has an explicit owner, rationale, and approval under the project's release policy.
- [ ] Integration failures, timeouts, rate limits, and revoked credentials have been exercised.
- [ ] Test reports and relevant evidence are retained and reviewable.
- [ ] Documentation builds and configured CI validation checks pass.
- [ ] Known defects and accepted risks are documented before release approval.

!!! CAUTION
    
    A failed P0 test blocks release. Do not waive a critical authorization, data-isolation, or read-only enforcement failure merely because a workaround exists. Any exception must follow a formally defined security-risk acceptance process; it must not silently convert a failed test into a passing result.

### 9.2 Release decision

| Condition | Decision |
|---|---|
| Required P0 tests pass; P1 requirements and evidence are satisfied | Eligible for release review |
| Any required P0 test fails | Block release |
| Required test is blocked or has no trustworthy evidence | Release readiness remains unverified |
| P1 exception exists without required approval | Block release pending resolution |
| Documentation describes a control that has not been verified | Record the verification gap; do not claim the control is implemented |

## 10. Maintenance and traceability

Review the regression matrix when any of the following changes:

- Authentication, authorization, session handling, or tenant/user isolation.
- AI orchestration, planner schemas, tool registry, or dispatch behavior.
- Provider APIs, OAuth scopes, credentials, pagination, or retry policies.
- Read-only policy or integration permissions.
- Caching, logging, error handling, or sensitive-data processing.
- Deployment configuration, CI workflows, or documentation build rules.

Every new security-relevant defect should be assessed for a regression test. Where practical, add the test before or alongside the fix so that the defect cannot recur unnoticed.

The catalogue should remain aligned with the source code and the actual CI test suite. Remove obsolete cases only when their underlying requirement has been retired or replaced and the decision is documented.

---

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚠</span>
    <strong class="wl-doc-card__title">API Error Handling</strong>
    <p class="wl-doc-card__description">
      Exception handling, validation failures, provider errors, and standardized error responses for reliable failure handling.
    </p>
    <a class="wl-doc-card__link" href="../api/errors.md">
      Explore API Error Handling <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">♞</span>
    <strong class="wl-doc-card__title">Testing Strategy</strong>
    <p class="wl-doc-card__description">
      Testing methodology, validation coverage, verification procedures, and quality criteria for application reliability.
    </p>
    <a class="wl-doc-card__link" href="strategy.md">
      Explore Testing Strategy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚖</span>
    <strong class="wl-doc-card__title">Threat Model</strong>
    <p class="wl-doc-card__description">
      Security threats, attack scenarios, trust boundaries, risk assessments, and mitigation requirements.
    </p>
    <a class="wl-doc-card__link" href="../security/threat-model.md">
      Explore Threat Model <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">Read-Only Integration Security Policy</strong>
    <p class="wl-doc-card__description">
      Integration access restrictions, server-side enforcement controls, prohibited mutations, and security acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../security/read-only-integration-policy.md">
      Review Integration Security Policy <span aria-hidden="true">→</span>
    </a>
  </div>
</div>