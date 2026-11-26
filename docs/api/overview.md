---
title: API Reference
description: Source-derived overview of WhiteLotusAI gateway routes, integration endpoints, authentication considerations, and outstanding API verification work.
---

# :material-api: API Reference

This page summarizes the HTTP API surfaces identified during source-code inspection of WhiteLotusAI. It is intended as an engineering orientation page, not as a complete OpenAPI contract.

!!! warning "Reference status: source-derived; runtime verification pending"
    The route inventory below does **not** certify that every endpoint is operational, secure, externally reachable, tested, or available in a deployed environment. Confirm the implementation, configuration, tests, and deployed routing before treating an entry as a client-facing API contract.

Detailed integration behaviour belongs in the corresponding integration pages. Request and response schemas, authentication requirements, status codes, and side effects must be verified against the relevant implementation before being documented as guaranteed behaviour.


## 1. API architecture

WhiteLotusAI uses a REST API gateway alongside supporting services. The gateway's API root is configurable through `API_ROOT`, which defaults to `/api` in the inspected source.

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

flowchart TB
    Client["Client<br/>or<br/>frontend"]
    Gateway["REST API<br/>gateway<br/>FastAPI"]

    subgraph GatewayRoutes["Gateway route surface"]
        direction TB
        Auth["Authentication"]
        Profile["Profile<br/>management"]
        Sessions["Sessions"]
        Admin["Administration"]
        Organizations["Organizations"]
        Memory["User memory"]
        RAG["RAG endpoints"]
        Proxy["Chat<br/>and<br/>proxy routing"]
    end

    subgraph Supporting["Supporting service surfaces"]
        direction TB
        Chat["Chat service<br/>Streaming<br/>and<br/>chat\n processing"]
        Integrations["Integrations\n service<br/>Provider\n operations,<br/>OAuth,<br/>webhooks,<br/>MCP"]
        Broker[("RabbitMQ broker")]
        User["User worker<br/>RabbitMQ"]
        SessionService["Session worker<br/>RabbitMQ"]
        RAGService["RAG worker<br/>RabbitMQ"]
    end

    Client --> Gateway
    Gateway --> Auth
    Gateway --> Profile
    Gateway --> Sessions
    Gateway --> Admin
    Gateway --> Organizations
    Gateway --> Memory
    Gateway --> RAG
    Gateway --> Proxy

    Proxy -.->|"Effective route<br/>depends on<br/>configuration"| Chat
    Gateway -.->|"Configured service<br/>routing"| Integrations
    Gateway -->|"AMQP request/reply"| Broker
    Broker -->|"Worker queue"| User
    Broker -->|"Worker queue"| SessionService
    Broker -->|"Worker queue"| RAGService

    %% Pastel fills with category-specific colored outlines.

    classDef client fill:#E8F0FE,stroke:#2563EB,stroke-width:1.5px,color:#23345B
    classDef gateway fill:#EDE9FE,stroke:#7C3AED,stroke-width:2px,color:#3B267A
    classDef route fill:#E0E7FF,stroke:#6366F1,stroke-width:1.5px,color:#312E81
    classDef broker fill:#FFF2CC,stroke:#D97706,stroke-width:1.5px,color:#7C3E00
    classDef service fill:#DDF5E5,stroke:#059669,stroke-width:1.5px,color:#16452B

    class Client client
    class Gateway gateway
    class Auth,Profile,Sessions,Admin,Organizations,Memory,RAG,Proxy route
    class Broker broker
    class Chat,Integrations,User,SessionService,RAGService service

    %% Transparent containers preserve the active documentation theme.

    style GatewayRoutes fill:transparent,stroke:#7C3AED,stroke-width:1.5px,color:inherit
    style Supporting fill:transparent,stroke:#059669,stroke-width:1.5px,color:inherit

    %% Neutral connectors remain legible across themes.

    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

<small>The diagram is a logical orientation map, not a deployment topology or confirmation that every path is exposed. Verify the actual route mapping and service communication for the target environment.</small>

| API surface | Responsibility identified in source | Runtime interface |
| --- | --- | --- |
| REST API gateway | Auth, profile, admin, organizations, sessions, user memory, RAG, and proxy routes | FastAPI HTTP on `8000` |
| Chat service | Chat streaming, plugin management, tool schemas, health, and internal dispatch | FastAPI HTTP on `8001`; also consumes RabbitMQ |
| Integrations service | Provider HTTP routes, webhooks, OAuth metadata/flows, and MCP | FastAPI HTTP on `8006` |
| User worker | User, organization, membership, invitation, and OAuth-token handlers | RabbitMQ consumer; no HTTP server in its current entry point |
| Session worker | Session, message history, summaries, and durable user-memory handlers | RabbitMQ consumer; no HTTP server in its current entry point |
| RAG worker | Document ingestion, vector persistence, retrieval, and document operations | RabbitMQ consumer; no HTTP server in its current entry point |

!!! note "Configuration is not deployment evidence"
    The inspected gateway configuration includes internal service URL defaults such as `http://chat:8001` and `http://integrations:8006`. These are configurable defaults; they do not establish the deployed network topology or prove that a route is reachable.

## 2. Gateway endpoint inventory

The paths below were identified in the gateway route definitions. Unless overridden by configuration, the gateway API prefix is `/api`. The gateway also registers `GET /api/` for its root response and `GET /api/health` for health status; the prefix is configurable through `API_ROOT`.

=== "**Authentication**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `POST` | `/api/auth/register` | Register a user |
    | `POST` | `/api/auth/login` | Authenticate a user |
    | `POST` | `/api/auth/refresh` | Refresh authentication |
    | `POST` | `/api/auth/logout` | Log out an authenticated user |

    Source: `rest_api/package/app/api/auth.py`

    The authentication router defines the endpoints for user registration, login, token refresh, and logout. Verify credential validation, password handling, token generation and expiration, refresh-token validation, logout behaviour, and error handling against the implementation and tests. 

=== "**Profile management**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `GET` | `/api/profile` | Retrieve the profile |
    | `PUT` | `/api/profile` | Update the profile |
    | `PUT` | `/api/profile/password` | Update the password |

    Source: `rest_api/package/app/api/profile.py`

    The profile router declares a `JWTBearer` dependency. Verify the precise authentication and authorization behaviour against the implementation and tests before relying on it.

=== "**Organizations**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `GET` | `/api/organizations/me` | Retrieve the caller's organization |
    | `GET` | `/api/organizations/members` | List organization members |
    | `GET` | `/api/organizations/invitations` | List invitations (administrator check in route) |
    | `POST` | `/api/organizations/invitations` | Create an invitation |
    | `POST` | `/api/organizations/invitations/{invitation_id}/reissue` | Reissue an invitation |
    | `PUT` | `/api/organizations/members/{user_id}/role` | Update a member role |
    | `DELETE` | `/api/organizations/members/{user_id}` | Remove an organization member |

    Source: `rest_api/package/app/api/organizations.py`

    The router declares `JWTBearer`; invitation and membership-management handlers also check the caller's organization role. Verify tenant membership and downstream enforcement with negative tests.

=== "**User memory**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `GET` | `/api/memory` | List the caller's durable memories |
    | `POST` | `/api/memory` | Add a memory |
    | `PATCH` | `/api/memory/{memory_id}` | Update a memory |
    | `DELETE` | `/api/memory/{memory_id}` | Delete a memory |
    | `DELETE` | `/api/memory` | Clear the caller's memories |
    | `PUT` | `/api/memory/enabled` | Enable or disable durable memory |

    Source: `rest_api/package/app/api/memory.py`

    The router declares `JWTBearer` and delegates to the Session worker through RabbitMQ. These are durable user-memory controls, separate from expiring Chat working memory in Redis.

=== "**Sessions**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `POST` | `/api/session` | Create a session |
    | `GET` | `/api/session/sessions` | List sessions |
    | `GET` | `/api/session/{session_id}` | Retrieve a session |
    | `GET` | `/api/session/{session_id}/history` | Retrieve session history |
    | `PATCH` | `/api/session/{session_id}` | Update a session |
    | `DELETE` | `/api/session/{session_id}` | Delete a session |

    Source: `rest_api/package/app/api/session.py`

    Session operations may access or modify user-associated data. Verify ownership checks, input validation, and side effects at the route level.

=== "**Administration**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `GET` | `/api/admin/users` | List users |
    | `PUT` | `/api/admin/users/{user_id}/role` | Update a user's role |
    | `DELETE` | `/api/admin/users/{user_id}` | Delete a user |

    Source: `rest_api/package/app/api/admin.py`

    The administration router declares a `JWTBearer` dependency. That dependency alone does not establish that role-based authorization is correctly enforced for every operation.

=== "**Retrieval-augmented generation (RAG)**"

    | Method | Path | Purpose |
    | --- | --- | --- |
    | `POST` | `/api/rag/ingest` | Submit content for ingestion |
    | `POST` | `/api/rag/ingest/file` | Submit a file for ingestion |
    | `POST` | `/api/rag/search` | Search indexed content |
    | `GET` | `/api/rag/documents` | List documents |
    | `DELETE` | `/api/rag/document/{doc_id}` | Delete a document |
    | `POST` | `/api/rag/document/{doc_id}/publish` | Publish a document |

    Source: `rest_api/package/app/api/rag.py`

    Ingestion, deletion, and publication are state-changing operations. Verify request validation, authorization, storage effects, and error behaviour in the implementation.

### 2.1 Chat and gateway proxying

The gateway contains a chat router and registers a catch-all proxy router after the other routers. The existence of a chat router does not prove that it directly implements every chat endpoint.

The separate Chat service registers its router under `/api/chat-svc`. Its current declared routes are `POST /stream`, `GET /ping`, `POST /internal/dispatch`, `POST /internal/dispatch/call`, `GET /tools/schemas`, `GET /health/plugins`, `GET /plugins`, `POST /plugins/{plugin_name}/connect`, and `DELETE /plugins/{plugin_name}/connect` (paths below the `/api/chat-svc` prefix).

Relevant source locations:

- `rest_api/package/app/api/chat.py`
- `rest_api/package/app/api/proxy.py`
- `rest_api/package/app/main.py`
- `chat/package/app/handlers/chat_handlers.py`
- `chat/package/app/main.py`

The final externally used chat URL depends on gateway proxy routing and deployment configuration. Confirm the effective route before publishing a client-facing example.

## 2.2 Integrations API surface

The integrations service registers integration and webhook routers under `/api/integrations-svc`. OAuth and MCP routers are registered separately.

The following endpoint families were identified in `integrations/package/app/handlers/integration_handlers.py`. These entries describe the inventory found in source; they are not a complete request/response specification.

| Integration or function | Identified route families |
| --- | --- |
| Integration status | `GET /ping`, `GET /status`, `PUT /connections/{plugin_name}` |
| [:material-jira: Jira](../integrations/jira.md) | OAuth routes; project and issue reads; issue creation |
| [:material-slack: Slack](../integrations/slack.md) | OAuth routes; channel and history reads; message sending |
| [:material-google-drive: Google Drive](../integrations/google-drive.md) | OAuth routes; file listing, retrieval, search, creation, update, copy, move, and permission management |
| [:material-gmail: Google Gmail](../integrations/gmail.md) | OAuth routes; message, thread, inbox, search, labels, drafts, statistics, attachments, and message mutations |
| [:material-calendar: Google Calendar](../integrations/google-calendar.md) | OAuth routes; event listing, creation, and deletion |
| [:material-microsoft-teams: Microsoft Teams](../integrations/microsoft-teams.md) | OAuth routes; teams, channels, messages, members, user information, and search; message sending; token retrieval |

Consult the relevant integration documentation for details. Verify exact paths, parameters, payloads, and response schemas against the handlers and provider clients. Do not infer the full external URL for a route family from this table alone.

### 2.3 Webhooks

The source contains webhook routes for Jira, Slack, and Microsoft Teams:

- `POST /api/integrations-svc/webhooks/jira`
- `POST /api/integrations-svc/webhooks/slack`
- `POST /api/integrations-svc/webhooks/teams`

Source: `integrations/package/app/handlers/webhook_handlers.py`

Webhook signature verification, request authenticity, replay protection, and event handling must be reviewed and tested independently.

### 2.4 OAuth and MCP endpoints

The integrations service defines OAuth- and MCP-related routes, including:

| Method | Path | Area |
| --- | --- | --- |
| `GET` | `/.well-known/oauth-authorization-server` | OAuth metadata |
| `GET` | `/.well-known/oauth-protected-resource` | Protected-resource metadata |
| `GET` | `/oauth/authorize` | Authorization flow |
| `POST` | `/oauth/token` | Token exchange |
| `GET` | `/oauth/google/callback` | Google OAuth callback |
| `POST` | `/mcp` | MCP endpoint |
| `GET` | `/mcp/health` | MCP health check |

These routes are registered separately from the `/api/integrations-svc` integration and webhook routers. Their actual accessibility depends on service exposure and deployment routing.

Relevant source locations:

- `integrations/package/app/mcp/oauth.py`
- `integrations/package/app/mcp/server.py`
- `integrations/package/app/main.py`

!!! warning "Verify security per endpoint"
    Do not assume that OAuth, MCP, webhook, integration, and gateway endpoints share the same authentication model. Verify each endpoint's security requirements and exposure individually.

## 3. Authentication and authorization

Authentication and authorization requirements must be documented per route; they should not be inferred from the service name or HTTP method.

The inspected gateway source includes a `JWTBearer` dependency on the logout, profile, session, administration, and RAG routers. Registration, login, and refresh serve different authentication purposes.

Integration handlers also use user-identifying headers, internal-service credentials, OAuth state, and provider tokens in different flows. The presence of a header or token lookup is not, on its own, evidence that user identity and resource ownership are securely enforced.

For each endpoint, verify and document:

- Whether authentication is required.
- The accepted credential or token type.
- How the authenticated user is identified.
- Whether resource-level authorization is checked.
- Whether internal-service authentication is required.
- Whether provider credentials are resolved for the correct user.
- How expired, revoked, or invalid credentials are handled.

!!! danger "Credential handling"
    Never place real access tokens, refresh tokens, client secrets, API keys, or other credentials in documentation, logs, examples, or issue reports. Use clearly fictional placeholders in sample requests.

## 4 Read-only operating requirement

WhiteLotusAI's current documentation work treats read-only integration behaviour as a requirement that must be verified against the application.

The source inventory contains state-changing route families, including message sending, issue creation, calendar event creation and deletion, file modification, permission changes, email mutations, and document management operations. Their presence in source is an audit finding; it does not prove that every operation is exposed to every user or has been exercised successfully.

!!! danger "Read-only enforcement requires server-side evidence"
    Verification must establish that prohibited write operations are blocked server-side across all applicable entry points. Hiding a frontend action, relying on model confirmation, or omitting a tool from the user interface is not sufficient evidence of a system-wide restriction.

[Read the Read-Only Integration Policy](../security/read-only-integration-policy.md){ .md-button }

## 5. Interactive API documentation

The gateway configures Swagger UI at `/api/docs` when `DEVELOP` is enabled. The inspected source disables the gateway Swagger UI URL otherwise. The chat and integrations services similarly condition their `/docs` routes on development configuration.

Availability depends on the running service, configuration, and network exposure. Do not assume development API documentation is available or should be exposed publicly in production.

Use a generated schema as a verification aid, not as a substitute for reviewing authentication, authorization, side effects, and observed runtime behaviour.

## 6. Errors and validation

The gateway registers exception handlers for HTTP exceptions, request-validation errors, custom HTTP exceptions, and unexpected exceptions. Its application configuration also declares response documentation for HTTP `404` and validation `422` responses.

This does not establish that every service returns the same error format or that all error responses are safe and consistent.

For each endpoint, record:

- Expected success status codes and response bodies.
- Validation failures and their status codes.
- Authentication and authorization failures.
- Not-found and conflict behaviour, where applicable.
- Provider API errors and timeouts.
- Whether internal exception details or sensitive values could be exposed.

[Read API Error Handling](errors.md){ .md-button }

## 7. Compatibility and versioning

The inspected source snapshot does not establish a single, consistent versioning contract for all gateway and integration routes. Do not assume every endpoint is versioned or that backward compatibility is guaranteed.

When an API change is introduced, document the affected routes, request and response changes, compatibility impact, migration requirements, and any deprecation period that is actually implemented.

## 8. Open documentation and verification findings

The following findings remain open until supported by source review, tests, or runtime evidence.

| ID | Finding | Evidence needed |
| --- | --- | --- |
| API-01 | Full request and response contracts are not documented for every route. | Route handlers, validation models, generated schema, and tests |
| API-02 | Authentication and resource-level authorization have not been independently verified for every endpoint. | Dependency review, ownership checks, and authorization tests |
| API-03 | The externally reachable gateway and service route map requires deployment-level confirmation. | Proxy configuration and deployed route checks |
| API-04 | Read-only enforcement must be verified across all integration entry points. | Server-side allowlist review and negative tests for write operations |
| API-05 | Webhook authenticity and replay protection require verification. | Signature-validation code and webhook tests |
| API-06 | Error formats and sensitive-data handling require cross-service verification. | Exception handlers, provider error paths, and response tests |
| API-07 | API versioning and compatibility guarantees are not established by this inventory. | Release policy and implementation evidence |

These are documentation and audit findings, not application changes performed by this page.

## 9. Source locations

The primary source locations used for this overview are listed below.

=== "**9.1 Gateway**"

    - `rest_api/package/app/main.py`
    - `rest_api/package/app/settings.py`
    - `rest_api/package/app/api/auth.py`
    - `rest_api/package/app/api/profile.py`
    - `rest_api/package/app/api/session.py`
    - `rest_api/package/app/api/admin.py`
    - `rest_api/package/app/api/rag.py`
    - `rest_api/package/app/api/chat.py`
    - `rest_api/package/app/api/proxy.py`

=== "**9.2 Integrations**"

    - `integrations/package/app/main.py`
    - `integrations/package/app/handlers/integration_handlers.py`
    - `integrations/package/app/handlers/webhook_handlers.py`
    - `integrations/package/app/mcp/oauth.py`
    - `integrations/package/app/mcp/server.py`

=== "**9.3 Chat**"

    - `chat/package/app/main.py`
    - `chat/package/app/handlers/chat_handlers.py`

## 10. Verification status

This page is a source-derived API overview. It is not a complete OpenAPI contract, a successful runtime test report, or a security certification.

Update this reference as endpoint implementations, route exposure, authentication requirements, and tests are verified. Keep unverified claims explicitly labelled until supporting evidence is available.

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚠</span>
    <strong class="wl-doc-card__title">API Error Handling</strong>
    <p class="wl-doc-card__description">
      Understand exception handling, request validation, provider-specific failures, and standardized API error responses.
    </p>
    <a class="wl-doc-card__link" href="errors.md">
      Review error handling <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Read-Only Integration Policy</strong>
    <p class="wl-doc-card__description">
      Examine server-side security requirements, operation restrictions, and enforcement mechanisms for preventing unauthorized integration writes.
    </p>
    <a class="wl-doc-card__link" href="../security/read-only-integration-policy.md">
      Review integration policy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◇</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      Explore system components, service boundaries, request routing, and the API gateway's role within WhiteLotusAI.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore architecture <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">System Design</strong>
    <p class="wl-doc-card__description">
      Review architectural decisions, backend responsibilities, service interactions, and design principles behind API routing.
    </p>
    <a class="wl-doc-card__link" href="../architecture/system-design.md">
      Review system design <span aria-hidden="true">→</span>
    </a>
  </div>
</div>