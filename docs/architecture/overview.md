---
title: Architecture Overview
description: High-level architecture, service responsibilities, communication patterns, and verification requirements for WhiteLotusAI.
---

# :material-office-building-cog: WhiteLotusAI — Architecture Overview

> **Document type:** Technical Architecture  
> **Product stage:** Beta  
> **Documentation status:** Initial implementation baseline  
> **Audience:** Engineering, QA, DevOps, Security, and Technical Stakeholders

!!! info "Document scope"

    This document describes the architecture observed in the WhiteLotusAI source repository. It distinguishes inspected implementation details from interfaces and behaviors that still require verification.

    It is an architectural reference, not a declaration that every component, integration, or deployment path is production-ready.

## 1. Purpose and Scope

WhiteLotusAI uses a multi-service architecture designed to separate the user interface, API access, conversational processing, integrations, asynchronous workers, and supporting infrastructure.

This document establishes a shared understanding of:

- The major architectural components and their responsibilities.
- The HTTP and RabbitMQ communication patterns observed in the repository.
- The relationship between the API gateway and backend services.
- The supporting database, caching, and messaging infrastructure.
- Known interface discrepancies, implementation questions, and verification requirements.

The architecture is documented from the perspective of the inspected implementation. Intended behavior, configured connectivity, and verified runtime behavior are treated as separate concerns.

### :material-office-building-cog: Architecture documentation principles

| Principle                    | Application                                                                                  |
| ---------------------------- | -------------------------------------------------------------------------------------------- |
| Evidence-based documentation | Describe behavior supported by inspected code or configuration.                              |
| Explicit verification status | Distinguish observed implementation from runtime-tested functionality.                       |
| Interface clarity            | Document the caller, receiver, transport, and expected contract.                             |
| Security by design           | Identify authentication, authorization, and configuration concerns without exposing secrets. |
| Maintainability              | Update this document when service boundaries or communication patterns change.               |

## 2. Architecture at a Glance

The observed architecture consists of a Next.js frontend, a FastAPI REST API gateway, dedicated Chat and Integrations services, RabbitMQ-backed workers, and supporting infrastructure.

Two primary communication patterns are present:

- **HTTP:** Used by the frontend, the REST API gateway, and selected backend interfaces and internal requests.
- **RabbitMQ messaging:** Used for asynchronous message consumption and request/reply operations involving the gateway and backend workers.

The architecture is therefore hybrid. The presence of an HTTP proxy route does not establish that its upstream service exposes the corresponding HTTP interface.

### Core architectural layers

| Layer                              | Components                      | Primary responsibility                                                                                        |
| ---------------------------------- | ------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| Presentation                       | Next.js frontend                | User interaction and API request construction                                                                 |
| API access                         | FastAPI REST API gateway        | API routing, configured CORS and rate limiting, and proxy fallback                                            |
| Application services               | Chat and Integrations           | Chat-related endpoints, integration interfaces, OAuth-related routes, webhooks, and MCP-related functionality |
| Asynchronous processing            | User, Session, and RAG workers  | Consume RabbitMQ messages and dispatch registered handlers                                                     |
| Messaging infrastructure           | RabbitMQ                        | Service exchanges, worker queues, and request/reply communication                                                |
| Data and supporting infrastructure | PostgreSQL/pgvector, Redis      | Relational records, document vectors, rate limiting, Chat memory, retrieval/provider caches, and temporary OAuth state |

!!! warning "Configuration is not proof of runtime behavior"

    A service URL, Docker Compose entry, router definition, or message queue declaration demonstrates configuration or implementation evidence. It does not independently prove that an end-to-end operation succeeds.

## 3. High-Level Architecture Diagram

The following diagram represents the major components and their observed relationships. It deliberately separates confirmed implementation patterns from interfaces whose runtime availability remains unresolved.

``` mermaid
flowchart TB
    Browser["User's Browser"]
    Frontend["Next.js Frontend"]
    Gateway["REST API \n Gateway<br/>FastAPI :8000"]

    subgraph HTTPServices["HTTP Application Services"]
        Chat["Chat Service<br/>FastAPI :8001"]
        Integrations["Integrations \n Service<br/>FastAPI :8006"]
    end

    subgraph Messaging["RabbitMQ Message Processing"]
        Broker["RabbitMQ Broker"]

        subgraph Workers["Message-Consuming Workers"]
            UserWorker["User Worker"]
            SessionWorker["Session Worker"]
            RAGWorker["RAG Worker"]
        end
    end

    subgraph Infrastructure["Supporting Infrastructure"]
        Redis[("Redis<br/>Rate Limits,<br/>Caches and Temporary State")]
        Database[("PostgreSQL \n + \n pgvector")]
    end

    Browser --> Frontend
    Frontend -->|"HTTP API requests"| Gateway

    Gateway -.->|"Configured \n HTTP proxy;<br/>runtime reachability \n to verify"| Chat
    Gateway -.->|"Configured \n HTTP proxy;<br/>runtime reachability \n to verify"| Integrations

    Gateway <-->|"Request/reply \n operations"| Broker
    Chat <-->|"Message-based \n operations"| Broker
    Integrations <-->|"Selected \n message-based \n operations"| Broker

    Broker <-->|"User operations"| UserWorker
    Broker <-->|"Session operations"| SessionWorker
    Broker <-->|"Retrieval \n and \n document operations"| RAGWorker

    Gateway -->|"Rate limiting"| Redis
    Chat -->|"Expiring working memory"| Redis
    UserWorker -->|"Relational models"| Database
    SessionWorker -->|"Relational models"| Database
    RAGWorker -->|"pgvector chunks"| Database

    %% Pastel fills and category-specific colored outlines.
    classDef frontend fill:#E8F0FE,stroke:#2563EB,stroke-width:1.5px,color:#23345B
    classDef application fill:#EDE9FE,stroke:#7C3AED,stroke-width:1.5px,color:#3B267A
    classDef messaging fill:#FFF2CC,stroke:#D97706,stroke-width:2px,color:#7C3E00
    classDef worker fill:#F1F5F9,stroke:#64748B,stroke-width:1.5px,color:#334155
    classDef infrastructure fill:#DDF5E5,stroke:#059669,stroke-width:1.5px,color:#16452B

    class Browser,Frontend frontend
    class Gateway,Chat,Integrations application
    class Broker messaging
    class UserWorker,SessionWorker,RAGWorker worker
    class Redis,Database infrastructure

    %% Transparent containers preserve the documentation theme.
    style HTTPServices fill:transparent,stroke:#7C3AED,stroke-width:1.5px,color:inherit
    style Messaging fill:transparent,stroke:#D97706,stroke-width:1.5px,color:inherit
    style Workers fill:transparent,stroke:#64748B,stroke-width:1px,color:inherit
    style Infrastructure fill:transparent,stroke:#059669,stroke-width:1.5px,color:inherit

    %% Neutral connectors remain visible in both themes.
    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

**Diagram interpretation**

- The frontend sends API requests to the REST API gateway.
- The gateway contains explicit API routers and a proxy fallback.
- RabbitMQ provides message transport and request/reply functionality.
- The User, Session, and RAG entry points consume RabbitMQ messages; their Compose port mappings do not create HTTP listeners.
- The gateway initializes a Redis-backed rate limiter; Chat also stores expiring working-memory state in Redis.
- User and Session use relational persistence through the shared SQLAlchemy model layer; RAG uses PostgreSQL/pgvector for document chunks.
- Redis supports gateway rate limiting, Chat working memory, RAG retrieval caching, Integrations response caching, and temporary OAuth state; durable user memories and conversation summaries are relational records.
- Database availability, migrations, backup/restore, and end-to-end behavior still require environment-specific verification.

!!! note "Logical architecture versus deployment topology"

    This diagram describes architectural responsibilities and relationships. It does not specify container placement, network boundaries, high availability, scaling, or verified runtime reachability.

## 4. Major Components and Responsibilities

| Component | Observed technology | Observed responsibility | Verification notes |
|---|---|---|---|
| Frontend | Next.js, Node.js container | User-facing UI; constructs requests using `NEXT_PUBLIC_API_URL` | Verify build-time public URL and browser-to-gateway connectivity. |
| REST API gateway | FastAPI, Redis rate limiter | Authentication, profile, organization, session, memory, admin, and RAG route groups; proxy fallback | Route declarations are source-confirmed; test auth, ownership, and upstream calls. |
| Chat service | FastAPI, LangGraph, RabbitMQ, Redis | Chat streaming, dynamic agent graph, tool dispatch, and Chat worker queue | Verify graph, model/provider, tool, and SSE paths in the target environment. |
| Integrations service | FastAPI, provider clients, OAuth, webhooks, MCP | HTTP integration operations and protocol endpoints; selected message-based operations | Direct HTTP integration routes include state-changing operations. |
| User worker | Python, RabbitMQ, SQLAlchemy | User, organization, token, and related handler processing | Entry point consumes RabbitMQ; it does not start an HTTP server. |
| Session worker | Python, RabbitMQ, SQLAlchemy | Session history, summaries, and durable memory-related handler processing | Entry point consumes RabbitMQ; it does not start an HTTP server. |
| RAG worker | Python, RabbitMQ, FastEmbed, pgvector | Document ingestion, chunk embedding, retrieval, document management | Vector table and index initialization are defined in source. |
| PostgreSQL/pgvector | PostgreSQL 16 image and pgvector | Relational records and RAG vectors | Validate deployed migrations, extensions, and restore procedures. |
| Redis | Redis 7 | API rate limiting, Chat memory, RAG/Integrations caches, and temporary OAuth state | Verify configured TTLs, cache failure behavior, and production durability. |
| RabbitMQ | RabbitMQ management image | Service request/reply and asynchronous work queues | Verify acknowledgements, timeouts, idempotency, and recovery. |

## 5. Communication Model

### 5.1 HTTP communication

The frontend, REST API gateway, and inspected Chat and Integrations entry points initialize FastAPI or Next.js application components as appropriate.

The frontend reads `NEXT_PUBLIC_API_URL` when constructing API requests. The fallback configured in `frontend/src/lib/api.ts` is:

``` text
http://localhost:8000
```

The REST API gateway contains explicit routers and a proxy fallback. Its proxy configuration maps paths associated with Chat, Session, RAG, User, and Integrations to configured upstream URLs.

**Important distinction:** Proxy configuration does not prove that the upstream service runs an HTTP server or implements the expected endpoint.

For every HTTP interface, verify:

1. The receiving application starts successfully.
2. The endpoint is registered and mounted.
3. The configured upstream URL and port are correct.
4. Authentication and authorization are enforced.
5. Request and response schemas match the caller's expectations.
6. Connection failures and non-success responses are handled correctly.

### 5.2 RabbitMQ messaging

The shared messaging implementation uses RabbitMQ for message dispatch and request/reply operations.

The observed request/reply sequence is:

``` mermaid
sequenceDiagram
    autonumber

    participant C as Requesting Component
    participant B as RabbitMQ Broker
    participant W as Worker
    participant R as Temporary Reply Queue

    C->>B: Publish request with correlation ID
    Note over C,R: Requesting component waits for the matching response

    B->>W: Route request to worker queue
    W->>W: Dispatch through registered handler
    W->>B: Publish response with correlation ID
    B->>R: Route response to reply queue
    R-->>C: Deliver matching response

    Note over C,W: Timeout and failure behavior must be verified

    %% Theme-adaptive fills and text; colored participant borders
    %% identify the responsibilities of each component.

    participant C as Requesting Component
    participant B as RabbitMQ Broker
    participant W as Worker
    participant R as Temporary Reply Queue

    rect rgba(37, 99, 235, 0.08)
        Note over C,B: Request dispatch
        C->>B: Publish request
        B->>W: Deliver request
    end

    rect rgba(5, 150, 105, 0.08)
        Note over W,R: Processing and response
        W->>W: Execute registered handler
        W->>B: Publish correlated response
        B->>R: Route response
        R-->>C: Return matching response
    end
```

The inspected messaging implementation follows this general sequence:

1. Declares a temporary reply queue.
2. Publishes a message containing a correlation identifier.
3. Routes the message to the destination exchange and corresponding queue.
4. Waits for a response associated with the correlation identifier.
5. Dispatches incoming worker messages through `BaseHandler.process_data`.
6. Publishes a reply when the request includes a reply destination.

Worker entry points import handler modules before starting their listeners so that handler registration can occur.

The messaging implementation also uses robust RabbitMQ connections and includes connection retry behavior.

The shared model and worker implementations establish request/reply correlation and message dispatch. Do not infer exactly-once delivery, durable reply queues, or end-to-end recovery without targeted tests.

### 5.3 Hybrid communication

WhiteLotusAI is neither exclusively HTTP-based nor exclusively message-based. Components can expose HTTP interfaces while also participating in message-driven processing.

Each documented interface should specify the following:

| Contract field       | What must be documented                                                  |
| -------------------- | ------------------------------------------------------------------------ |
| Caller               | Component initiating the operation                                       |
| Receiver             | Component responsible for processing it                                  |
| Transport            | HTTP or RabbitMQ                                                         |
| Interface identifier | HTTP method and path, or exchange, queue, and message type as applicable |
| Request contract     | Required fields, types, and validation rules                             |
| Response contract    | Response format, correlation behavior, and error representation          |
| Security             | Authentication, authorization, and trust boundaries                      |
| Reliability          | Timeout, retry, acknowledgement, and failure-handling behavior           |
| Verification         | Source-inspected, integration-tested, or runtime-validated status        |

!!! warning "Do not infer reliability guarantees"

    Robust connections and retry logic do not automatically establish exactly-once processing, duplicate prevention, durable request/reply behavior, or successful recovery from every failure mode.

## 6. Known Architecture Verification Items

The following source-level boundaries are established; runtime operation and deployment correctness remain separate checks.

### 6.1 User HTTP interface

The User entry point imports User handlers and starts a RabbitMQ listener. It does not create a FastAPI application or mount the OAuth token router. Any configured User HTTP URL must therefore not be described as an endpoint served by this process. The Integrations Gmail client contains a User-service HTTP token-persistence path; verify its actual target because the current User entry point is a worker.

### 6.2 Explicit gateway routes and worker transport

The REST API mounts explicit Session, RAG, Organization, and User Memory routers before it mounts the catch-all proxy router. The Session and RAG route handlers, Organization handlers, and Memory handlers dispatch messages through the shared RabbitMQ request/reply client to the corresponding workers. These explicit gateway routes do not require the Session, RAG, or User worker containers to expose HTTP servers.

The proxy module also retains configured HTTP upstream mappings for `/chat`, `/session`, `/rag`, `/user`, and `/integrations`. Those mappings are fallback behavior for unmatched paths; they must not be confused with the explicitly mounted route handlers or treated as proof that the Session, RAG, and User worker entry points serve HTTP. The configured worker URLs and fallback paths remain an interface-alignment item for runtime testing. The Gmail client has a separate User HTTP token-persistence path that is not served by the current User worker entry point (see AUD-008).

### 6.3 Database implementation

PostgreSQL persistence is implemented through SQLAlchemy models and separate User/Session Alembic histories. RAG initializes a pgvector table (default `document_chunks`), FastEmbed embeddings (default `BAAI/bge-small-en-v1.5`, dimension `384`), extensions, and indexes. The shared model layer includes tenant-scoped organizations, sessions, messages, pending actions, summaries, user memories, OAuth tokens, plugin permissions/connections, tool audit records, webhook events, and document metadata.

### 6.4 Security and deployment

The production Nginx file contains HTTP and HTTPS server blocks, TLS configuration, and proxy locations for `/`, `/api/`, and `/docs/`. Runtime certificate issuance/renewal and public exposure must still be checked. Compose health checks that inspect a Python process are not application readiness checks. Review the Chat/Integrations CORS configuration and direct integration HTTP mutations separately from the chat-tool confirmation workflow.

## 7. Architecture Verification Checklist

Use this checklist when validating the architecture against source code and a running deployment.

- [ ] Confirm the frontend API base URL in each environment.
- [ ] Verify gateway startup, route registration, authentication, and CORS behavior.
- [ ] Confirm that Chat and Integrations HTTP endpoints are reachable through their intended paths.
- [ ] Resolve the User OAuth token endpoint discrepancy.
- [ ] Verify the explicit gateway-to-worker RabbitMQ routes and determine whether configured HTTP fallback mappings for worker prefixes are reachable or should be removed.
- [ ] Test RabbitMQ routing, request/reply correlation, timeout handling, and message acknowledgements.
- [ ] Confirm handler registration and worker startup behavior.
- [ ] Verify PostgreSQL connectivity, schema migrations, and pgvector persistence.
- [ ] Validate Redis-backed rate limiting under expected and failure conditions.
- [ ] Test service-to-service authorization and secret handling.
- [ ] Record test evidence and update the documentation status.

!!! success "Completion criterion"

    An architecture item should be marked verified only when the relevant source inspection, configuration review, or runtime test supports the claim. Record the evidence and scope of the verification rather than relying on assumptions.

## 8. Documentation Status and Maintenance

This document represents the initial beta-stage architecture baseline.

Maintain it according to the following rules:

- Separate current implementation from intended future architecture.
- Identify untested behavior and unresolved interfaces explicitly.
- Record implementation defects in the appropriate issue-tracking location.
- Update service responsibilities and communication diagrams when interfaces change.
- Validate diagrams against source code and runtime behavior.
- Keep credentials, tokens, private keys, and other secrets out of documentation.
- Revisit this document when deployment topology, service boundaries, or messaging contracts change.

### :material-clipboard-check-outline: Suggested verification record

For significant architecture changes, maintain a record containing:

| Field                  | Description                                                           |
| ---------------------- | --------------------------------------------------------------------- |
| Component or interface | Service, route, queue, or dependency under review                     |
| Evidence               | Source file, configuration, test, or runtime observation              |
| Verification method    | Code inspection, automated test, integration test, or deployment test |
| Result                 | Pass, fail, blocked, or not tested                                    |
| Follow-up              | Defect, decision, or additional test required                         |

This record supplements the overview; it does not replace detailed test reports or the project issue tracker.

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">✦</span>
    <strong class="wl-doc-card__title">System Design</strong>
    <p class="wl-doc-card__description">
      Understand the system's design principles, core components, architectural decisions, and technical trade-offs.
    </p>
    <a class="wl-doc-card__link" href="system-design.md">
      Explore system design <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◎</span>
    <strong class="wl-doc-card__title">Product overview</strong>
    <p class="wl-doc-card__description">
      Understand WhiteLotusAI's product vision, core capabilities, intended use cases, and overall scope.
    </p>
    <a class="wl-doc-card__link" href="../product/overview.md">
      Explore product overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Product Requirements</strong>
    <p class="wl-doc-card__description">
      Review product objectives, functional requirements, constraints, expected behaviour, and acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../product/requirements.md">
      Review requirements <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⤳</span>
    <strong class="wl-doc-card__title">Integration Overview</strong>
    <p class="wl-doc-card__description">
      Examine connected providers, integration capabilities, documented operations, and permission boundaries.
    </p>
    <a class="wl-doc-card__link" href="../integrations/overview.md">
      Explore integrations <span aria-hidden="true">→</span>
    </a>
  </div>
</div>
---

**Review status:** Initial source-inspected baseline. Runtime validation, interface reconciliation, and detailed database verification remain outstanding.

[^1]: The terms _observed_, _configured_, _tested_, and _verified_ are intentionally distinct. A code definition or configuration entry is evidence of implementation intent or structure, not necessarily evidence of successful runtime behavior.
