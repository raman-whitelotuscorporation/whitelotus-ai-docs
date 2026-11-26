---
title: Database Architecture
description: WhiteLotusAI database infrastructure, data ownership, vector storage, persistence boundaries, security, and verification requirements.
---

# :material-database-cog-outline: Database Architecture

> **Document type:** Technical Architecture — Database Specification  
> **Product:** WhiteLotus AI  
> **Organization:** Whitelotus Corporation  
> **Product stage:** Beta  
> **Status:** Initial source-inspected baseline  
> **Audience:** Backend engineers, QA engineers, DevOps, security reviewers, and technical stakeholders

This document describes the database-related infrastructure identified in the WhiteLotusAI repository, distinguishes verified implementation details from unresolved questions, and defines the evidence required to establish a complete database specification.

!!! info "Documentation scope"

    This page documents the observed infrastructure and the current state of implementation verification. It is not yet a complete schema reference or a claim that every production database control has been implemented.

## 1. Purpose and Scope

WhiteLotusAI uses PostgreSQL for relational application records and pgvector-backed document chunks, Redis for rate limiting, expiring Chat memory, retrieval/provider caches, and short-lived OAuth state, and RabbitMQ for service messaging. These components have distinct responsibilities; Redis and RabbitMQ are not substitutes for the durable relational and vector data stores.

The inspected source establishes the following implementation facts:

- SQLAlchemy models in `sharedlib/sharedlib/db/models.py` define users, organizations, memberships, invitations, chat sessions and messages, pending actions, conversation summaries, user memories and settings, OAuth tokens, plugin permissions and connections, tool audit records, webhook events, and documents.
- `user/` and `session/` contain Alembic migration histories. The migration directories are separate and must be applied in their intended order.
- The RAG worker creates/uses a pgvector table configured by `PGVECTOR_TABLE`, creates the `vector` and `pg_trgm` extensions, and creates vector and lookup indexes.
- RAG uses FastEmbed with the configured `EMBED_MODEL` and `EMBED_DIM`.
- Redis supports the REST API rate limiter, Chat's versioned expiring memory, RAG retrieval caching, Integrations response caching and temporary OAuth state. Durable user memories and conversation summaries are stored in PostgreSQL models.
- RabbitMQ carries request/reply and worker messages; it is transport, not the system-of-record for the relational entities above.

This is a source-derived implementation inventory. Backup, restore, production retention, and end-to-end recovery remain operational verification tasks.

## 2. Database Infrastructure

### 2.1 PostgreSQL and pgvector

The Compose database image is `pgvector/pgvector:pg16`. The application configures relational database access for the User and Session services and configures a separate RAG vector-store connection through `PGVECTOR_DSN`.

| Area | Current implementation | Evidence boundary |
|---|---|---|
| Relational model | SQLAlchemy models in `sharedlib/sharedlib/db/models.py` | Model declarations are present; production schema state still requires migration/runtime verification. |
| Relational migrations | Alembic histories under `user/` and `session/` | Migration files and their order are source-inspectable. |
| Vector extension | RAG initialization issues `CREATE EXTENSION IF NOT EXISTS vector` and `pg_trgm` | Runtime permissions and successful initialization depend on the target database. |
| Vector table | `PGVECTOR_TABLE`, default `document_chunks` | Table creation and columns are defined by the RAG vector-store implementation. |
| Embeddings | FastEmbed; `EMBED_MODEL`, default `BAAI/bge-small-en-v1.5`; `EMBED_DIM`, default `384` | Verify that a changed model produces the configured dimension before deployment. |
| Indexes | HNSW cosine index and document/user lookup indexes are created by RAG initialization | Runtime index presence and query plans still require inspection. |

!!! note "Relational and vector persistence are distinct"

    The ORM model inventory does not replace the RAG vector table. Document metadata and processing state are represented by the relational model; chunk text, embedding vectors, page references, and chunk metadata are stored by the configured vector table.

### 2.2 Redis

Redis is used for more than API rate limiting.

| Usage | Implementation detail | Persistence meaning |
|---|---|---|
| REST API rate limiting | The gateway initializes the Redis-backed limiter. | Operational rate-limit state; not a relational system of record. |
| Chat memory state | Versioned Redis keys, compare-and-set updates through Lua, a configured TTL, and a bounded ledger. | Expiring working memory; not the durable user-memory store. |
| RAG retrieval cache | The retriever uses Redis for cached retrieval results when available. | Recomputable cache; pgvector remains the document-chunk and embedding store. |
| Integrations cache | Provider/integration handlers cache selected API responses in Redis with a configured TTL. | Recomputable provider-response cache. |
| OAuth and short-lived token state | Integrations stores OAuth state and short-lived opaque-code/token mappings in Redis with expiry and get-and-delete operations. | Temporary flow state; not durable OAuth token storage. |
| Durable conversation summaries | SQLAlchemy `ConversationSummary` model. | Persisted in PostgreSQL, not Redis. |
| User memories and settings | `UserMemory` and `UserMemorySetting` ORM models (`user_memories`, `user_memory_settings`). | Persisted in PostgreSQL with tenant/user scope; the model class is singular `UserMemorySetting`. |

The Chat setting `MEMORY_TTL` controls the Redis memory-state lifetime; the default in source is seven days. The memory ledger is bounded by a configured maximum entry count. Confirm active values from the deployed environment rather than assuming source defaults.

### 2.3 RabbitMQ

RabbitMQ is the asynchronous transport between the REST API gateway, Chat, Integrations, and the User, Session, and RAG worker consumers. Source settings define service exchanges and queues, including `wl_rest_api_exchange`, `wl_user_exchange`, `wl_session_exchange`, `wl_chat_exchange`, `wl_rag_exchange`, and `wl_integrations_exchange`.

The shared communication layer uses request/reply correlation identifiers and reply queues. Delivery guarantees must still be assessed from queue declarations, acknowledgements, retry behavior, idempotency, and timeout handling; robust connections alone do not prove exactly-once processing.

## 3. Logical Infrastructure View

The following diagram shows the verified persistence and messaging responsibilities. A worker-to-store line represents a code-level storage dependency, not a claim that production credentials, network access, or recovery have been validated.

```mermaid
flowchart TB
    API["REST API gateway"]
    Chat["Chat service"]
    Integrations["Integrations service"]
    User["User worker"]
    Session["Session worker"]
    RAG["RAG worker"]
    MQ[["RabbitMQ exchanges and queues"]]
    PG[("PostgreSQL relational records")]
    VEC[("pgvector document_chunks")]
    Redis[("Redis rate limits, caches, OAuth state, Chat memory")]

    API <--> MQ
    Chat <--> MQ
    Integrations <--> MQ
    User <--> MQ
    Session <--> MQ
    RAG <--> MQ
    User --> PG
    Session --> PG
    RAG --> VEC
    API --> Redis
    Chat --> Redis
    Integrations --> Redis
    RAG --> Redis
    VEC --> PG
```

The vector table resides in PostgreSQL through pgvector. Relational model ownership is shared across the User and Session service packages; inspect the model and migration source before assigning exclusive service ownership to an individual table.

## 4. Component Inventory

| Component | Current source evidence | Verification status |
|---|---|---|
| PostgreSQL | `pgvector/pgvector:pg16`; relational model and migration code exist | Source implementation confirmed; deployed schema and restore path require runtime evidence. |
| SQLAlchemy models | `sharedlib/sharedlib/db/models.py` | Model inventory confirmed. |
| User migrations | `user/package/app/alembic/versions/` | Seven Alembic revision files are present; deployed revision requires database inspection. |
| Session migrations | `session/package/app/alembic/versions/` | Nineteen Alembic revision files are present; deployed revision requires database inspection. |
| pgvector | RAG initializes `vector` and `pg_trgm`, creates the configured vector table and indexes | Source setup confirmed; deployed database initialization remains to verify. |
| FastEmbed | Configured by `EMBED_MODEL` and `EMBED_DIM` | Source defaults confirmed; actual model availability/download and dimension compatibility require runtime validation. |
| Redis | Rate limiting, Chat expiring memory, RAG retrieval cache, Integrations response cache, and short-lived OAuth state | Source call sites confirmed; production persistence, expiry, and failure behavior require verification. |
| RabbitMQ | Request/reply and worker queues/exchanges | Source configuration confirmed; delivery/recovery guarantees require tests. |
| Optional object storage | S3 upload path is conditional on S3 configuration | Not enabled by default; verify deployment bucket and upload lifecycle before assuming object persistence. |

## 5. Logical Data Ownership

The following table summarizes the model responsibilities visible in `sharedlib/sharedlib/db/models.py`. It describes model families, not a complete entity-relationship contract.

| Model/table family | Stored information | Primary boundary |
|---|---|---|
| `users`, `organizations`, `organization_memberships`, `organization_invitations` | Accounts, organizations, roles, memberships, invitations | User identity and tenant membership. |
| `chat_sessions`, `chat_messages` | Sessions and conversation messages | Session history and ownership. |
| `conversation_summaries` | Session/user/tenant-scoped summaries and memory snapshot data | Durable conversation context. |
| `user_memories`, `user_memory_settings` | Categorized user memory, source, and enabled state | Durable user memory, separate from vector embeddings. |
| `pending_actions` | `PendingActionRecord` stores `pending`, `approved`, `executing`, `executed`, `cancelled`, `expired`, `failed`, or `unknown` status, exact arguments, payload hash, idempotency key, resolved entities, provenance, and expiry | Tenant/user/session-scoped approval and write-operation lifecycle. |
| `oauth_tokens` | Provider tokens, including encrypted token fields | OAuth credential persistence; token encryption uses the configured Fernet key. |
| `plugin_permissions`, `plugin_connections` | Per-user/tenant tool permission and connection state | Plugin authorization and connection metadata. |
| `tool_audit_log` | Tool execution/audit events | Security and execution traceability. |
| `webhook_events` | Provider webhook event records | Webhook processing and deduplication context. |
| `documents` | Uploaded document metadata and processing status | Document lifecycle (`PENDING`, `PROCESSING`, `COMPLETED`, `FAILED`). |

Foreign-key behavior, cascades, indexes, and tenant constraints must be taken from the model definitions and migrations, not inferred from this summary.

## 6. RAG and Vector Storage

### 6.1 Observed initialization lifecycle

The RAG worker performs the following source-defined sequence before it consumes messages:

1. Initialize the FastEmbed embedding model.
2. Create the pgvector database pool and initialize the configured vector table and required extensions/indexes.
3. Register/prepare RAG handlers and log readiness.
4. Start consuming the configured RAG exchange and queue.
5. Close the search cache and vector-store pool during shutdown.

The vector-store settings include `PGVECTOR_DSN`, `PGVECTOR_TABLE`, `EMBED_MODEL`, `EMBED_DIM`, and `EMBED_BATCH_SIZE`. Source defaults are `document_chunks`, `BAAI/bge-small-en-v1.5`, and dimension `384` for the relevant fields. Do not copy database connection values into documentation.

### 6.2 Registered document operations

RAG handler modules implement document ingestion and retrieval operations, including text/file ingestion, search, document listing, deletion, context construction, and publish-state handling. The gateway exposes `POST /api/rag/ingest`, `POST /api/rag/ingest/file`, `POST /api/rag/search`, `GET /api/rag/documents`, `DELETE /api/rag/document/{doc_id}`, and `POST /api/rag/document/{doc_id}/publish`; gateway calls are delegated to the RAG worker through RabbitMQ.

| Stored data | Implementation location | Notes |
|---|---|---|
| Document metadata and lifecycle | SQLAlchemy `Document` model | Status values include `PENDING`, `PROCESSING`, `COMPLETED`, and `FAILED`. |
| Chunk content and embeddings | Configured pgvector table, default `document_chunks` | Includes chunk/document identifiers, source, chunk index, content, vector, user, page number, and JSONB metadata. |
| Search vectors | FastEmbed | Embedding dimension is configured; default dimension is 384. |
| Search acceleration | HNSW cosine index and document/user indexes | Actual query plan and index health remain runtime checks. |

### 6.3 Vector-store verification requirements

The implementation establishes the vector-store schema and initialization path. Operational checks still required for a deployed environment include:

- [ ] Confirm the expected database and pgvector extension versions.
- [ ] Verify the active `PGVECTOR_DSN`, `PGVECTOR_TABLE`, `EMBED_MODEL`, and `EMBED_DIM` without exposing values.
- [ ] Confirm the embedding model's output dimension matches the vector column.
- [ ] Verify HNSW and lookup indexes exist after startup.
- [ ] Confirm tenant/user filtering for every retrieval path.
- [ ] Test document updates and deletions across metadata, chunks, and cached retrieval results.
- [ ] Test partial-ingestion failure and retry behavior.
- [ ] Confirm backup and restore includes both relational records and vector records.

## 7. Database Configuration and Connectivity

Database configuration is split between relational service settings and the RAG vector-store settings. Compose and `.env.example` define variable names; actual values must be supplied securely by the target environment.

| Configuration names | Purpose | Required status |
|---|---|---|
| `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_HOST`, `POSTGRES_PORT`, `POSTGRES_DB` | Relational PostgreSQL connection and database initialization | Required for PostgreSQL-backed services. |
| `PGVECTOR_DSN` | RAG vector-store connection | Required for RAG vector operations. |
| `PGVECTOR_TABLE` | RAG vector table name | Optional; source default is `document_chunks`. |
| `EMBED_MODEL`, `EMBED_DIM`, `EMBED_BATCH_SIZE` | Embedding model, dimension, and batch configuration | Optional with source defaults; keep model and dimension compatible. |
| `REDIS_HOST`, `REDIS_PORT`, `REDIS_URL`, `LIMITER_REDIS_URI` | Redis connectivity for service-specific clients | Required/optional depends on the consuming service and enabled feature. |
| `RABBIT_HOST`, `RABBIT_PORT`, `RABBIT_USER`, `RABBIT_PASS`, `RABBIT_VHOST`, `RABBIT_URL` | RabbitMQ connectivity | Required for message-driven services. |
| `TOKEN_ENCRYPTION_KEY` | Fernet key used for encrypted OAuth token persistence | Required where encrypted token storage is enabled. |

The PostgreSQL host port mapping in development is `5433:5432`; containers on the Compose network use the database service name and container port `5432`. Never publish usernames, passwords, encryption keys, or full connection values in examples.

=== "Local development"

    Use the Compose host mapping only from a process running on the host. A container on the Compose network should use the database service name and container port. Apply the User and Session migrations before relying on relational tables.

=== "Deployed environments"

    Confirm the deployed database endpoint, network access, role permissions, TLS policy, backup coverage, and migration revision. The production Compose file does not by itself prove an external managed database or backup service is configured.

## 8. Schema and Migration Management

The repository contains two Alembic histories and a separate RAG vector-store initialization path. The source confirms migration files and startup migration commands; it does not establish which revision is deployed in any live database.

### 8.1 Current migration histories

| Component | Source path | Revisions present | Evidence and boundary |
|---|---|---:|---|
| User service | `user/package/app/alembic/versions/` | 7 (`0001`–`0007`) | Includes user identity, OAuth token, tenant/timezone, authentication-version, and organization changes. |
| Session service | `session/package/app/alembic/versions/` | 19 (`0001`–`0019`) | Includes sessions/documents, plugin connections and permissions, webhooks, tenant scoping, summaries, user memories, and `pending_actions`. |
| RAG vector store | RAG vector-store initialization code | Separate from the two Alembic histories | Creates pgvector extensions, the configured chunk table, and indexes at worker startup. |

The Session container startup script runs `alembic upgrade head` before starting the Session worker. The User startup script also runs its Alembic upgrade before starting the User worker. These scripts establish intended container startup behavior; verify the effective image command and the deployed database revision before relying on it.

### 8.2 Current persistence model families

The SQLAlchemy model module declares the following table families. This is a table-name inventory, not a substitute for column-level schema documentation or deployed-schema inspection.

| Table | ORM model | Current purpose |
|---|---|---|
| `users` | `User` | User identity and account state. |
| `organizations` | `Organization` | Tenant organization records. |
| `organization_memberships` | `OrganizationMembership` | User-to-organization membership and roles. |
| `organization_invitations` | `OrganizationInvitation` | Organization invitation state. |
| `chat_sessions`, `chat_messages` | `ChatSession`, `ChatMessage` | Session ownership and conversation history. |
| `pending_actions` | `PendingActionRecord` | Durable, scoped approval and execution state for connector mutations. |
| `conversation_summaries` | `ConversationSummary` | Rolling session summary and durable `memory_snapshot` used to preserve working references. |
| `user_memories`, `user_memory_settings` | `UserMemory`, `UserMemorySetting` | Curated user facts and per-user enable/disable preference. |
| `oauth_tokens` | `OAuthToken` | Encrypted access/refresh token fields, expiry, and granted-scope text. |
| `plugin_permissions`, `plugin_connections` | `PluginPermission`, `PluginConnection` | User/tenant tool overrides and provider connection state. |
| `tool_audit_log` | `ToolAuditLog` | Tool execution/audit events. |
| `webhook_events` | `WebhookEvent` | Provider webhook event tracking and deduplication context. |
| `documents` | `Document` | Uploaded document metadata and lifecycle state. |

### 8.3 Memory storage boundaries

| Store | What the current implementation keeps | What it is not |
|---|---|---|
| PostgreSQL `user_memories` | Short text facts scoped by `tenant_id` and `user_id`, categorized as `preference`, `profile`, `project`, or `other`, with `source` (`auto` or `user`), active state, and usage timestamps. The ORM column limits each fact to 200 characters. | Not an Elasticsearch/OpenSearch store and not a pgvector semantic-memory index; this helper reads facts from SQL. |
| PostgreSQL `conversation_summaries` | Per-session rolling summary JSON, coverage marker, and `memory_snapshot` containing durable working references. | Not the expiring Redis tool-call ledger. |
| Redis Chat working memory | Versioned per-session state with compare-and-set updates, bounded tool-call ledger, recent page items and shown IDs, and a configurable TTL (default seven days). | Not the durable user-fact store or document embedding index. |
| PostgreSQL `pending_actions` | Proposed action arguments and payload hash, identity scope, idempotency key, expiry, resolution/provenance metadata, and approval/execution status. Approval is bound to the stored action and does not authorize a changed payload. | Not ordinary conversational memory; it is an approval/execution record. |

The user-memory helper validates proposed categories and text, rejects selected sensitive-value patterns, enforces tenant/user ownership, and applies at most six proposed operations per processing call. Source defaults allow up to 50 active memories and provide up to 20 items / 1,800 characters to the Chat context; per-user settings can disable memory. These are source defaults, not guaranteed deployed values. Sensitive-pattern filtering is a guard, not a proof that every sensitive fact can be detected.

No Elasticsearch or OpenSearch client, index definition, or service was found in this repository snapshot. Do not describe either as an implemented memory backend.

A column-level ERD or complete constraint reference should be added only after confirming the desired deployed revision and comparing it with the model definitions and both migration histories.

!!! warning "Do not assume automatic migrations"

    A running application or database container does not prove that the schema is automatically created, migrated, or rolled back. Verify the startup implementation and deployment procedure before documenting these behaviors.

## 9. Security Requirements

The following controls are requirements for implementation and verification. They are not assertions that every control is already in place.

### 9.1 Credentials and secrets

- Never commit database passwords, access tokens, or private keys.
- Keep real credentials out of documentation and examples.
- Use placeholders for local configuration examples.
- Use an appropriate secret-management mechanism in deployed environments.
- Rotate credentials that may have been exposed.
- Avoid including credentials in database connection error messages or logs.

### 9.2 Access control

- Use appropriately scoped database accounts.
- Avoid unnecessary administrative privileges for application services.
- Restrict database network access to authorized components.
- Verify access controls for user, session, document, and vector data.
- Separate administrative and application access where appropriate.
- Confirm that service identities have only the permissions required for their responsibilities.

### 9.3 Sensitive data

- Identify tables containing personal information, authentication data, or OAuth tokens.
- Verify encryption requirements for sensitive records and backups.
- Avoid logging passwords, access tokens, refresh tokens, or sensitive query payloads.
- Define retention and deletion requirements based on actual data handling and product requirements.
- Verify that document deletion and account deletion meet the intended data lifecycle requirements.

## 10. Reliability, Backup, and Recovery

Production readiness requires more than a healthy database process. The operational specification must establish how persisted data is protected, monitored, and restored.

| Area | Required evidence |
|---|---|
| Automated backups | Schedule, frequency, and retention policy |
| Backup storage | Location, encryption, and access restrictions |
| Point-in-time recovery | Availability and recovery objectives, if supported |
| Restore procedures | Documented steps and successful restore-test results |
| Schema migrations | Failure handling and forward-recovery or rollback strategy |
| Health monitoring | Connection health, storage capacity, and performance monitoring |
| Connection pools | Exhaustion behavior, timeouts, and recovery |
| Database outage | Service behavior and recovery after connectivity returns |
| RAG interruption | Recovery of ingestion and retrieval operations after failures |
| Data consistency | Transaction boundaries and cleanup of partial operations |

!!! danger "Backup configuration is not proof of recoverability"

    A backup job is not sufficient evidence of recoverability. Verify that backups can be restored and that the restored database meets the required consistency and recovery objectives.

## 11. Database Verification Checklist

Use this checklist during the source audit and implementation review. Mark an item complete only when supported by inspected source code, configuration, or reproducible test evidence.

### :material-cog-box: Infrastructure and configuration

- [ ] Identify every database connection and its owning component.
- [ ] Verify database names, endpoints, connection settings, and secret references.
- [ ] Confirm whether pgvector is enabled in the actual database.
- [ ] Verify database permissions and network restrictions.
- [ ] Establish local-versus-deployed configuration differences.

### :material-database-cog: Schema and persistence

- [ ] Locate all ORM models and SQL statements.
- [ ] Identify the migration framework and migration files.
- [ ] Verify tables, columns, keys, constraints, and indexes.
- [ ] Trace user and session persistence behavior.
- [ ] Trace OAuth token persistence and confirm the runtime endpoint or message path.
- [ ] Identify the document and vector schema.
- [ ] Trace document ingestion, search, deletion, and persistence.
- [ ] Verify transaction boundaries and failure handling.

### :material-server-network: Operations and reliability

- [ ] Verify cache consistency and invalidation behavior.
- [ ] Review connection-pool limits, timeouts, and recovery.
- [ ] Verify backup schedules, retention, and restoration procedures.
- [ ] Run database integration tests and record their results.
- [ ] Test recovery from database and RAG worker interruptions.
- [ ] Document unresolved risks and assign owners for follow-up.

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      Explore the system-level architecture, major application components, service responsibilities, and their relationships.
    </p>
    <a class="wl-doc-card__link" href="overview.md">
      Explore architecture <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◇</span>
    <strong class="wl-doc-card__title">System Design</strong>
    <p class="wl-doc-card__description">
      Understand service boundaries, logical components, design decisions, and internal system organization.
    </p>
    <a class="wl-doc-card__link" href="system-design.md">
      Review system design <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⤳</span>
    <strong class="wl-doc-card__title">Data Flow</strong>
    <p class="wl-doc-card__description">
      Trace request processing, message exchange, and communication between application services.
    </p>
    <a class="wl-doc-card__link" href="data-flow.md">
      Explore data flow <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">✓</span>
    <strong class="wl-doc-card__title">Documentation Audit</strong>
    <p class="wl-doc-card__description">
      Track documentation quality, source-verification status, identified gaps, and outstanding maintenance actions.
    </p>
    <a class="wl-doc-card__link" href="../governance/documentation-audit.md">
      Review audit findings <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

---

!!! info "Review status"

    **Source-inspected database baseline.** Relational model declarations, User/Session Alembic histories, pgvector table/index initialization, Redis call sites, and RabbitMQ exchanges are represented above from the current repository. The deployed migration revision, live extension/index state, access controls, backup/restore, and recovery procedures still require environment-level verification.
