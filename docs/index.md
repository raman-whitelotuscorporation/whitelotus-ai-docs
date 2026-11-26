---
title: WhiteLotusAI Documentation
description: Official product, architecture, engineering, security, API, integration, deployment, and operations documentation for WhiteLotusAI.
---

# WhiteLotusAI

## :material-book-open-page-variant: Official Product & Engineering Documentation

**Product clarity. Engineering precision. Operational confidence.**

WhiteLotusAI's documentation portal is the central technical reference for understanding, developing, validating, securing, deploying, and maintaining the WhiteLotusAI platform.

It brings together product requirements, architectural documentation, engineering standards, API references, integration guides, security practices, quality assurance procedures, and operational guidance in one structured knowledge base.

The objective is straightforward: establish a dependable, navigable, and verifiable documentation system that evolves alongside the product.
<div class="grid cards" markdown>

-   [:material-book-open-variant: **Product Documentation**](product/overview.md)

    ---

    Explore product features, capabilities, and the purpose of WhiteLotusAI.

-   [:material-office-building-cog: **System Architecture**](architecture/overview.md)

    ---

    Understand the system design, service interactions, components, and data flows.

</div>

---

!!! info "Documentation Status — Initial Baseline"

    This documentation set establishes the initial product and engineering reference for WhiteLotusAI. Implementation-specific statements, supported capabilities, configuration requirements, and operational procedures must be validated against the current source repository, relevant tests, approved requirements, deployment configuration, and observed system behavior.

## 1. Documentation at a Glance

The documentation is organized around the product lifecycle, from requirements and architecture through implementation, validation, release, and ongoing operations.

| Documentation Domain               | Purpose                                                                                  | Start Here                                                       |
| ---------------------------------- | ---------------------------------------------------------------------------------------- | ---------------------------------------------------------------- |
| **Product & Requirements**         | Product objectives, scope, functional requirements, constraints, and roadmap.            | [:material-view-dashboard: Product Overview](product/overview.md)                          |
| **System Architecture**            | System structure, component responsibilities, dependencies, and data flows.              | [:material-office-building-cog: Architecture Overview](architecture/overview.md)                |
| **Engineering & Development**      | Development setup, repository organization, configuration, and coding standards.         | [:material-tools: Engineering Setup](engineering/setup.md)                        |
| **API Reference**                  | API organization, authentication, endpoints, schemas, and error handling.                | [:material-api: API Overview](api/overview.md)                                  |
| **Integrations**                   | External service connections, permissions, authentication, and integration capabilities. | [:material-connection: Integration Overview](integrations/overview.md)                 |
| **Security & Privacy**             | Security architecture, trust boundaries, access control, and threat analysis.            | [:material-shield-home: Security Overview](security/overview.md)                        |
| **Quality Assurance**              | Test strategy, test inventory, validation procedures, and regression planning.           | [:material-chess-knight: Test Strategy](testing/strategy.md)                             |
| **Build & Deployment**             | Containerization, environment configuration, deployment, and release readiness.          | [:material-rocket-launch-outline: Deployment Overview](deployment/overview.md)                    |
| **Operations & Reliability**       | Monitoring, backup and recovery, incident response, and service maintenance.             | [:material-monitor-eye: Monitoring](operations/monitoring.md)                           |
| **Troubleshooting**                | Common issues, diagnostic guidance, and investigation procedures.                        | [:material-wrench-clock: Common Issues](troubleshooting/common-issues.md)                |
| **Governance & Change Management** | Documentation standards, technical reviews, and controlled change.                       | [:material-file-document-check-outline: Documentation Standards](governance/documentation-standards.md) |

!!! tip "Navigate Efficiently"

    Use the navigation menu to browse a documentation domain. Start with its overview page, then follow the links to detailed specifications, procedures, and technical references.

## 2. Find What You Need

Choose the documentation path that best matches your current task.

=== "Understand the Product"

    Begin with the product's purpose, intended scope, requirements, and planned evolution.

    - [:material-view-dashboard: Product Overview](product/overview.md)
    - [:material-view-grid: Features](product/features.md)
    - [:material-clipboard-list: Requirements](product/requirements.md)
    - [:material-map-outline: Roadmap](product/roadmap.md)

=== "Understand the Architecture"

    Explore the system's documented components, boundaries, dependencies, and information flows.

    - [:material-office-building-cog: Architecture Overview](architecture/overview.md)
    - [:material-pencil-ruler: System Design](architecture/system-design.md)
    - [:material-graph-outline: Flow Diagram](architecture/flow-diagram.md)
    - [:material-swap-horizontal-bold: Data Flow](architecture/data-flow.md)
    - [:material-database-cog-outline: Database](architecture/database.md)

=== "Develop and Integrate"

    Find development prerequisites, implementation references, API contracts, and integration documentation.

    - [:material-tools: Engineering Setup](engineering/setup.md)
    - [:material-file-tree: Repository Structure](engineering/repository-structure.md)
    - [:material-file-cog-outline: Configuration](engineering/configuration.md)
    - [:material-api: API Reference](api/overview.md)
    - [:material-grid: Integration Capabilities](integrations/capability-matrix.md)

=== "Validate and Secure"

    Review the documented testing approach, security controls, and integration restrictions.

    - [:material-certificate-outline: Test Strategy](testing/strategy.md)
    - [:material-grid: Test Cases](testing/test-cases.md)
    - [:material-shield-bug: Threat Model](security/threat-model.md)
    - [:material-file-certificate: Read-Only Integration Policy](security/read-only-integration-policy.md)
    - [:material-file-certificate-outline: Read-Only Integration Test Plan](testing/read-only-integration-test-plan.md)

=== "Deploy and Operate"

    Consult deployment guidance, release readiness criteria, operational procedures, and troubleshooting references.

    - [:material-rocket-launch-outline: Deployment Overview](deployment/overview.md)
    - [:material-docker: Docker Deployment](deployment/docker.md)
    - [:material-aws: AWS Deployment](deployment/aws.md)
    - [:material-clipboard-check-outline: Release Readiness](deployment/release-readiness.md)
    - [:material-monitor-eye: Monitoring](operations/monitoring.md)
    - [:material-backup-restore: Backup and Recovery](operations/backup-recovery.md)
    - [:material-fire-truck: Incident Response](operations/incident-response.md)

## 3. Product & Engineering Objectives

The documentation program supports the following objectives.

- **Product clarity:** Define product scope, intended capabilities, requirements, and constraints.
- **Architectural transparency:** Explain component responsibilities, interfaces, dependencies, and data flows.
- **Engineering consistency:** Establish repeatable development workflows, coding standards, and configuration practices.
- **Contract clarity:** Document API behavior, integration requirements, authentication mechanisms, and expected responses.
- **Security and quality:** Record security expectations, testing procedures, and release validation criteria.
- **Operational readiness:** Provide actionable deployment, monitoring, troubleshooting, and recovery guidance.
- **Knowledge preservation:** Maintain architectural rationale, technical decisions, and implementation context.
- **Controlled evolution:** Keep relevant documentation aligned with source changes, approved requirements, and product releases.

!!! note "Documentation Is an Engineering Asset"

    Effective documentation explains not only what a system is intended to do, but also how its behavior can be verified, what limitations are known, and which evidence supports its technical claims.

## 4. Engineering Principles

WhiteLotusAI documentation follows principles that prioritize correctness, reproducibility, security, and long-term maintainability.

### 4.1 Accuracy Over Assumption

Every implementation-specific claim should be supported by relevant evidence, including source code, executable tests, deployment configuration, approved requirements, or observed runtime behavior.

!!! warning "Distinguish Intended from Implemented"

    Planned functionality must not be described as implemented functionality. Likewise, implemented logic must not be presented as production-verified behavior without appropriate runtime evidence.

### 4.2 Clarity and Consistency

Use descriptive headings, precise terminology, consistent formatting, and relevant cross-references. Each page should have a clear purpose and avoid unnecessary duplication.

### 4.3 Reproducibility

Technical procedures should identify applicable prerequisites, commands, configuration requirements, expected outcomes, and limitations.

A procedure is more useful when another qualified engineer can follow it and independently evaluate the result.

### 4.4 Security by Design

Security-sensitive documentation must describe relevant trust boundaries, authentication requirements, authorization rules, permissions, and failure conditions.

!!! danger "Protect Sensitive Information"

    Never publish credentials, access tokens, private keys, confidential user information, or other sensitive operational data in documentation, examples, screenshots, or repository history.

### 4.5 Maintainability

Documentation should evolve alongside the implementation. Changes to code, configuration, APIs, infrastructure, or integration behavior should trigger a review of affected references.

### 4.6 Traceability and Accountability

Where practical, significant technical statements should link to relevant source files, tests, approved requirements, architecture decisions, or product releases.

Documentation ownership and review responsibilities should be established for each major domain.

### 4.7 Practical Usability

Prioritize logical navigation, searchable terminology, actionable instructions, readable tables, relevant diagrams, and links to related material.

## 5. Technical Authority and Evidence

WhiteLotusAI documentation consolidates technical knowledge; it does not replace the underlying evidence.

| Evidence Source                                      | What It Can Establish                                                       | Important Limitation                                              |
| ---------------------------------------------------- | --------------------------------------------------------------------------- | ----------------------------------------------------------------- |
| **Observed runtime behavior**                        | Behavior under the conditions actually observed.                            | Does not establish behavior under every environment or workload.  |
| **Executable tests**                                 | Results for the tests and scenarios executed.                               | Does not prove untested scenarios work correctly.                 |
| **Current source code**                              | Implemented logic, interfaces, and execution paths.                         | Does not independently establish successful production operation. |
| **Deployment configuration**                         | Declared runtime settings, dependencies, and deployment parameters.         | Configuration may differ from the effective deployed environment. |
| **Approved requirements and architecture decisions** | Intended behavior, constraints, and accepted design rationale.              | Intent does not prove implementation or operational readiness.    |
| **Technical documentation**                          | Structured explanations, procedures, and references to supporting evidence. | Must be reviewed against current evidence to remain reliable.     |

!!! important "Resolve Conflicting Evidence"

    When sources disagree, record the discrepancy, investigate its cause, and assign responsibility for resolution. Distinguish implementation defects, configuration problems, outdated documentation, incomplete requirements, and intentional design changes.

    Update the affected documentation after the resolution has been verified. Preserve relevant decision history where necessary.

## 6. System Lifecycle

The current Chat graph is model-driven. The graph has a context-loading node, an agent-loop node that performs model/tool iterations internally, and a final response node. Tool permission and confirmation checks apply before a registered provider operation is dispatched; this is not a global read-only allowlist.

```mermaid
flowchart TD
    A["User message"] --> B["Chat service<br/>HTTP / SSE"]
    B --> C["load_context"]
    C --> D{"Direct response<br/>requested?"}
    D -->|Yes| I["llm response node"]
    D -->|No| E["agent_loop<br/>model selects next step"]
    E --> F{"Tool call<br/>requested?"}
    F -->|No| I
    F -->|Yes| G["Validate registered tool,<br/>tenant/user permission,<br/>and approval state"]
    G --> H["Dispatch provider tool"]
    H --> J["Tool result returned<br/>to agent loop"]
    J --> E
    I --> K["Stream final response"]

    classDef entry fill:#E8F0FE,stroke:#4F83CC,color:#23345B
    classDef process fill:#E0F7FA,stroke:#0891B2,color:#164E63
    classDef policy fill:#FFF2CC,stroke:#D97706,color:#7C3E00
    classDef output fill:#DDF5E5,stroke:#25804B,color:#16452B
    class A,B entry
    class C,E,H,J process
    class D,F,G policy
    class I,K output
    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

The diagram shows the graph shape declared in `chat/package/app/agent/graph.py`; tool selection and repeated tool execution occur inside `agent_loop`, rather than in a separate LangGraph intent-classification node.

| Lifecycle Stage | Documentation Responsibility                                                                             |
| --------------- | -------------------------------------------------------------------------------------------------------- |
| **Define**      | Establish objectives, scope, requirements, and acceptance criteria.                                      |
| **Design**      | Document architecture, component responsibilities, interfaces, and significant technical decisions.      |
| **Implement**   | Maintain development instructions, configuration references, API contracts, and component documentation. |
| **Validate**    | Record test procedures, verified results, known limitations, and quality criteria.                       |
| **Release**     | Maintain build requirements, deployment procedures, release notes, and version-specific information.     |
| **Operate**     | Maintain runbooks, troubleshooting procedures, observability guidance, and recovery instructions.        |
| **Review**      | Identify outdated content, resolve discrepancies, and align documentation with verified changes.         |

## 7. Integrations and Security Boundaries

The integration documentation describes the supported scope, connection requirements, permissions, and documented behavior of external service integrations.

| Integration     | Documentation                                                  |
| --------------- | -------------------------------------------------------------- |
| Jira            | [:material-jira: Jira Integration](integrations/jira.md)                       |
| Slack           | [:material-slack: Slack Integration](integrations/slack.md)                     |
| Google Drive    | [:material-google-drive: Google Drive Integration](integrations/google-drive.md)       |
| Google Gmail    | [:material-gmail: Gmail Integration](integrations/gmail.md)                     |
| Google Calendar | [:material-calendar: Google Calendar Integration](integrations/google-calendar.md) |
| Microsoft Teams | [:material-microsoft-teams: Microsoft Teams Integration](integrations/microsoft-teams.md) |

For the required read-only release policy, consult the [:material-file-certificate: Read-Only Integration Policy](security/read-only-integration-policy.md) and the [:material-grid: Capability Matrix](integrations/capability-matrix.md). These pages distinguish the product requirement from currently registered mutation tools and the enforcement evidence still required.

!!! warning "Verify Actual Permissions"

    The intended read-only policy is a security requirement, not proof that every integration currently enforces it. Validate granted OAuth scopes, provider permissions, implemented operations, authorization checks, and relevant tests before claiming compliance.

## 8. Documentation Governance and Quality Assurance

A dependable documentation system requires ownership, technical review, link integrity, and repeatable build validation.

| Governance Area           | Expected Practice                                                                                    |
| ------------------------- | ---------------------------------------------------------------------------------------------------- |
| **Ownership**             | Assign a maintainer to each major documentation domain.                                              |
| **Technical validation**  | Check implementation-specific claims against current evidence.                                       |
| **Change management**     | Review affected documentation alongside code, API, and configuration changes.                        |
| **Editorial consistency** | Maintain consistent terminology, formatting, headings, and cross-references.                         |
| **Technical review**      | Review substantive changes for accuracy, completeness, clarity, and security implications.           |
| **Build validation**      | Run the configured strict documentation build and resolve errors before merging changes.             |
| **Link integrity**        | Check internal links, navigation entries, and relevant external links.                               |
| **Periodic review**       | Reassess outdated content, unresolved gaps, and assigned ownership.                                  |
| **Version alignment**     | Record the relevant release, repository revision, or environment when behavior is version-dependent. |
| **Change traceability**   | Record significant decisions, limitations, and unresolved discrepancies.                             |

!!! important "Documentation Quality Gate"

    Before merging a documentation change:

    1. Verify technical claims against the appropriate evidence.
    2. Review affected pages, navigation entries, and cross-references.
    3. Validate examples, commands, configuration names, and diagrams.
    4. Run the project's configured Zensical build and resolve reported errors.
    5. Record unresolved questions or limitations rather than silently assuming they are resolved.

## 9. Contributing to the Documentation

All contributions should improve technical accuracy, usability, consistency, or maintainability.

1. **Identify the relevant domain.** Locate the page associated with the affected feature, component, API, or operational procedure.
2. **Verify the evidence.** Review applicable source code, tests, configuration, approved requirements, or observed behavior.
3. **Make a focused update.** Document verified behavior, prerequisites, constraints, and operational implications.
4. **Validate references.** Check internal links, navigation, terminology, code examples, commands, and configuration names.
5. **Run validation.** Execute the configured strict Zensical build and resolve reported errors.
6. **Submit for review.** Explain the change and identify unresolved questions, limitations, or related implementation changes.
7. **Keep related pages aligned.** Update other references when the change affects multiple components or workflows.

!!! danger "Contribution Requirements"

    Do not introduce fabricated test results, unverified capabilities, unsupported security claims, undocumented configuration assumptions, or examples containing sensitive information.

    If a technical detail cannot be verified, state the uncertainty explicitly.

## 10. Documentation Metadata

The following table records the current baseline and identifies governance details that still require confirmation.

| Field                       | Value                                                 |
| --------------------------- | ----------------------------------------------------- |
| **Product**                 | WhiteLotusAI                                          |
| **Organization**            | Whitelotus Corporation                                |
| **Documentation Type**      | Official Product & Engineering Reference              |
| **Documentation Framework** | Zensical                                              |
| **Documentation Status**    | Initial Baseline                                      |
| **Documentation Owner**     | To be assigned                                        |
| **Current Product Release** | To be verified                                        |
| **Repository Revision**     | To be recorded where applicable                       |
| **Last Technical Review**   | Pending                                               |
| **Next Scheduled Review**   | To be established                                     |
| **Review Frequency**        | Following relevant changes and at scheduled intervals |

!!! note "Metadata Maintenance"

    Update these values when ownership, release information, review responsibilities, and documentation maturity have been established. Do not present pending metadata as verified information.

## 11. Documentation Commitment

WhiteLotusAI documentation is intended to remain a dependable engineering asset throughout the product lifecycle.

Every substantive update should strengthen one or more of the following:

- **Technical accuracy:** Claims reflect verified behavior or clearly identified intent.
- **Architectural clarity:** System boundaries, responsibilities, dependencies, and design decisions are understandable.
- **Reproducibility:** Procedures can be followed and evaluated by qualified team members.
- **Security and quality:** Security expectations and validation requirements are documented responsibly.
- **Operational readiness:** Deployment, monitoring, troubleshooting, and recovery guidance remain actionable.
- **Maintainability:** Documentation stays aligned with relevant changes and has clear ownership.
- **Traceability:** Important requirements, implementation claims, and decisions can be connected to appropriate evidence.

!!! success "Long-Term Objective"

    Establish a coherent, navigable, version-aligned documentation system that enables stakeholders to understand WhiteLotusAI, work with its implementation, validate its behavior, and maintain it responsibly.

---

**WhiteLotusAI — documented with precision, maintained with discipline, and engineered for continuous improvement.**

[^1]: Documentation statements should be interpreted within the scope of their supporting evidence, applicable product version, and documented verification conditions.
