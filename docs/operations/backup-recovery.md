---
title: Backup and Recovery
description: Backup governance, data protection, restoration procedures, and disaster recovery validation for WhiteLotusAI.
---

# :material-backup-restore: Backup and Recovery

This document defines the backup, restoration, and recovery practices required to protect WhiteLotusAI's persistent data and restore services following data loss, corruption, infrastructure failure, or a security incident.

!!! warning "Operational status"
    **Status:** Policy and procedure template. Backup schedules, storage locations, retention policies, automated jobs, and successful restoration tests must be independently verified before they are considered operational.

## 1. Objectives and Scope

The objectives are to:

- Protect persistent application data against accidental deletion, corruption, and infrastructure failure.
- Establish repeatable, auditable restoration procedures.
- Define recovery objectives based on business and operational requirements.
- Protect backup archives and credentials from unauthorized access.
- Validate recoverability through periodic restoration exercises.

### :material-database-outline: Data Protection Scope

| Data category | Examples | Recovery consideration |
|---|---|---|
| Relational database | PostgreSQL records, users, sessions, application metadata | Use a consistent database backup or an approved managed-service backup. |
| Vector data | pgvector tables, document chunks, embeddings | Preserve the relationship between document metadata, chunks, and embeddings. |
| Uploaded documents | User-provided files and knowledge-base sources | Verify storage location, file integrity, and ownership metadata. |
| Configuration metadata | Non-secret configuration and integration settings | Preserve required configuration separately from environment-specific values. |
| Integration credentials | OAuth refresh tokens and other persisted credentials | Use an approved, access-controlled secret backup or recovery mechanism. |
| Infrastructure configuration | Deployment manifests, migrations, infrastructure definitions | Prefer version-controlled, reviewed configuration wherever possible. |
| Operational records | Audit events and recovery evidence | Preserve records according to approved retention and privacy requirements. |

The inventory above identifies categories to assess; it does not establish that every category is currently persisted or backed up. Confirm actual storage locations against the repository, deployment configuration, and infrastructure.

!!! tip "Source control is not a data backup"
    Version-controlled source code can help reconstruct application logic and deployment configuration. It does not replace backups of production databases, uploaded files, credentials, or other persistent state.

## 2. Recovery Objectives and Ownership

The service owner must approve the recovery objectives before the production recovery plan is considered complete.

| Objective | Definition | Required decision |
|---|---|---|
| Recovery Point Objective (RPO) | Maximum acceptable amount of data loss, expressed as time | Approve the permitted interval between the latest recoverable state and the incident. |
| Recovery Time Objective (RTO) | Target maximum time to restore the required service | Approve the target restoration duration and define when timing begins and ends. |
| Retention | Period for which backup generations must be retained | Define retention periods, deletion requirements, and any legal holds. |
| Recovery priority | Order in which components and capabilities must be restored | Identify critical dependencies and minimum service requirements. |

The data-loss interval can be expressed as:
```text
Data loss interval = Incident time - Latest recoverable state time
```

Recovery objectives are targets, not proof of capability. Validate them against actual backup frequency, restoration performance, service dependencies, and available infrastructure.

### :material-account-group-outline: Responsibilities

| Role | Responsibility |
|---|---|
| Service owner | Approves recovery objectives, priorities, and return-to-service decisions. |
| Operations engineer | Maintains backup procedures, investigates failures, and executes approved restoration steps. |
| Database administrator or designated operator | Validates database consistency, schema compatibility, and restored records. |
| Security owner | Reviews backup access, encryption, credential exposure, and security-incident recovery requirements. |

Assign these responsibilities to named roles in the deployment's operational runbook before relying on the procedure during an incident.

## 3. Backup Policy

Every persistent data store must have a documented and approved backup plan.

### :material-clipboard-check-outline: Required Backup Inventory

| Field | Required information |
|---|---|
| Data store | Database, object storage, file volume, or other persistent resource |
| Owner | Accountable role or team |
| Backup mechanism | Native database backup, managed-service snapshot, or approved file backup |
| Schedule | Approved execution frequency and timing |
| Consistency | How application writes and related data are made consistent |
| Retention | Number of generations or approved retention duration |
| Storage | Approved destination and geographic requirements |
| Protection | Encryption, access control, and credential separation |
| Verification | Integrity checks and monitoring for failed jobs |
| Recovery reference | Restore instructions, dependencies, and latest successful drill |

### :material-sync: Backup Lifecycle

The following diagram describes the intended backup process, from data inventory to restoration testing.

```mermaid
flowchart TD
    A["Identify\n persistent data"] --> B["Select\n a consistent\n backup method"]
    B --> C["Execute\n the\n approved backup"]
    C --> D["Verify integrity\n and\n completion"]
    D --> E{"Verification\n passed?"}
    E -- "No" --> F["Alert\n the owner\n and\n investigate"]
    F --> C
    E -- "Yes" --> G["Store in\n protected\n backup storage"]
    G --> H["Apply retention\n and\n access policies"]
    H --> I["Perform\n periodic restore\n drills"]

    classDef process fill:#e8f0ff,stroke:#5277b8,color:#172b4d
    classDef decision fill:#fff1d6,stroke:#b88635,color:#593b08
    classDef success fill:#dff5e8,stroke:#39865d,color:#164c32
    classDef failure fill:#fde7e7,stroke:#bf5555,color:#702525

    class A,B,C,G,H,I process
    class E decision
    class D success
    class F failure
```

The diagram represents the intended operational process; it does not assert that the jobs, alerts, or backup storage already exist.

### :material-shield-lock-outline: Backup Requirements

- Use a supported backup mechanism that preserves the consistency guarantees required by the data store.
- Encrypt backup data in transit and at rest using approved mechanisms.
- Restrict backup creation, listing, downloading, deletion, and restoration to authorized identities.
- Keep backup credentials separate from ordinary application credentials.
- Monitor execution failures and verify that the expected backup artifact is available.
- Protect against deletion or corruption of both production data and its backups.
- Test restoration in an isolated environment before relying on a backup for production recovery.
- Apply retention and deletion policies to backup copies, including copies containing personal data or credentials.

!!! danger "Do not expose backup artifacts"
    Never place production backup archives in a publicly served directory, commit them to source control, or attach them to broadly accessible logs and tickets.

## 4. Restoration Procedures

Restoration must be authorized, traceable, and appropriate to the failure being addressed.

### :material-clipboard-check: Pre-Restoration Checklist

- [ ] Declare the incident and identify the affected services and data stores.
- [ ] Determine whether the event involves ordinary failure, data corruption, or a suspected security compromise.
- [ ] Obtain the required incident and restoration approvals.
- [ ] Identify a suitable backup and establish its provenance and timestamp.
- [ ] Confirm the target environment, available capacity, required configuration, and dependencies.
- [ ] Ensure the recovery environment is isolated and access-controlled.
- [ ] Preserve relevant evidence before destructive remediation.
- [ ] Record the recovery start time and the selected recovery point.

### :material-timeline-check-outline: Standard Recovery Workflow

```mermaid
flowchart TD
    A["Declare incident"] --> B["Assess scope\n and\n preserve\n evidence"]
    B --> C["Select\n and\n validate\n recovery point"]
    C --> D["Provision\n isolated environment"]
    D --> E["Restore data\n and\n compatible\n configuration"]
    E --> F["Validate integrity\n and\n schema"]
    F --> G{"Validation passed?"}
    J -- "Yes" --> K["Obtain\n owner approval"]
    K --> L["Return service\n to\n operation"]
    L --> M["Document\n outcome\n and\n lessons learned"]
    H --> C
    G -- "Yes" --> I["Run application\n and\n security checks"]
    G -- "No" --> H["Stop,\n investigate,\n and\n select\n recovery action"]
    I --> J{"Acceptance\n criteria met?"}
    J -- "No" --> H

    classDef process fill:#e8f0ff,stroke:#5277b8,color:#172b4d
    classDef decision fill:#fff1d6,stroke:#b88635,color:#593b08
    classDef success fill:#dff5e8,stroke:#39865d,color:#164c32
    classDef failure fill:#fde7e7,stroke:#bf5555,color:#702525

    class A,B,C,D,E,F,I,K,M process
    class G,J decision
    class L success
    class H failure
```

### :material-format-list-numbered: Step-by-Step Procedure

1. **Declare and assess.** Identify the incident, affected components, potential data loss, and required recovery priority.

2. **Preserve evidence.** For suspected compromise or malicious deletion, retain relevant logs and evidence. Do not restore compromised credentials or contaminated data without security review.

3. **Select a recovery point.** Verify the backup identifier, creation time, integrity status, compatibility, and authorization to use it.

4. **Prepare the environment.** Provision an isolated target with the necessary database engine, application dependencies, storage, and approved configuration.

5. **Restore data.** Follow the supported procedure for the relevant database, file store, or managed service. Avoid overwriting production data until the recovery strategy has been approved.

6. **Review schema compatibility.** Inspect migration history and the target schema. Apply migrations only after confirming their compatibility with the restored data and application version.

7. **Validate integrity.** Check record counts where meaningful, database constraints, required tables, document references, and relationships between metadata and vector records.

8. **Validate application behavior.** Confirm service health, authentication, authorization, and representative read-only workflows. Verify that restored integration credentials and permissions behave as expected.

9. **Approve return to service.** Confirm acceptance criteria, security clearance where required, and the service owner's authorization before reopening access.

10. **Record the outcome.** Document elapsed time, the actual recovery point, estimated data loss, validation results, exceptions, and corrective actions.

!!! warning "Avoid destructive recovery shortcuts"
    Do not assume that replaying all migrations, restoring an entire database over a live instance, or restarting application containers will safely recover a failed system. Choose the procedure based on the failure mode and verified data-store behavior.

## 5. Database-Specific Considerations

WhiteLotusAI's documented architecture uses PostgreSQL with pgvector. Verify the actual deployed database, extensions, schema, and storage arrangement before selecting a recovery command.

### :material-database-check-outline: PostgreSQL Recovery Planning

- Identify the deployed PostgreSQL version and required extensions.
- Choose a supported logical backup, physical backup, managed snapshot, or point-in-time recovery method appropriate to the required recovery objectives.
- Preserve ownership, privileges, required roles, and extension dependencies.
- Confirm that the restored database contains the expected application schema and migration history.
- Verify that vector data and document metadata remain consistent.
- Test application connectivity and representative queries against the restored instance.

The following commands illustrate a common PostgreSQL logical backup and restoration workflow. They are **examples only**; confirm the database name, authentication method, privileges, version compatibility, and restore requirements before execution.

=== "Create a logical backup"

    ```bash
    pg_dump \
      --format=custom \
      --no-owner \
      --file=whitelotus_backup.dump \
      "$DATABASE_URL"
    ```

    Store the resulting file only in an approved, protected backup location. Ensure the backup procedure separately preserves any required roles and permissions.

=== "Inspect a backup"

    ```bash
    pg_restore --list whitelotus_backup.dump
    ```

    This lists archive contents. It does not prove that every database object can be restored successfully or that the application will work afterward.

=== "Restore into an isolated database"

    ```bash
    createdb whitelotus_recovery

    pg_restore \
      --exit-on-error \
      --dbname=whitelotus_recovery \
      whitelotus_backup.dump
    ```

    Run this only against an authorized recovery target with appropriate privileges. Review ownership, roles, extensions, and schema requirements before treating the result as usable.

!!! info "Credential handling"
    Avoid putting database passwords directly in shell commands, scripts, source control, or terminal logs. Use the organization's approved secret-management and PostgreSQL authentication mechanisms. Treat backup files as sensitive data.

### :material-file-document-multiple-outline: Uploaded Documents and Vector Data

When uploaded documents and their extracted or embedded representations are stored separately, restoring only the database may leave the knowledge base incomplete.

Verify that:

- The original files are available from the recovered file store.
- Database references resolve to the correct files and owners.
- Required document chunks and embeddings are present.
- The embedding model and vector schema are compatible with the application version.
- Any regenerated embeddings use the intended model and approved processing pipeline.

Rebuilding derived embeddings may be an acceptable recovery strategy only when the source documents, metadata, model dependencies, and processing capacity are available.

## 6. Restore Verification and Acceptance Criteria

A backup is not considered proven recoverable until restoration and application-level checks have succeeded.

| Validation area | Acceptance criteria |
|---|---|
| Backup integrity | The selected artifact passes the applicable integrity and compatibility checks. |
| Database | Required objects, constraints, records, roles, and extensions are available. |
| Document storage | Required files exist, are readable, and match their ownership and metadata references. |
| Vector retrieval | Expected document chunks and embeddings are available, or the approved rebuild process succeeds. |
| Authentication | Authorized users can authenticate, and unauthorized access remains blocked. |
| Authorization | Role and user boundaries remain enforced after recovery. |
| Integrations | Required connections and credentials are restored or safely re-established. |
| Application health | Required services start and remain healthy under the tested workload. |
| Read-only workflow | A representative knowledge retrieval or integration read operation succeeds. |
| Security | Secrets are protected, access controls are correct, and the recovered environment is appropriately isolated. |
| Recovery objectives | Actual recovery time and data-loss interval are measured and compared with approved RTO/RPO targets. |

Record failed checks as exceptions. A partially successful restore must not be reported as full service recovery.

## 7. Restore Drills

Conduct periodic restoration exercises in an isolated environment according to an owner-approved schedule. Repeat testing after material changes to the database, storage layout, backup method, infrastructure, or recovery procedure.

A drill should cover:

1. Selecting a known backup artifact.
2. Provisioning the required recovery dependencies.
3. Restoring the relevant data stores.
4. Validating database and file integrity.
5. Running application-level and security checks.
6. Measuring actual recovery time and data-loss interval.
7. Recording defects, corrective actions, and retest results.

!!! tip "Measure the whole recovery"
    Measure from the approved recovery start point through the agreed service-restoration endpoint. Include dependency provisioning, data restoration, verification, and required approvals rather than measuring database import time alone.

### :material-clipboard-text-outline: Drill Outcome

| Outcome | Meaning | Required follow-up |
|---|---|---|
| Passed | All mandatory acceptance criteria were met | Record evidence and the measured recovery objectives. |
| Passed with exceptions | Recovery succeeded, but non-blocking issues remain | Assign owners and due dates for corrective actions. |
| Failed | A mandatory recovery or validation criterion was not met | Escalate, remediate, and schedule a retest. |
| Not performed | No qualifying restoration exercise was completed | Record the gap; do not claim recoverability has been demonstrated. |

## 8. Security, Retention, and Incident Recovery

Backup and restoration activities must preserve confidentiality, integrity, and accountability.

- **Access control:** Limit access to approved identities and enforce least privilege.
- **Encryption:** Protect backup artifacts in transit and at rest using approved controls.
- **Isolation:** Separate recovery environments from production until validation and authorization are complete.
- **Credential protection:** Avoid copying secrets into general-purpose archives; protect any necessary credential backup through approved secret-management controls.
- **Retention:** Apply approved retention periods and documented deletion procedures.
- **Auditability:** Record backup failures, restoration approvals, privileged access, and recovery actions.
- **Compromise response:** If credentials or systems may have been compromised, assess whether tokens must be revoked, secrets rotated, and recovery sources independently validated.
- **Privacy:** Restrict access to personal and business data in backup copies and apply relevant deletion and retention requirements.

Restoring a previous backup may reintroduce deleted records, revoked credentials, vulnerable software, or compromised configuration. Review these risks before re-enabling access.

## 9. Recovery Record

Create a recovery record for each production recovery and each formal restore drill.

| Field | Record |
|---|---|
| Incident or drill ID | Unique reference |
| Date and time | Start, completion, and time zone |
| Operator | Responsible person or role |
| Approval | Authorizing owner and approval reference |
| Recovery target | Environment and affected data stores |
| Backup identifier | Artifact ID, snapshot ID, or approved recovery-point reference |
| Recovery point | Timestamp of the restored state |
| Validation | Checks performed and evidence references |
| RPO | Approved target and measured data-loss interval |
| RTO | Approved target and measured recovery duration |
| Outcome | Passed, passed with exceptions, failed, or not performed |
| Exceptions | Defects, deviations, and security concerns |
| Follow-up | Action owner, due date, and retest status |

Do not place passwords, access tokens, private keys, or sensitive backup contents in the recovery record.

## 10. Operational Readiness Checklist

Use this checklist during release reviews and operational audits.

- [ ] Persistent data stores and uploaded-file locations are inventoried.
- [ ] Backup mechanisms and schedules are documented and verified.
- [ ] Retention, encryption, and access policies are approved.
- [ ] Backup execution failures are detectable and assigned to an owner.
- [ ] Recovery objectives are formally approved.
- [ ] Database, file, and credential recovery procedures are documented as applicable.
- [ ] An isolated recovery environment can be provisioned.
- [ ] A restore drill has validated the applicable recovery path.
- [ ] Measured RPO/RTO results and exceptions are recorded.
- [ ] Recovery responsibilities and escalation paths are current.
- [ ] Outstanding gaps have owners and tracked remediation actions.

---

## :material-book-multiple-outline: Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🚀</span>
    <strong class="wl-doc-card__title">Deployment Overview</strong>
    <p class="wl-doc-card__description">
      Review deployment architecture, persistent data considerations, recovery planning, and operational deployment requirements.
    </p>
    <a class="wl-doc-card__link" href="../deployment/overview.md">
      Explore Deployment Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">☁</span>
    <strong class="wl-doc-card__title">AWS Deployment</strong>
    <p class="wl-doc-card__description">
      Understand AWS infrastructure, storage protection, access controls, backup considerations, and disaster recovery planning.
    </p>
    <a class="wl-doc-card__link" href="../deployment/aws.md">
      Explore AWS Deployment <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▦</span>
    <strong class="wl-doc-card__title">Monitoring and Observability</strong>
    <p class="wl-doc-card__description">
      Review backup-job monitoring, failure detection, operational alerts, incident diagnostics, and recovery verification.
    </p>
    <a class="wl-doc-card__link" href="monitoring.md">
      Explore Monitoring and Observability <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">Release Readiness Checklist</strong>
    <p class="wl-doc-card__description">
      Validate backup coverage, restoration evidence, recovery procedures, and operational acceptance before release approval.
    </p>
    <a class="wl-doc-card__link" href="../deployment/release-readiness.md">
      Explore Release Readiness <span aria-hidden="true">→</span>
    </a>
  </div>
</div>

---

**Document ownership:** Assign a service owner and review this procedure after significant infrastructure changes, recovery incidents, or failed restore drills.

[^1]: RPO measures the acceptable data-loss interval; RTO measures the acceptable service-restoration duration. Both require approved targets and measured evidence before compliance can be claimed.
