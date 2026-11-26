---
title: AWS Deployment
description: AWS deployment architecture, release procedures, security controls, and operational readiness for WhiteLotusAI.
---

# :material-aws: AWS Deployment

> **Document status:** Deployment reference  
> **Scope:** AWS infrastructure, application delivery, security, recovery, and operational readiness  
> **Verification:** Confirm all environment-specific values against the active AWS account, deployment configuration, and approved operational procedures before use.

## 1. Purpose

This document defines the infrastructure inventory, deployment workflow, security requirements, and operational controls for deploying **WhiteLotusAI** on Amazon Web Services (AWS).

The actual instance types, network topology, managed services, public endpoints, and deployment mechanisms must be verified before this document is treated as an executable runbook. Examples and recommendations in this guide are not evidence that a particular AWS resource has already been provisioned.

## 2. Deployment architecture

The following diagram illustrates a recommended deployment pattern. The repository CI does identify an ECR image-push and SSH-based production Compose deployment path, but it does not define the EC2 instance sizing, VPC, subnet, security-group, database hosting, or backup topology. Do not treat the rest of this diagram as verified infrastructure.

```mermaid
flowchart TD
    U["Users\n and\n administrators"] --> TLS["HTTPS\n entry point<br/>Load balancer\n or\n approved ingress"]
    TLS --> APP["WhiteLotusAI\n application<br/>Frontend\n and\n API gateway"]
    
    APP --> SVC["Application services<br/>Chat,\n integrations\n and\n workers"]
    SVC --> DB[("Database<br/>Persistent\n application data")]
    SVC --> CACHE[("Cache\n and\n messaging<br/>If configured")]
    SVC --> AI["AI inference\n provider<br/>Local\n or\n external,\n as configured"]
    
    APP --> OBS["Logs,\n metrics\n and\n alerts"]
    SVC --> OBS
    
    CI["CI/CD pipeline"] --> REG["Amazon ECR<br/>Versioned\n container\n images"]
    REG --> DEP["Approved\n deployment\n process"]
    DEP --> APP
    
    IAM["IAM roles\n and\n policies"] -. "Access control" .-> APP
    SEC["Secrets\n management"] -. "Runtime credentials" .-> SVC

    classDef entry fill:#DCEAFE,stroke:#2563EB,color:#172554,stroke-width:1.5px
    classDef app fill:#EDE9FE,stroke:#7C3AED,color:#3B0764,stroke-width:1.5px
    classDef data fill:#D1FAE5,stroke:#059669,color:#064E3B,stroke-width:1.5px
    classDef ops fill:#F3F4F6,stroke:#64748B,color:#1F2937,stroke-width:1.5px
    class U,TLS entry
    class APP,SVC,AI app
    class DB,CACHE,REG data
    class OBS,CI,DEP,IAM,SEC ops
    linkStyle default stroke:#64748B,stroke-width:1.3px
```

### :material-pillar: Architecture principles

- **Minimize public exposure:** Only approved entry points should accept inbound internet traffic.
- **Isolate internal services:** Databases, caches, message brokers, and internal APIs should not be publicly accessible unless explicitly justified.
- **Separate deployment from runtime:** Build and scan release artifacts before deploying them.
- **Centralize operational visibility:** Collect application logs, infrastructure metrics, deployment events, and security-relevant events.
- **Make recovery testable:** Maintain documented rollback and data-restoration procedures.

!!! warning "Validate before implementation"
    Do not create or modify AWS resources solely from the illustrative diagram. Confirm the approved architecture, resource ownership, costs, and network boundaries first.

## 3. Infrastructure inventory

Maintain an up-to-date inventory for each environment. Record resource identifiers in an approved internal system rather than publishing sensitive infrastructure details in public documentation.

| Area | Information to record | Verification evidence |
|---|---|---|
| Compute | Instance types, container platform, capacity and scaling | AWS resource inventory and deployment configuration |
| Networking | VPCs, subnets, route tables and network boundaries | VPC configuration |
| Ingress | Load balancer, ingress rules and public endpoints | Listener and target configuration |
| Security groups | Inbound and outbound rules | Security group review |
| Database | Engine, version, connectivity, encryption and backups | Database configuration |
| Container registry | ECR repository, image tags and scan results | Registry and pipeline records |
| IAM | Deployment roles, runtime roles and trust policies | IAM policy review |
| Secrets | Secret references, rotation and access permissions | Secrets Manager or approved secrets store |
| DNS and TLS | Domain records, certificates and renewal ownership | DNS and certificate configuration |
| Observability | Logs, metrics, dashboards and alarms | Monitoring configuration |
| Recovery | Backup destination, retention and restoration process | Backup policy and restoration test |

Record environment-specific values in an internal deployment inventory:

| Property | Development | Staging | Production |
|---|---|---|---|
| AWS account and region | Record actual values | Record actual values | Record actual values |
| Compute platform | Verify | Verify | Verify |
| Network and ingress | Verify | Verify | Verify |
| Database and storage | Verify | Verify | Verify |
| Deployment workflow | Document | Document | Document |
| Monitoring and alerts | Verify | Verify | Verify |
| Backup and recovery | As required | Validate recovery | Approved recovery policy |

Do not assume that development, staging, and production share the same credentials, network permissions, or data-retention requirements.

## 4. Identity and access management

Use AWS Identity and Access Management (IAM) to assign the minimum permissions required for each deployment and runtime responsibility.

### :material-gavel: Required controls

- Prefer IAM roles and temporary credentials over long-lived access keys.
- Separate CI/CD permissions from application runtime permissions.
- Restrict ECR access to the repositories and operations required by each role.
- Limit administrative access to approved personnel and controlled access methods.
- Review trust relationships, unused permissions, and privileged roles periodically.
- Enable appropriate audit logging for identity and infrastructure changes.
- Never commit AWS access keys, private keys, tokens, or production secrets to source control.

!!! danger "Credential handling"
    Never place AWS access keys in Docker images, frontend bundles, Git repositories, build logs, or publicly accessible environment files. Frontend variables must be treated as public if they are shipped to the browser.

## 5. Release and deployment workflow

The repository contains a GitLab CI deployment path: pipeline jobs are restricted to `main`; build jobs create and push `linux/amd64` images for REST API, User, Session, Chat, RAG, Integrations, docs, and frontend to ECR; the deploy job connects over SSH to the configured EC2 host, pulls `docker-compose.prod.yaml` images, runs `docker compose up -d --remove-orphans`, and prunes Docker images. The pipeline uses the `latest` service tags during deployment, so deployment by immutable digest is not established by this configuration.

The CI `test` stage does not run pytest: its Ruff commands use `|| true`. Run and record test suites separately before production approval.

A production deployment should be repeatable, auditable, and reversible wherever the data model permits.

```mermaid
flowchart TD
    A["Prepare release<br/>Review changes\n and\n version"] --> B["Run tests\n and\n security checks"]
    B --> C{"Checks passed?"}
    C -- "No" --> X["Stop release<br/>Fix and revalidate"]
    C -- "Yes" --> D["Build\n and\n scan images"]
    D --> E["Publish\n immutable\n release\n artifact"]
    E --> F["Apply\n approved\n configuration"]
    F --> G["Run\n compatible\n migrations"]
    G --> H["Deploy release"]
    H --> I["Run health\n and\n smoke tests"]
    I --> J{"Acceptance\n criteria met?"}
    J -- "Yes" --> K["Monitor rollout<br/>Record release\n evidence"]
    J -- "No" --> L["Initiate rollback\n or\n recovery"]
    L --> M["Verify service\n and\n data integrity"]

    classDef action fill:#DCEAFE,stroke:#2563EB,color:#172554,stroke-width:1.5px
    classDef decision fill:#FEF3C7,stroke:#D97706,color:#78350F,stroke-width:1.5px
    classDef success fill:#D1FAE5,stroke:#059669,color:#064E3B,stroke-width:1.5px
    classDef failure fill:#FEE2E2,stroke:#DC2626,color:#7F1D1D,stroke-width:1.5px
    class A,B,D,E,F,G,H,I action
    class C,J decision
    class K success
    class X,L,M failure
    linkStyle default stroke:#64748B,stroke-width:1.3px
```

!!! warning "Current CI test stage is non-blocking lint only"
    `.gitlab-ci.yml` runs Ruff commands with `|| true` and does not run pytest. The build jobs publish service-tagged and `latest` images; the deploy job uses `latest` tags with the production Compose file. The generic workflow below includes desired quality gates that are not currently implemented in that pipeline.

### :material-clipboard-check-outline: Pre-deployment checklist

- [ ] Confirm the release version and reviewed source revision.
- [ ] Run unit, integration, and relevant end-to-end tests.
- [ ] Scan dependencies and container images.
- [ ] Verify image provenance and registry permissions.
- [ ] Validate environment configuration and secret references.
- [ ] Confirm database migration compatibility and recovery options.
- [ ] Check resource capacity, health checks, and service dependencies.
- [ ] Confirm monitoring, alerting, and rollback ownership.

### :material-clipboard-check-outline: Deployment checklist

- [ ] Deploy the approved, versioned artifact.
- [ ] Apply only reviewed infrastructure or configuration changes.
- [ ] Execute database migrations using the approved procedure.
- [ ] Verify service startup, readiness, and dependency connectivity.
- [ ] Run authentication, authorization, API, and critical workflow smoke tests.
- [ ] Check error rates, latency, resource utilization, and application logs.
- [ ] Record the outcome and any follow-up actions.

!!! note "Database migration safety"
    A container rollback does not necessarily reverse a database migration. Prefer backward-compatible schema changes and explicitly document how data integrity will be preserved if a release fails.

## 6. Container image delivery

If WhiteLotusAI uses Amazon Elastic Container Registry (Amazon ECR), maintain a clear separation between image creation, publication, and deployment.

| Control | Requirement |
|---|---|
| Versioning | Tag images with a release identifier or source revision. |
| Immutability | Prefer immutable release references; deploy by image digest where practical. |
| Scanning | Evaluate image vulnerabilities and define release-blocking criteria. |
| Access | Restrict push and pull permissions using IAM. |
| Provenance | Retain the source revision and build metadata associated with each artifact. |
| Retention | Define lifecycle policies that preserve rollback-eligible releases. |
| Secrets | Keep credentials out of image layers and build arguments where they may be exposed. |

The following is a **generic example** of authenticating to ECR and publishing a tagged image. Replace the placeholders with verified values and run it only from an authorized environment.

```bash
# Replace placeholders before execution.
export AWS_REGION="<aws-region>"
export AWS_ACCOUNT_ID="<aws-account-id>"
export ECR_REPOSITORY="<repository-name>"
export IMAGE_TAG="<release-tag>"

export ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

aws sts get-caller-identity

aws ecr get-login-password --region "$AWS_REGION" \
  | docker login \
      --username AWS \
      --password-stdin "$ECR_REGISTRY"

docker build -t "${ECR_REPOSITORY}:${IMAGE_TAG}" .

docker tag "${ECR_REPOSITORY}:${IMAGE_TAG}" \
  "${ECR_REGISTRY}/${ECR_REPOSITORY}:${IMAGE_TAG}"

docker push "${ECR_REGISTRY}/${ECR_REPOSITORY}:${IMAGE_TAG}"
```

This example publishes an image; it does not deploy the application. Validate the AWS identity, repository, region, image scan results, and release tag before running the commands.

## 7. Network security

Apply a deny-by-default approach wherever supported and allow only explicitly required traffic.

| Component | Recommended exposure |
|---|---|
| HTTPS entry point | Public only when required; accept approved HTTPS traffic |
| Frontend and API | Route through the approved ingress layer |
| Internal application services | Private network access restricted to authorized callers |
| Database | Private access from approved application components |
| Cache and message broker | Private access from authorized services |
| Administrative interfaces | Restricted to approved administrative paths |
| Monitoring endpoints | Restricted to monitoring systems and authorized operators |

### :material-shield-search: Network review requirements

- Verify security group references and outbound destinations.
- Avoid exposing database, Redis, RabbitMQ management, and internal service ports directly to the internet.
- Enforce HTTPS for public application traffic.
- Restrict administrative access using approved identity and network controls.
- Review DNS records, certificate expiry, and TLS termination.
- Verify service-to-service authentication independently of network location.
- Document any necessary public exception, its owner, and its expiration or review date.

The exact ports and routing rules must be derived from the deployed service configuration rather than assumed from application defaults.

## 8. Configuration and secrets

Keep non-sensitive configuration separate from secret material.

| Configuration category | Handling |
|---|---|
| Environment settings | Version-controlled templates with safe defaults |
| Database credentials | Approved secrets store or managed identity mechanism |
| OAuth client secrets and refresh tokens | Encrypted storage with restricted access |
| JWT signing keys | Secure secret storage, rotation and controlled distribution |
| AWS credentials | IAM roles or temporary credentials wherever possible |
| TLS private keys | Approved certificate or secrets management |
| Third-party API keys | Secret references and provider-specific access controls |

Never expose secrets in API responses, application logs, CI/CD output, browser-delivered configuration, or error messages. Define ownership and rotation procedures for every production credential.

## 9. Resource capacity and performance

Capacity planning must be based on measurements from representative workloads, not solely on instance specifications.

Monitor:

- CPU utilization and throttling.
- Memory consumption and out-of-memory events.
- Disk usage and container image growth.
- Request concurrency, throughput, latency, and error rates.
- Database connection counts and query performance.
- Redis memory, cache hit rate, and connection usage.
- RabbitMQ queue depth and consumer health, if deployed.
- AI inference latency, model memory requirements, and provider limits.
- Restart frequency and readiness or liveness failures.

For a resource-constrained deployment, load-test the complete application stack—including the model service, if colocated—before selecting production capacity.

Define measurable thresholds for scaling, alerting, and release acceptance.

## 10. Observability and incident response

A production deployment should provide sufficient evidence to detect failures, diagnose their cause, and verify recovery.

| Signal | Operational purpose |
|---|---|
| Application logs | Diagnose errors and failed workflows |
| Infrastructure metrics | Identify CPU, memory, disk, and network constraints |
| API metrics | Track latency, throughput, status codes, and error rates |
| Dependency health | Detect database, cache, broker, and provider failures |
| Deployment events | Correlate incidents with releases and configuration changes |
| Security audit logs | Investigate access and infrastructure modifications |

Use structured logs and correlation identifiers where practical. Redact access tokens, credentials, and sensitive document content. Define alert routing, escalation ownership, and retention requirements according to the environment's operational and compliance needs.

## 11. Backup, recovery, and rollback

Document the recovery requirements before production approval.

| Recovery item | Required decision |
|---|---|
| Backup scope | Databases, uploaded files, configuration and other persistent state |
| Backup schedule | Frequency and triggering conditions |
| Retention | Retention period and deletion policy |
| Encryption | Protection at rest and in transit |
| Recovery-point objective (RPO) | Maximum acceptable data loss measured in time |
| Recovery-time objective (RTO) | Target time to restore service |
| Restoration | Step-by-step procedure and responsible owner |
| Validation | Integrity checks and application-level smoke tests |
| Rollback | Previous compatible artifact and recovery decision criteria |

RPO and RTO must be approved business requirements, not guessed values.

Recovery procedures should cover both application failure and persistent-data failure. Restoring a database backup may require coordinated recovery of uploaded documents, configuration, and related records.

!!! warning "A backup is not a verified recovery plan"
    Perform restoration exercises in an appropriate isolated environment. Record the date, scope, duration, validation results, and corrective actions. Confirm that backups are accessible when production credentials or infrastructure are unavailable.

## 12. Production readiness gate

Use this checklist before authorizing production traffic.

- [ ] Infrastructure inventory and ownership are documented.
- [ ] IAM roles and permissions have been reviewed.
- [ ] Public ingress and security group rules have been verified.
- [ ] TLS, DNS, and certificate renewal are operational.
- [ ] Secrets are securely stored and access is restricted.
- [ ] Release artifacts are versioned and security-checked.
- [ ] Database migrations and recovery procedures are approved.
- [ ] Health checks and critical user workflows pass.
- [ ] Logs, metrics, dashboards, and actionable alerts are available.
- [ ] Capacity and failure behavior have been tested.
- [ ] Backup restoration and rollback procedures have been exercised.
- [ ] Incident ownership and escalation paths are defined.

Production approval should be recorded by the designated owner with references to the evidence supporting each critical control.

## 13. Deployment record

Maintain a record for each production release.

| Field | Value to record |
|---|---|
| Release identifier | Approved release version |
| Source revision | Commit SHA or immutable source reference |
| Image reference | Registry URI and digest |
| Deployment timestamp | Timestamp with timezone |
| Environment | AWS account, region and target environment |
| Migration status | Applied migrations and validation result |
| Smoke-test result | Passed checks and any exceptions |
| Rollback reference | Previous compatible release and procedure |
| Approval | Authorized approver and release record |
| Follow-up actions | Outstanding issues, owners and due dates |

---

## :material-book-multiple-outline: Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🚀</span>
    <strong class="wl-doc-card__title">Deployment Overview</strong>
    <p class="wl-doc-card__description">
      Review deployment principles, release lifecycle, configuration management, operational verification, and rollback requirements.
    </p>
    <a class="wl-doc-card__link" href="overview.md">
      Explore Deployment Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🐳</span>
    <strong class="wl-doc-card__title">Docker Deployment</strong>
    <p class="wl-doc-card__description">
      Understand Docker Compose orchestration, service dependencies, networking, persistent storage, and container operations.
    </p>
    <a class="wl-doc-card__link" href="docker.md">
      Explore Docker Deployment <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Architecture Overview</strong>
    <p class="wl-doc-card__description">
      Review WhiteLotusAI's application components, service boundaries, infrastructure, and communication patterns.
    </p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">
      Explore Architecture <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🛡</span>
    <strong class="wl-doc-card__title">Security Overview</strong>
    <p class="wl-doc-card__description">
      Understand authentication, authorization, credential management, data protection, and infrastructure security requirements.
    </p>
    <a class="wl-doc-card__link" href="../security/overview.md">
      Explore Security <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

---

**Maintenance:** Review this guide whenever the AWS topology, deployment pipeline, identity model, recovery requirements, or production operating procedures change.