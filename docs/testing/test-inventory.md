---
title: Test Inventory
description: Inventory of WhiteLotusAI automated tests, repository-level test scripts, verification gaps, and execution evidence.
---

# :material-archive-search-outline: Test Inventory

This document inventories test files and manual test scripts identified in the available WhiteLotusAI repository snapshot. It records their locations, apparent testing scope, execution considerations, and areas requiring further verification.

The inventory supports test discovery and maintenance. It does not independently establish test correctness, verified coverage, or release readiness.

!!! NOTE
    
    **Documentation status:** This inventory is based on repository source inspection. Test execution results have not been independently verified as part of this documentation task. Treat the coverage descriptions as preliminary until the corresponding assertions and test results have been reviewed.

## 1. Inventory at a glance

The current repository snapshot contains 70 files matching `test_*.py`: 25 under the six service packages and 45 under the repository-level `tests/` tree. It also contains five standalone shell scripts whose names and paths identify them as test or integration-check scripts. File discovery does not establish that any test has been executed or passed.

| Category | Identified artifacts | Primary purpose |
|---|---:|---|
| Chat service tests | 11 | Chat agent, planner, Gmail, Teams, time and health regressions |
| User service tests | 2 | Health and tenant scoping |
| RAG service tests | 5 | Knowledge base, QA, retrieval latency, tenant guard and health |
| Integrations service tests | 4 | Gmail behavior, provider capability metadata and health |
| REST API tests | 2 | Authentication Redis-failure behavior and health |
| Session service tests | 1 | Worker health behavior |
| Repository-level Python tests | 45 | Backend, QA, provider API, document and plugin callback coverage |
| Standalone shell test scripts | 5 | MCP, OAuth, plugin-connection and Calendar integration workflows |

**Counting rule:** Counts are based on `find . -type f -name 'test_*.py'` in the inspected checkout, with repository-level tests grouped under `tests/`. Shell scripts are counted separately and are not included in the 70 Python modules.

## 2. Service test inventory

The following inventory lists all Python modules matching `test_*.py` in the current checkout. Descriptions are intentionally limited to what filenames and module names establish; inspect assertions and fixtures before treating a module as coverage evidence.

| Component | Test modules | Count |
|---|---|---:|
| Chat | `test_document_resolver_regression.py`, `test_email_tab_queries.py`, `test_gmail_query_args.py`, `test_gmail_read_intents.py`, `test_gmail_read_regression.py`, `test_health.py`, `test_planner_catalog_tiering.py`, `test_registry_audit_timeout.py`, `test_smoke.py`, `test_teams_regression.py`, `test_time_service_explicit_dates.py` | 11 |
| User | `test_health.py`, `test_tenant_scoping.py` | 2 |
| RAG | `test_health.py`, `test_knowledge_base.py`, `test_qa_system.py`, `test_retriever_latency.py`, `test_tenant_guard.py` | 5 |
| Integrations | `test_gmail_oldest_sort.py`, `test_gmail_read_regression.py`, `test_health.py`, `test_provider_capabilities.py` | 4 |
| REST API | `test_auth_redis_failure.py`, `test_health.py` | 2 |
| Session | `test_health.py` | 1 |
| Repository backend | 33 modules under `tests/backend/`, including agent imports, planner/Plan IR, confirmation engine, tool result, tenancy, regression, read-only gate, security, resilience, SSE, migration order and time handling | 33 |
| Repository QA | `test_qa_document_extraction.py`, `test_qa_document_flow.py`, `test_qa_plugin_flow.py` | 3 |
| Repository provider API | `test_v1_documents.py`, `test_v1_gmail.py`, `test_v1_google_calendar.py`, `test_v1_google_drive.py`, `test_v1_jira.py`, `test_v1_multi_source.py`, `test_v1_slack.py`, `test_v1_teams.py` | 8 |
| Repository plugin callback | `tests/test_plugin_callbacks.py` | 1 |

### :material-clipboard-check-outline: Review guidance

Before assigning a test module to a specific coverage requirement:

- Inspect the test implementation and its assertions.
- Review `conftest.py` files, fixtures, mocks, and shared configuration.
- Confirm that tests fail when the behavior they protect is deliberately broken.
- Distinguish isolated unit tests from tests requiring external services.
- Record execution results separately from repository inspection findings.

!!! warning "Makefile targets and worker startup"
    The six service Makefiles define a `test` target that runs `uv run coverage run -m pytest ${module}`, then `uv run coverage report`, and then `uvx ruff check`. The current GitLab pipeline does not invoke these targets or run pytest; see Section 4. Also, Session, User, and RAG are RabbitMQ workers, while their Makefile `run` targets still invoke Uvicorn `package.app.main:app`; verify or correct those run targets before relying on them.

## 3. Repository-level test scripts

The repository snapshot also contains scripts that exercise integration workflows. These are operationally different from isolated unit tests and may modify persistent connection state.

| Script | Apparent purpose | Execution considerations |
|---|---|---|
| `tests/test_plugin_callbacks.py` | Exercises storage and retrieval of OAuth token records for several providers through the user service | Requires the appropriate service environment and dependencies. Review test data and credential handling before execution. |
| `tests/test_plugin_connections.sh` | Exercises plugin connection status and OAuth authorization redirects | Requires running application services and valid test configuration. |
| `tests/test_e2e_plugin_connect.sh` | Exercises a Gmail connection lifecycle using service APIs and token-storage calls | Changes connection state and depends on running containers and services. Never run against production resources. |
| `tests/test_gcal.sh` | Checks Google Calendar authorization redirection and related connection/token records | Requires running services and database access. Never run against production resources. |
| `plugin/test_mcp.sh` | Exercises the MCP server workflow | Inspect provider credentials, target endpoints and side effects before execution. |
| `tests/connect_google_cal.sh` | Generates a Google Calendar OAuth authorization URL using the local login API | Requires an isolated local environment; do not run until the embedded login details are removed and supplied through environment variables. |

!!! danger "Hard-coded login details in shell workflows"
    Source inspection found literal login credentials in `tests/test_plugin_connections.sh`, `tests/test_e2e_plugin_connect.sh`, `tests/test_gcal.sh`, and `tests/connect_google_cal.sh`. Their current validity has not been established. Do not execute these scripts as checked in. Remove the literals, read credentials from a secure environment or secret store, use dedicated test accounts, and rotate any credential that may still be valid. Credential values are intentionally not reproduced in this documentation.

### :material-shield-lock: Security requirements before execution

!!! WARNING
    
    A filename containing `test` does not establish that a script is safe. Some scripts can access credentials, change integration state, or interact with real services.

Before executing or committing a manual test script:

1. Inspect the complete script, including sourced files and subprocesses.
2. Check for passwords, OAuth tokens, internal secrets, and production identifiers.
3. Replace sensitive literals with environment variables and use dedicated test credentials.
4. Confirm that API endpoints, database connections, and service URLs target an isolated test environment.
5. Identify all possible side effects, including token persistence and connection-state changes.
6. Ensure the script cannot send messages, modify real user resources, or affect production data.
7. Rotate any real credential found in source control according to the organization's incident-response process.

## 4. Test workflow and evidence

The repository's `.gitlab-ci.yml` defines a `test` stage with a `lint` job. That job runs Ruff against the Python service directories, but each Ruff command is followed by `|| true`; therefore Ruff findings or command failures do not fail the job. The pipeline does not invoke pytest, coverage, frontend tests, or the service Makefile `test` targets. The CI stage is not evidence that the Python test inventory passed.

!!! warning "Some repository test imports target modules absent from this checkout"
    Static import inspection found repository-level test imports for `package.app.agent.dag_runtime`, `plan_ir`, `plan_repair`, `planner`, `planner_provider_policy`, and `time_service`, but no corresponding module files or package directories exist in the inspected source tree. This means the 70-file discovery count must not be read as proof that all test modules are importable or collectable. Verify these imports against the intended branch/revision and resolve the test/source mismatch before treating those suites as executable coverage. No pytest collection or test execution was performed for this documentation audit.

The pipeline is restricted to the `main` branch. Separate build jobs build and push `linux/amd64` images, and the deploy job uses SSH to update the production Compose deployment. Check the active GitLab configuration and runner result for each release; do not infer successful test execution from a successful pipeline alone.

The following diagram illustrates the recommended process for turning an identified test artifact into recorded verification evidence.

```mermaid
flowchart TD
    A["Identify\n test artifact"] --> B["Inspect\n implementation\n and\n fixtures"]
    B --> C["Review\n dependencies\n and\n side effects"]

    G -- "Yes" --> H["Record command,\n environment,\n and\n result"]
    H --> L["Update\n verification\n status"]
    D -- "Yes" --> F["Execute\n approved\n test command"]
    F --> G{"Expected\n result observed?"}
    G -- "No" --> I["Record failure\n and\n investigate"]
    I --> J["Create\n or\n link a defect"]
    J --> K["Add\n regression\n coverage\n after fix"]
    
    C --> D{"Safe\n isolated\n environment?"}
    D -- "No" --> E["Isolate\n dependencies\n and\n test data"]
    E --> C

    K --> F

    classDef work fill:#DCEBFA,stroke:#3975B7,color:#17365D,stroke-width:1.3px
    classDef decision fill:#FCE8CF,stroke:#B7791F,color:#704214,stroke-width:1.3px
    classDef issue fill:#F9DEDC,stroke:#B3261E,color:#7F1D1D,stroke-width:1.3px
    classDef done fill:#D9F2E6,stroke:#23835B,color:#174B37,stroke-width:1.3px

    class A,B,C,E,F,H work
    class D,G decision
    class I,J,K issue
    class L done
```

### :material-file-document-check-outline: Recommended evidence record

For each meaningful test run, retain the following information in the team's approved reporting system:

| Field | Required evidence |
|---|---|
| Test target | Service, module, script, or test selection |
| Revision | Git commit or other immutable revision identifier |
| Command | Exact command executed |
| Environment | Relevant runtime, dependency, and configuration details |
| Dependencies | Database, Redis, RabbitMQ, provider APIs, and other required services |
| Result | Passed, failed, blocked, or not verified |
| Failure details | Relevant output, error, and linked defect, where applicable |
| Execution date | Date and time of the run |
| Side effects | State changes or cleanup performed, if any |

Do not include secret values, access tokens, private message content, or other sensitive data in execution logs.

## 5. Coverage gaps requiring verification

The following areas are recommended verification targets. Their inclusion does not prove that tests are absent elsewhere in the repository.

### 5.1 Integration security

| Verification target | Evidence to seek |
|---|---|
| User-to-user data isolation across all six supported integrations | Tests demonstrating that one user cannot retrieve another user's connected data |
| Authentication and authorization failures | Negative tests for missing, invalid, expired, or insufficient authorization |
| Credential lifecycle | Tests for missing, expired, revoked, and malformed credentials |
| OAuth protections | Tests for state validation, callback replay, and PKCE where applicable |
| Provider failure handling | Tests for rate limits, timeouts, malformed responses, and upstream errors |
| Sensitive-data handling | Tests or inspection evidence demonstrating that secrets and confidential content are not exposed in logs or client responses |

### 5.2 Read-only policy enforcement

| Verification target | Evidence to seek |
|---|---|
| Write-capable tools | Tests confirming that disallowed operations are rejected when read-only mode is enabled |
| Write-capable API endpoints | Server-side enforcement tests for every relevant exposed route |
| Confirmation and planner inputs | Tests showing that model-generated flags or arguments cannot bypass authorization |
| Alternate execution paths | Tests confirming that fallback paths preserve the same policy checks |
| Provider-side effects | Negative tests verifying that rejected operations never reach the provider |

### 5.3 AI orchestration and agent behavior

| Verification target | Evidence to seek |
|---|---|
| Intent handling | Ambiguous, unsupported, and incorrectly classified requests |
| Tool validation | Invalid tool names, malformed arguments, and schema violations |
| Prompt injection | Adversarial instructions in user input and retrieved external content |
| Authorization order | Tests proving authentication and authorization occur before protected tool execution |
| Failure handling | Retry exhaustion, timeouts, and provider failures |
| Context isolation | Tests preventing conversation and tool-result leakage across users |

### 5.4 Operational reliability

| Verification target | Evidence to seek |
|---|---|
| Startup validation | Missing or invalid required configuration |
| Health checks | Dependency outages and unavailable providers |
| Infrastructure failures | Database, Redis, and messaging-service failures |
| Token lifecycle | Token refresh and persistence failures |
| Resource limits | Request-size bounds, pagination, and bounded execution time |
| Cleanup and shutdown | Safe handling of incomplete requests and resource cleanup |

!!! IMPORTANT
    
    A requirement should be marked **verified** only when the relevant implementation has been reviewed and suitable test results or other accepted evidence have been recorded. Documentation alone is not implementation evidence.

## 6. Running tests safely

There is no single test command that can be assumed to work for every service and script. Determine the supported command from the relevant project configuration and dependency setup.

### 6.1 Execution checklist

- [ ] Confirm the correct repository revision and working tree.
- [ ] Inspect the test module, fixtures, configuration, and setup instructions.
- [ ] Identify required environment variables and external dependencies.
- [ ] Use isolated databases, dedicated test accounts, and non-production credentials.
- [ ] Verify that the test cannot modify real user resources or trigger unintended external actions.
- [ ] Run the supported command and capture the actual exit status.
- [ ] Review failures, skipped tests, warnings, and unexpected side effects.
- [ ] Store the execution evidence and update the inventory only when justified.

### 6.2 Command template

Use the command appropriate to the selected service and its project configuration. The following is a template, not a claim that this exact command has been validated for every service.

```bash
# Run from the relevant service/package directory.
# Replace the placeholder with an actual test module.
pytest <path-to-test-module> -v
```

For a shell-based integration test, first inspect its contents and prerequisites:

```bash
# Review the script before execution.
sed -n '1,240p' tests/test_plugin_connections.sh

# Execute only after confirming that its target environment is isolated.
bash tests/test_plugin_connections.sh
```

The second command is intentionally conditional: do not execute the script until its endpoints, credentials, and possible state changes have been reviewed.

## 7. Reporting and verification status

Use the following terminology consistently across testing documentation and release reports.

| Status | Meaning |
|---|---|
| **Identified** | A test file or test scenario exists in the inspected repository |
| **Reviewed** | The relevant implementation, assertions, and dependencies have been inspected |
| **Executed** | The test command was run in a recorded environment |
| **Passed** | Execution completed successfully with the expected result |
| **Failed** | Execution produced a failure or unexpected result |
| **Blocked** | Execution could not proceed because a required dependency, configuration, or prerequisite was unavailable |
| **Not verified** | Available evidence is insufficient to establish the current verification status |

These statuses are evidence labels, not a substitute for a test report. For example, a test can be **Identified** without being **Reviewed**, and a successful command does not establish that the assertions provide adequate coverage.

### :material-chart-box-outline: Coverage reporting rules

- Do not report coverage percentages unless they come from a reproducible coverage process.
- Do not equate the number of test files or test cases with verified code coverage.
- Distinguish skipped tests from passing tests.
- Do not describe a test as passed without an actual execution result.
- Record the revision and environment associated with every reported result.
- Keep source-inspection findings separate from runtime verification evidence.

## 8. Maintenance and release review

Update this inventory whenever test files are added, removed, renamed, or materially changed.

Before each release:

- [ ] Reconcile the listed paths with the actual repository.
- [ ] Review test descriptions against current assertions.
- [ ] Reassess script prerequisites and security implications.
- [ ] Identify new or unresolved coverage requirements.
- [ ] Link the latest relevant test execution evidence.
- [ ] Confirm that failed, blocked, and unverified tests are represented accurately.

For maintainability, keep this inventory focused on **what testing artifacts exist and what they establish**. Detailed test procedures belong in the testing strategy or service-specific documentation; release acceptance decisions belong in the release process.

---

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">♞</span>
    <strong class="wl-doc-card__title">Testing Strategy</strong>
    <p class="wl-doc-card__description">
      Testing methodology, validation approach, coverage objectives, and quality assurance requirements.
    </p>
    <a class="wl-doc-card__link" href="strategy.md">
      Explore Testing Strategy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▦</span>
    <strong class="wl-doc-card__title">Test Cases</strong>
    <p class="wl-doc-card__description">
      Defined test scenarios, expected outcomes, validation steps, and verification coverage across application components.
    </p>
    <a class="wl-doc-card__link" href="test-cases.md">
      Explore Test Cases <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">Read-Only Integration Security Policy</strong>
    <p class="wl-doc-card__description">
      Mandatory integration restrictions, server-side enforcement controls, prohibited mutations, and security acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../security/read-only-integration-policy.md">
      Review Integration Security Policy <span aria-hidden="true">→</span>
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
</div>

**Document scope:** This inventory records testing artifacts identified in the available repository snapshot. It does not certify production readiness, replace a security review, or establish that the documented requirements are implemented.