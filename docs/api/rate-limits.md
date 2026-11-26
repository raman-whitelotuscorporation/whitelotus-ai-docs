---
title: API Rate Limits and Operational Limits
description: Rate limiting, bounded requests, provider throttling, timeout handling, and verification guidance for WhiteLotusAI APIs and integrations.
---

# :material-speedometer: API Rate Limits and Operational Limits

Understand how WhiteLotusAI should bound incoming requests, protect service resources, and handle throttling across external integrations.

!!! info "Documentation status"

    **Baseline: Two distinct source-implemented Redis limiters identified; runtime threshold and deployment configuration still require verification.**

    This page distinguishes observed source declarations from verified enforcement. A configured default, plugin metadata field, or provider policy must not be treated as an enforced application limit without supporting evidence.

## 1. Purpose and Scope

Rate limits and operational bounds help prevent resource exhaustion, control dependency usage, and keep API behavior predictable under normal and abnormal workloads.

This document covers the following controls:

<div class="grid cards" markdown>

-   :material-speedometer: **Request throttling**

    ---

    Limit request frequency by user, client, IP address, or another defined scope.

-   :material-database-lock: **Bounded queries**

    ---

    Constrain result counts, pagination, request bodies, and expensive operations.
</div>
<div class="grid cards" markdown>
-   :material-timer-outline: **Timeouts and retries**

    ---

    Bound dependency waits and prevent uncontrolled retry behavior.

-   :material-shield-check: **Abuse prevention**

    ---

    Protect application resources and handle external provider throttling safely.

</div>

The inspected repository implements two different Redis-backed rate limiters: one in the REST API proxy for authenticated Chat streaming requests, and one in the Chat plugin registry for provider tool calls. These controls have different keys, windows, failure behavior, and configuration names. Provider-side quotas are separate and are not established by these application limiters.

## 2. How Limits Fit Into the Request Flow

The current code has two application-level rate-limit paths. The REST gateway limits `POST /api/chat/stream` requests after the caller has been authenticated. The Chat plugin registry applies a separate limit to each tool invocation using the authenticated tenant, user, plugin, and tool name.

```mermaid
flowchart TD
    Client["Authenticated browser/client"] --> Gateway["REST API gateway"]
    Gateway --> Stream{"POST /api/chat/stream?"}
    Stream -->|Yes| RestLimit["REST Redis sliding-window limiter"]
    Stream -->|Other proxied request| Proxy["Gateway proxy routing"]
    RestLimit -->|Allowed| Chat["Chat service :8001"]
    RestLimit -->|Exceeded| Reject["HTTP 429 + Retry-After"]
    Chat --> Agent["Model-driven agent loop"]
    Agent --> Registry["Plugin registry"]
    Registry --> ToolLimit["Per tenant/user/plugin/tool
Redis counter with 60-second TTL"]
    ToolLimit -->|Allowed| Provider["Integration tool execution"]
    ToolLimit -->|Exceeded| ToolReject["Tool call rejected"]

    classDef entry fill:#E8F0FE,stroke:#3267A8,color:#17365D
    classDef control fill:#E4F5EA,stroke:#27804A,color:#174B2A
    classDef failure fill:#FCE8E6,stroke:#C65D54,color:#632B26
    classDef dependency fill:#FFF0D9,stroke:#B7791F,color:#704214
    class Client,Gateway entry
    class Stream,RestLimit,ToolLimit control
    class Reject,ToolReject failure
    class Chat,Agent,Registry,Proxy,Provider dependency
```

The Chat tool counter is an atomic Redis `INCR` with a 60-second expiry established on the first increment (or repaired when a key lacks a TTL). It is a fixed-expiry counter window, not the same sorted-set sliding-window algorithm used by the REST gateway.

!!! note "Limits are not interchangeable"
    `RATE_LIMITER_ENABLED` controls the REST gateway limiter; `RATE_LIMIT_ENABLED` controls Chat tool-call limiting. Enabling one does not enable the other. The `.env.example` sets the REST limiter to `false`, while the REST settings code defaults it to `true` when the variable is absent.

## 3. Types of Operational Limits

| Control | Current source behavior | Configuration / evidence |
|---|---|---|
| REST Chat request rate | Sliding window per authenticated user on `POST /api/chat/stream`; defaults to 20 requests per 60 seconds; rejected requests return HTTP `429` and `Retry-After`. Redis errors fail open. | `RATE_LIMITER_ENABLED`, `CHAT_RATE_LIMIT`, `CHAT_RATE_WINDOW`, `LIMITER_REDIS_URI` in `rest_api/package/app/settings.py` and `api/proxy.py`. |
| Chat provider tool rate | Redis counter scoped to tenant, user, plugin, and tool; default is 20 calls per 60-second key TTL. | `RATE_LIMIT_ENABLED`, `RATE_LIMIT_FAIL_CLOSED_WRITES`, `REDIS_URL` in Chat settings and `plugins/ratelimit.py`. |
| Read-tool cap | Effective read limit is the lower of the tool's `rate_limit` or default 20 and `INTEGRATION_READ_RATE_LIMIT` (default 60); zero disables this extra read cap. | `INTEGRATION_READ_RATE_LIMIT`, `ToolDefinition.rate_limit`, registry dispatch. |
| Tool execution timeout | `timeout_seconds` on a tool overrides the default; default `PLUGIN_CALL_TIMEOUT` is 30 seconds. | Chat settings, `plugins/registry.py`. |
| Chat execution bounds | Agent loop has explicit step, wall-time, and parallel-step bounds. | `MAX_EXECUTION_STEPS`, `MAX_EXECUTION_WALL_SECONDS`, `MAX_PARALLEL_STEPS` and related settings; verify effective values in deployment configuration. |
| Document upload size | REST API default upload limit is 20 MB; Nginx sets a 25 MB request-body limit in production configuration. | `MAX_DOCUMENT_SIZE_MB`; `nginx/nginx.conf`. The effective limit is the lower bound along the request path. |
| Provider quotas | Provider-specific quotas and throttling are external controls; application-level tool limits do not establish provider quota compliance. | Verify provider responses, Retry-After behavior, and retry logic for each client. |

### 3.1 Distinguish defaults from enforced maximums

A default is used when a setting or parameter is omitted. A server-side limit is enforced by the code that rejects excess work. In this repository, the gateway and Chat tool limiters are enforced in their respective request paths, while provider metadata `rate_limit` values are inputs to the Chat limiter rather than provider API quotas.

The REST limiter's sorted-set algorithm removes timestamps older than the configured window, counts remaining entries, and returns `429` when the count reaches the configured threshold. The Chat tool limiter increments a tenant/user/plugin/tool Redis counter and sets a 60-second TTL on the first increment. Do not describe these as a single shared limiter.

The Chat tool registry uses the `ToolDefinition.rate_limit` value when present and defaults to 20. Current explicit source values include:

| Provider | Tool-specific values | Other tools |
|---|---|---|
| Gmail | `draft_email`: 10; `send_email`, `reply_email`, `forward_email`: 5 | Default 20 |
| Slack | `get_thread_replies`: 1; `send_message`, `update_message`, `delete_message`: 10 | Default 20 |
| Microsoft Teams | Read tools: 30; `send_message`, `update_message`, `delete_message`: 10 | No additional tool without a declared value |
| Google Calendar, Drive, Jira | No tool-specific values found in the current tool definitions | Default 20 |

The effective read-tool limit is additionally capped by `INTEGRATION_READ_RATE_LIMIT` when it is greater than zero.

## 4. Integration-Specific Review

Provider tool limits are application metadata passed to the Chat registry. They are not provider quota declarations and do not guarantee that the provider will accept the same request rate.

| Integration | Source-declared Chat tool rates | Remaining verification |
|---|---|---|
| Gmail | `draft_email`: 10; `send_email`, `reply_email`, `forward_email`: 5; remaining tools default to 20 | Test limit enforcement per user/tool and check Gmail 429 handling and retry behavior. |
| Slack | `get_thread_replies`: 1; send/update/delete message: 10; other tools default to 20 | Confirm tier-specific Slack quotas, channel-level throttling, and retry behavior. |
| Microsoft Teams | Registered read tools: 30; send/update/delete message: 10 | Verify Microsoft Graph throttling responses and retry behavior. |
| Google Calendar | Default 20 per tool | Verify Calendar API 429 handling and pagination bounds. |
| Google Drive | Default 20 per tool | Verify Drive API throttling and multi-page retrieval bounds. |
| Jira | Default 20 per tool | Verify Jira rate-limit headers, retries, and pagination behavior. |

!!! warning "Source metadata vs provider quota"
    The configured number in a `ToolDefinition` is enforced by the Chat registry's local Redis limiter. It does not mean the provider grants that quota, nor does it cover calls that bypass the Chat plugin registry and invoke Integrations HTTP routes directly.

### 4.1 Provider throttling and retries

The application limiters do not establish that every provider client correctly handles upstream throttling. Inspect the provider client implementation and test each relevant status/header/retry path separately. Do not apply automatic retries to non-idempotent operations unless an idempotency design supports them.

## 5. Recommended Enforcement Policy

The following table describes a policy to validate and implement where appropriate. It is not an inventory of confirmed production controls.

| Control | Recommended behavior | Verification method |
|---|---|---|
| Request throttling | Define scope, threshold, and time window | Send requests above the threshold and inspect responses |
| Input validation | Reject invalid and out-of-range values | Test missing, malformed, negative, zero, and excessive values |
| Result bounds | Enforce maximum page sizes and aggregate work limits | Request oversized pages and follow multiple-page sequences |
| Timeouts | Set finite connection and read/operation timeouts | Simulate slow or unresponsive dependencies |
| Retries | Bound attempts and total elapsed time | Simulate transient errors and repeated throttling |
| Concurrency | Bound simultaneous expensive operations where necessary | Run controlled concurrent requests |
| Error responses | Return appropriate status codes without exposing secrets | Inspect response bodies and application logs |
| Observability | Record limit events and dependency failures safely | Verify structured logs and operational metrics |

### 5.1 Rate-limit response semantics

For HTTP APIs, use status codes according to the failure condition and the application's established error contract.

| Condition | Typical response | Notes |
|---|---|---|
| Request rate exceeded | `429 Too Many Requests` | Include retry guidance when it can be determined reliably |
| Invalid request parameters | `422 Unprocessable Content` or the established validation response | Follow the API's actual validation contract |
| Request body too large | `413 Content Too Large` | Enforce the limit at an appropriate server or application boundary |
| Upstream timeout | `504 Gateway Timeout` where applicable | Map the failure according to the gateway's documented behavior |
| Upstream service unavailable | `502 Bad Gateway` or `503 Service Unavailable`, as appropriate | Avoid exposing internal provider details |

The REST Chat-stream limiter explicitly returns HTTP `429` with a `Retry-After` header when its sorted-set window is exceeded. The Chat tool limiter raises `PermissionError` with a tool-specific message when its counter exceeds the limit; do not describe that internal rejection as an HTTP `429` without tracing the caller that maps the exception. The other response rows remain general guidance, not claims about all routes.

## 6. Configuration and Testing Examples

The following examples are reference patterns. They are not drop-in production configuration and must be adapted to the actual middleware, HTTP client, and provider implementation.

=== "Input validation"

    Use explicit constraints on caller-controlled numeric parameters.

    ```python
    from fastapi import Query

    async def search_items(
        limit: int = Query(default=10, ge=1, le=100),
    ):
        # Pass the validated limit to the downstream query.
        ...
    ```

    **Verify:** the actual route uses the constraint and downstream code cannot silently replace it with an unbounded value.

=== "Timeouts"

    Configure finite timeouts for external HTTP requests.

    ```python
    import httpx

    timeout = httpx.Timeout(
        10.0,
        connect=3.0,
    )

    async with httpx.AsyncClient(timeout=timeout) as client:
        response = await client.get(provider_url)
        response.raise_for_status()
    ```

    **Verify:** the selected values fit the provider operation, retries are included in the overall latency budget, and all relevant client paths use equivalent safeguards.

=== "Rate-limit testing"

    Test both sides of the configured threshold using the actual limiter and its intended scope.

    ```python
    def test_rate_limit_policy(client):
        # Replace with the real route, authentication,
        # configured threshold, and expected response.
        first = client.get("/api/example")

        assert first.status_code == 200
    ```

    **Verify:** this illustrative test does not establish a rate limit by itself. Add tests for requests exceeding the configured threshold, reset behavior, and isolation between users or clients.

!!! warning "Environment sample differs from REST source default"

    `.env.example` sets `RATE_LIMITER_ENABLED=false` for the REST proxy limiter, while the REST settings default is `true` when the variable is absent. Verify the effective environment value before release. Chat tool limiting uses the separate `RATE_LIMIT_ENABLED` setting and defaults to enabled.

## 7. Verification Checklist

Use this checklist during source reviews, releases, and security testing.

### :material-web: Application and gateway

- [ ] Verify the REST limiter applies only to authenticated `POST /api/chat/stream` requests and inspect its `RATE_LIMITER_ENABLED`, threshold, and window settings.
- [ ] Verify Chat tool limiter keys isolate tenant, user, plugin, and tool; inspect read/write failure behavior when Redis is unavailable.
- [ ] Confirm the environment value of `RATE_LIMITER_ENABLED`; `.env.example` disables it.
- [ ] Identify request-throttling middleware and configuration.
- [ ] Determine whether limits are per user, IP, client, tenant, or shared instance.
- [ ] Verify limiter behavior across multiple workers or replicas.
- [ ] Confirm maximum request-body size.
- [ ] Inspect endpoint parameters for defaults, minimums, and maximums.
- [ ] Confirm errors use the established response format.

### :material-connection: Integrations and dependencies

- [ ] Verify external connection and read timeouts.
- [ ] Inspect pagination loops for termination and bounded aggregate work.
- [ ] Verify attachment and file-download size controls where applicable.
- [ ] Test provider throttling and retry behavior.
- [ ] Confirm retry budgets and backoff behavior.
- [ ] Ensure non-idempotent operations are not retried unsafely.
- [ ] Confirm credentials and sensitive payloads are excluded from logs.

### :material-rocket-launch: Runtime and release evidence

- [ ] Test malformed, negative, zero, and excessive limit values.
- [ ] Exercise slow dependencies and upstream failures.
- [ ] Test concurrent requests against expensive endpoints.
- [ ] Verify rejected requests do not trigger unintended external side effects.
- [ ] Record the source revision, environment, test date, and outcome.
- [ ] Update this page when implementation or deployment behavior changes.

## 8. Verification and Reporting

Use consistent classifications to distinguish implementation evidence from runtime evidence.

| Classification | Meaning |
|---|---|
| **Source verified** | The enforcing code or configuration has been identified in a specific source revision. |
| **Runtime verified** | Controlled tests demonstrate the expected behavior in a recorded environment. |
| **Provider-defined** | The limit originates from an external provider's policy or quota. |
| **Not verified** | Available evidence does not establish the limit or its enforcement. |
| **Not applicable** | The control does not apply to the component under review. |

A source-verified control is not automatically runtime-verified. A runtime test is also scoped to the tested version, configuration, and environment.

For each confirmed limit, record the following evidence:

| Evidence field | What to record |
|---|---|
| Component or endpoint | Exact service, route, or integration operation |
| Limit and scope | Threshold, unit, time window, and affected identity or resource |
| Enforcement point | Middleware, validation, client, provider, or infrastructure |
| Source revision | Commit or release identifier |
| Test environment | Deployment and relevant configuration |
| Test result | Expected behavior, observed behavior, and failure cases |
| Review date | Date of the latest successful verification |

## 9. Operational Guidance

When a limit is exceeded or a dependency becomes throttled:

1. Identify whether the restriction originates in WhiteLotusAI, its infrastructure, or the external provider.
2. Check the affected endpoint, integration, and configured request parameters.
3. Inspect sanitized logs and metrics for repeated requests, timeout patterns, and retry amplification.
4. Verify that retries remain within the configured attempt and elapsed-time budgets.
5. Adjust limits only after evaluating service capacity, provider quotas, and user impact.
6. Document the change and repeat the relevant verification tests.

!!! tip "Operational principle"

    Prefer predictable rejection and bounded work over allowing requests to consume resources indefinitely. Limits should be explicit, observable, testable, and appropriate to the operation they protect.


---
## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">API Overview</strong>
    <p class="wl-doc-card__description">
      API architecture, service boundaries, gateway responsibilities, and request routing.
    </p>
    <a class="wl-doc-card__link" href="overview.md">
      Explore API Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⇄</span>
    <strong class="wl-doc-card__title">API Endpoints</strong>
    <p class="wl-doc-card__description">
      Endpoint inventory, HTTP methods, route definitions, and service-level responsibilities.
    </p>
    <a class="wl-doc-card__link" href="endpoints.md">
      Explore API Endpoints <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">API Authentication</strong>
    <p class="wl-doc-card__description">
      Authentication mechanisms, token handling, and access-control requirements for API requests.
    </p>
    <a class="wl-doc-card__link" href="authentication.md">
      Explore API Authentication <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚠</span>
    <strong class="wl-doc-card__title">API Error Handling</strong>
    <p class="wl-doc-card__description">
      Exception handling, validation failures, error responses, and failure-handling conventions.
    </p>
    <a class="wl-doc-card__link" href="errors.md">
      Explore API Error Handling <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

[^verification]: Verification is scoped to the source revision, environment, and test conditions recorded in the evidence. Provider policies and deployment configuration can change independently of application code.
