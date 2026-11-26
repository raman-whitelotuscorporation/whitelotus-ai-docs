---
title: Product Overview
description: Product scope, current repository-backed capabilities, architecture, constraints, and verification requirements for WhiteLotusAI.
---

# :material-view-dashboard: WhiteLotusAI - Product Overview

> **Product clarity. Engineering precision. Operational confidence.**

WhiteLotusAI is an AI assistant platform with a Next.js frontend and a Python multi-service backend. Its repository includes LangGraph-based conversational orchestration, retrieval-augmented generation (RAG), organization and user management, durable user memory, session history, and integrations with external productivity and collaboration platforms.

This page summarizes the product scope represented in the inspected repository. It distinguishes repository evidence from behavior that still requires testing or product-owner approval.


!!! info "Documentation status"
    **Status:** Initial baseline based on repository inspection.

    The presence of code or configuration does not, by itself, prove successful end-to-end behavior, production readiness, security, or release acceptance. Validate implementation-specific claims against the relevant source, tests, configuration, and observed runtime behavior.

---

## 1. Product at a glance

| Area | Current repository evidence | Verification boundary |
| --- | --- | --- |
| Conversational AI | Browser-based chat interface and backend agent workflow | Streaming, response quality, provider connectivity, and failure handling require validation |
| Knowledge base | Frontend knowledge-base interface and backend document-processing/RAG components | File support, limits, access controls, and retrieval quality require validation |
| Identity and sessions | Authentication-related routes and conversation/session functionality | Authorization and token-lifecycle scenarios require testing |
| External integrations | Plugin implementations and integration/OAuth-related code for six providers | Connection status, effective permissions, and read-only enforcement require auditing |
| Application interface | Chat, navigation, account, knowledge-base, plugin, profile, and notification components | Behavior may depend on services, permissions, provider setup, and browser state |
| Deployment and infrastructure | Docker Compose configurations and GitLab CI/CD configuration | Environment-specific behavior and release readiness require verification |

!!! note "How to interpret this page"
    “Present in the repository” means the inspected source or configuration contains relevant implementation paths. It is not a claim that a capability has passed acceptance testing or is available in every environment.

## 2. Product purpose and vision

### :material-bullseye-arrow: Purpose

WhiteLotusAI brings together an AI assistant interface, conversation management, application-managed knowledge-base functionality, and supported external integrations within one application.

The repository includes components intended to support these workflows. Their complete behavior and operational guarantees must be established through appropriate verification.

### :material-eye-outline: Product vision

The product aims to provide a unified assistant through which users can:

- Interact with a configured language model.
- Work with conversation sessions and message history.
- Retrieve information from an application-managed knowledge base.
- Access supported external productivity and collaboration integrations.

The formally approved product vision, target market, and measurable business outcomes remain subject to product-owner confirmation.

!!! warning "Vision is not a delivery commitment"
    The vision describes intended direction. Treat a capability as delivered only when its scope is defined, implementation is confirmed, and the required verification evidence is available.

## 3. Intended audiences

| Persona | Primary need |
| --- | --- |
| End user | Interact with the assistant and use available product capabilities |
| Team member | Retrieve relevant information from the configured knowledge base and connected services |
| Administrator | Manage user access and supported administrative functionality |
| Developer | Configure, extend, test, and maintain the application |
| Operations engineer | Deploy, monitor, troubleshoot, and recover the application |
| Product owner | Define product scope, prioritize work, and approve acceptance criteria |

These personas describe intended audiences, not proof that every associated workflow is fully implemented.

## 4. Current capability areas

The following sections describe capabilities represented in the inspected repository. They should not be read as end-to-end verification results.

### 4.1 Conversational AI

The application includes a browser-based chat interface and a backend agent workflow.

Repository evidence includes:

- Streaming chat-response functionality.
- Conversation sessions and message-history functionality.
- Agent workflow stages for safety, context, intent, authorization, tool dispatch, language-model interaction, and response formatting.
- Configurable language-model provider paths in the chat service's model factory.

The inspected model factory supports OpenRouter (the configured default), OpenAI, and Ollama provider paths. Credentials, model availability, response quality, and runtime connectivity must be verified in the target environment.

### 4.2 Knowledge base and retrieval

The frontend includes a knowledge-base interface, while the backend repository contains RAG and document-processing components.

The inspected code paths include document-ingestion functionality, retrieval-related operations, and document-management interactions.

Before describing these as supported guarantees, verify:

- Accepted file types and file-size or ingestion limits.
- Ingestion failure handling and document lifecycle behavior.
- Retrieval relevance and answer grounding.
- Authorization and access boundaries for stored documents.
- Deletion behavior and any associated retention requirements.

!!! important "Retrieval is not a correctness guarantee"
    Retrieved content may be incomplete, outdated, irrelevant, or incorrect. Generated answers must not be treated as inherently complete or authoritative without appropriate validation.

### 4.3 User identity and sessions

The frontend and REST API contain authentication-related flows for registration, login, token refresh, logout, profile retrieval, profile updates, and password changes.

The application also contains session-management functionality for creating, listing, switching, and deleting conversations.

The existence of these code paths does not establish that all authorization, token-lifecycle, account-security, or session-isolation scenarios have passed testing.

### 4.4 External integrations

The chat service registers plugin implementations for the following providers:

| Integration | Repository evidence |
| --- | --- |
| [:material-jira: Jira](../integrations/jira.md) | Jira plugin and integration client code |
| [:material-slack: Slack](../integrations/slack.md) | Slack plugin and integration client code |
| [:material-google-drive: Google Drive](../integrations/google-drive.md) | Drive plugin and integration client code |
| [:material-gmail: Google Gmail](../integrations/gmail.md) | Email plugin and integration client code |
| [:material-calendar: Google Calendar](../integrations/google-calendar.md) | Calendar plugin and integration client code |
| [:material-microsoft-teams: Microsoft Teams](../integrations/microsoft-teams.md) | Teams plugin and integration client code |

The application also contains integration-connection interfaces and OAuth-related code.

!!! warning "Read-only requirement versus current implementation"
    Read-only access is a product/security requirement, not a guarantee of the current implementation. Chat tool dispatch classifies operations as `READ`, `WRITE`, `DESTRUCTIVE`, and `UTILITY`; the defaults require confirmation for `WRITE` and `DESTRUCTIVE` and deny unknown categories. The Integrations HTTP application also exposes state-changing provider routes. Do not claim platform-wide read-only enforcement until direct routes and alternate paths are denied and tested.

The presence of a provider's implementation or a `live: true` catalogue flag does not prove that the provider is connected, operational, correctly authorized, or restricted to read operations.

See the [:material-connection: Integration Overview](../integrations/overview.md) and [:material-file-certificate: Read-Only Integration Policy](../security/read-only-integration-policy.md) for related documentation.

### 4.5 User interface

The frontend includes components for:

- Chat and conversation navigation.
- Account access and profile settings.
- Knowledge-base interactions.
- Plugin connections.
- Notifications.

Actual behavior may depend on backend availability, user permissions, provider configuration, and browser state.

## 5. High-level system architecture

The repository separates application responsibilities across the frontend, API, and supporting services.

```mermaid
flowchart TB
    U(["User"])
    FE["Next.js Frontend"]
    API["REST API\n Gateway"]

    subgraph APP["Application Services"]
        direction TB
        CHAT["Chat Service\nFastAPI :8001"]
        SESSION["Session Worker\nRabbitMQ"]
        USER["User Worker\nRabbitMQ"]
        RAG["RAG Worker\nRabbitMQ"]
        INT["Integrations\nFastAPI :8006"]
    end

    MODEL["Configured \n Model\n Provider"]
    PG[("PostgreSQL")]
    REDIS[("Redis")]
    MQ[("RabbitMQ")]
    EXT["External \n Productivity \n Services"]

    U --> FE
    FE --> API
    API --> CHAT
    API --> MQ
    MQ --> SESSION
    MQ --> USER
    MQ --> RAG

    CHAT --> MODEL
    CHAT --> INT
    INT --> EXT

    SESSION --> PG
    USER --> PG
    RAG --> PG

    API --> REDIS
    CHAT --> MQ
    INT --> MQ


    %% Pastel fills and colored borders for clear visual grouping.
    classDef client fill:#E8F0FE,stroke:#4F83CC,stroke-width:1.5px,color:#23345B
    classDef gateway fill:#EDE9FE,stroke:#7C3AED,stroke-width:2px,color:#3B267A
    classDef application fill:#E0F7FA,stroke:#0891B2,stroke-width:1.5px,color:#164E63
    classDef data fill:#DDF5E5,stroke:#25804B,stroke-width:1.5px,color:#16452B
    classDef messaging fill:#FFF2CC,stroke:#D97706,stroke-width:1.5px,color:#7C3E00
    classDef external fill:#FCE8E6,stroke:#C2410C,stroke-width:1.5px,color:#7F2718

    class U,FE client
    class API gateway
    class CHAT,SESSION,USER,RAG,INT application
    class PG,REDIS data
    class MQ messaging
    class MODEL,EXT external

    %% Transparent group background preserves the active theme.
    style APP fill:transparent,stroke:#0891B2,stroke-width:1.5px,color:inherit

    %% Consistent connector contrast across themes.
    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

<small>Conceptual overview derived from the repository's documented service responsibilities. It is not a verified sequence diagram for every request. Confirm individual request paths against the relevant implementation and configuration.</small>

| Component | Primary responsibility represented in the repository |
| --- | --- |
| Next.js frontend | User interface and browser-side application interactions |
| REST API | HTTP entry point, authentication-related routes, and API routing |
| Chat service | Agent orchestration, model-provider interaction, and chat processing |
| Session worker | Session history, summaries, and durable user-memory handlers over RabbitMQ |
| User worker | User, organization, membership, invitation, and OAuth-token handlers over RabbitMQ |
| RAG worker | Document ingestion, pgvector persistence, and retrieval over RabbitMQ |
| Integrations service | External integration and OAuth-related functionality |
| PostgreSQL | Relational data storage |
| Redis | Caching and supporting application state, including rate-limiting infrastructure |
| RabbitMQ | Inter-service message communication |

The local Docker Compose configuration defines PostgreSQL, Redis, RabbitMQ, and application services. The production Compose configuration additionally defines frontend, Nginx, and Certbot components.

The precise communication path varies by operation. Consult the [:material-office-building-cog: architecture overview](../architecture/overview.md), [:material-pencil-ruler: system design](../architecture/system-design.md), and API reference for the verified flow of a specific request.

## 6. Technology overview

| Area | Technology or repository evidence | Qualification |
| --- | --- | --- |
| Frontend | Next.js and TypeScript | Exact versions are defined in repository dependency files |
| Backend APIs | Python and FastAPI-based HTTP services | Service-specific behavior should be verified against implementation |
| Agent orchestration | LangGraph and related language-model tooling | Workflow behavior requires testing |
| Model providers | OpenRouter (default), OpenAI, and Ollama configuration paths in the chat model factory | Runtime provider access depends on credentials, network, and model availability |
| Database | PostgreSQL; pgvector available in the configured database image | Actual schema and vector usage should be checked against migrations and runtime configuration |
| Supporting infrastructure | Redis and RabbitMQ | Availability and failure behavior require environment-specific checks |
| Retrieval and documents | RAG-related services and ingestion components | Supported formats, limits, and retrieval quality require validation |
| Deployment | Docker Compose configurations and GitLab CI/CD pipeline | Production deployment success is not established by configuration alone |

Exact dependency versions and environment-specific configuration are maintained in the repository's dependency and deployment files.

## 7. Product boundaries and constraints

The following boundaries should guide product documentation and implementation reviews.

1. **Read-only integrations:** Do not expose integration write operations until explicitly approved, implemented, tested, and documented.
2. **Authorization:** Tool execution and access to user data must be controlled by trusted application code.
3. **External dependencies:** Model providers and third-party integrations may require valid credentials, permissions, network connectivity, and available upstream services.
4. **Knowledge-base accuracy:** Retrieved content and generated answers must not be treated as inherently complete or correct.
5. **Environment differences:** Local Compose, production Compose, and developer-host configurations must not be assumed to behave identically.
6. **Security and privacy:** Credentials, tokens, and user data require appropriate protection, access controls, and retention policies.

!!! tip "Review related controls"
    For implementation-specific details, consult the security, integration, configuration, and deployment references. Record unresolved discrepancies rather than treating assumptions as verified behavior.

## 8. Verification and release readiness

This overview is based on repository inspection rather than a complete runtime acceptance test.

Before declaring the product ready for release, verify at least the following areas:

- [ ] Registration, login, authorization, token refresh, and logout.
- [ ] Chat responses, streaming, session history, and failure handling.
- [ ] Document ingestion, retrieval, deletion, and access boundaries.
- [ ] Provider authentication, permissions, and read-only tool enforcement.
- [ ] Service health, database persistence, and message-broker communication.
- [ ] Deployment configuration, secret handling, monitoring, and recovery procedures.

Record the test evidence and results in the Testing and Governance sections.

!!! warning "Release claims require evidence"
    A successful build or the existence of an endpoint is not sufficient evidence of end-to-end readiness. Record the environment, test conditions, observed result, and unresolved limitations for relevant acceptance checks.

## 9. Open product decisions

The product owner should confirm and maintain the following decisions:

| Decision area | Confirmation needed |
| --- | --- |
| Product positioning | Approved vision, target customer groups, and intended outcomes |
| Product scope | Supported user workflows and explicit exclusions |
| Knowledge base | Supported file types, document limits, and access policies |
| Integrations | Approved operations, required permissions, and read-only boundaries |
| Model policy | Approved providers, model-selection criteria, and fallback expectations |
| Data governance | Data retention, privacy, and deletion requirements |
| Service quality | Measurable reliability, latency, answer-quality, and availability targets |

Until approved, these items should remain clearly identified as open decisions rather than finalized product commitments.

## 10. Review and maintenance

Review this document whenever product scope, user workflows, supported integrations, architecture, or release commitments change.

For each implementation claim:

1. Identify the relevant source code or configuration.
2. Determine whether the claim concerns implementation, intended behavior, or observed runtime behavior.
3. Attach appropriate test or runtime evidence for behavioral claims.
4. Update related pages and cross-references when scope or behavior changes.
5. Record unresolved discrepancies and assign them for follow-up.

!!! success "Documentation quality standard"
    Keep the product overview concise enough to orient readers, detailed enough to explain boundaries, and traceable enough for engineers to verify its claims.

---

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">✦</span>
    <strong class="wl-doc-card__title">Product Features</strong>
    <p class="wl-doc-card__description">Discover WhiteLotusAI's core features, capabilities, and key product functionality.</p>
    <a class="wl-doc-card__link" href="features.md">Explore product features <span aria-hidden="true">→</span></a>
  </div>
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◎</span>
    <strong class="wl-doc-card__title">Product Requirements</strong>
    <p class="wl-doc-card__description">Understand the product's objectives, functional requirements, constraints, and expected behaviour.</p>
    <a class="wl-doc-card__link" href="requirements.md">Review product requirements <span aria-hidden="true">→</span></a>
  </div>
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">System Architecture</strong>
    <p class="wl-doc-card__description">Explore the system architecture, service interactions, core components, and data flows.</p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">Explore system architecture <span aria-hidden="true">→</span></a>
  </div>
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⤳</span>
    <strong class="wl-doc-card__title">Integration Overview</strong>
    <p class="wl-doc-card__description">Review connected providers, integration documentation, and capability boundaries.</p>
    <a class="wl-doc-card__link" href="../integrations/overview.md">Explore integrations <span aria-hidden="true">→</span></a>
  </div>
</div>

---

*Maintenance note: Keep this page aligned with the current repository, approved product decisions, relevant tests, and release-specific evidence.*
