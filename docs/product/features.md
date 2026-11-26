---
title: Feature Catalogue
description: Repository-backed overview of WhiteLotusAI capabilities, integration tools, verification states, and read-only release requirements.
---

# :material-view-grid: Feature Catalogue

> **Product capability reference**
>
> This catalogue describes capabilities represented in the WhiteLotusAI repository[^1]. It separates evidence of implementation from proof of successful runtime behavior.


!!! info "Documentation status: source-inspected baseline"
    The entries below record implementation or configuration evidence identified during source inspection. This page does **not** certify runtime operation, security, release readiness, or end-to-end test coverage. Update a feature's status only when the relevant acceptance evidence is available.

## 1. Purpose and interpretation

This document is the working catalogue of product capabilities represented in the current WhiteLotusAI source code. It is intended to help product, engineering, QA, security, and operations teams understand what is present and what remains to be demonstrated.

Four evidence states must be kept distinct:

| Evidence state | Meaning | What it does **not** prove |
|---|---|---|
| **Source present** | A corresponding implementation, route, configuration entry, or tool definition exists. | That it is complete, configured, or usable. |
| **Registered** | The chat service registers the plugin during startup, according to the inspected source. | That provider authorization or API requests succeed. |
| **Frontend listed** | The frontend catalogue contains an integration entry or flag. | That the integration is enabled, connected, or healthy. |
| **Runtime verified** | Defined acceptance criteria have passed in a representative environment and evidence is recorded. | That untested paths or all provider configurations are verified. |

!!! warning "Do not equate source presence with a working feature"
    A code path can be incomplete, misconfigured, unavailable due to credentials or provider access, or untested. Use **Verified** only for the specific operation and behavior for which evidence exists.

## 2. Capability summary

| Capability area | Evidence identified in repository | Current verification requirement |
|---|---|---|
| Conversational AI and orchestration | Chat service, agent workflow, and model-provider configuration | Validate representative prompts, response generation, tool selection, and failure handling. |
| Streaming responses | Frontend and backend streaming paths | Verify full end-to-end stream completion, disconnects, errors, and cancellation behavior. |
| Session management | Session-related routes and worker code | Test creation, listing, switching, deletion, and authorization boundaries. |
| Authentication and profiles | Authentication and profile-related API code | Complete functional and security testing, including token and session lifecycle. |
| Knowledge base and retrieval | RAG service and document-processing code | Test ingestion, retrieval relevance, data isolation, and failure behavior. |
| Plugin registry | Startup registration and tool registry | Verify runtime registration and the behavior of each dispatched tool. |
| Plugin permissions | Tool categories, permission checks, and confirmation handling | Test authorization policy and denied/negative paths, including alternate dispatch paths. |
| External integrations | Six plugin implementations | Verify OAuth or connection setup, provider access, and every operation in scope. |
| Docker deployment | Local and production Compose configurations | Perform environment-specific deployment and operational checks. |

## 3. Conversational AI and orchestration

The repository contains a chat service, agent workflow code, model-provider configuration, and plugin tool-dispatch functionality. The inspected implementation includes the following feature areas:

- Chat request processing and response generation.
- Streaming-related response paths.
- LangGraph nodes `load_context`, `agent_loop`, and `llm`; the agent loop performs model/tool iterations internally.
- Plugin discovery and dispatch.
- Permission checks and confirmation handling for write-capable operations.
- Durable, tenant/user/session-scoped pending-action records for `WRITE` and `DESTRUCTIVE` operations, binding approval to the stored action ID and payload hash; the default expiry is 900 seconds (`CONFIRMATION_TTL_SECONDS`). The approval mechanism is not a strict read-only allowlist.
- Plugin connectivity checks and tool-call metrics.

The diagram below is a **conceptual view of the feature path**, not a deployment diagram or guarantee that every branch currently passes acceptance tests.

```mermaid
flowchart TD
    A(["User request"]) --> B["load_context"]
    B --> C{"Direct response?"}
    C -->|Yes| H["llm response node"]
    C -->|No| D["agent_loop<br/>model-driven reasoning"]
    D --> E{"Registered tool call?"}
    E -->|No| H
    E -->|Yes| F["Permission and<br/>approval gate"]
    F --> G["Tool registry dispatch"]
    G --> I["Provider result"]
    I --> D
    H --> J(["Stream response"])

    classDef request fill:#E8F0FE,stroke:#4F83CC,color:#23345B
    classDef orchestration fill:#EDE9FE,stroke:#7C3AED,color:#3B267A
    classDef policy fill:#FFF2CC,stroke:#D97706,color:#7C3E00
    classDef output fill:#DDF5E5,stroke:#25804B,color:#16452B
    class A request
    class B,D,G,I orchestration
    class C,E,F policy
    class H,J output
    linkStyle default stroke:#9CA3AF,stroke-width:1.3px
```

### What must be verified

- Model-driven request interpretation and tool selection for clear, ambiguous, follow-up, and multi-part requests; `load_context` parses structured UI action payloads and does not classify natural-language intent.
- Whether streaming starts, continues, and terminates correctly under normal and error conditions.
- Provider timeouts, invalid credentials, unavailable dependencies, and malformed tool responses.
- Retry behavior and whether a failed operation can be executed more than once.
- Permission checks across all registered tools and dispatch paths.
- Whether monitoring and tool-call metrics capture success and failure accurately.

!!! note "Evidence discipline"
    The existence of orchestration nodes does not prove that every user workflow, response quality target, retry path, or recovery behavior works correctly.

## 4. External integration catalogue

### 4.1 Registered plugins and frontend catalogue flags

The inspected chat-service startup code registers six plugin implementations:

| Integration | Backend implementation label | Frontend catalogue flag in inspected source |
|---|---|---:|
| [:material-jira: Jira](../integrations/jira.md) | Jira plugin | `live: true` |
| [:material-slack: Slack](../integrations/slack.md) | Slack plugin | `live: true` |
| [:material-google-drive: Google Drive](../integrations/google-drive.md)| Google Drive plugin | `live: true` |
| [:material-gmail: Google Gmail](../integrations/gmail.md) | Email plugin | `live: true` |
| [:material-calendar: Google Calendar](../integrations/google-calendar.md) | Google Calendar plugin | `live: true` |
| [:material-microsoft-teams: Microsoft Teams](../integrations/microsoft-teams.md) | Teams plugin | `live: true` |

!!! warning "A catalogue flag is not a health check"
    The frontend `live` flag is a catalogue setting only. Backend registration likewise does not prove that OAuth, credentials, provider APIs, tenant settings, or a user's connection are functioning. Microsoft Teams is marked `live: true` in the inspected frontend catalogue, but runtime availability remains unverified until OAuth and provider calls are tested.

### 4.2 Operation inventory

The lists below reflect tool definitions recorded during source inspection. They are an inventory of declared operations, **not an endorsement that they should be available in the initial read-only release**.

=== ":material-jira: Jira"

    <div class="grid cards" markdown>

    - **Read-capable operations**

        ---

        - `list_projects`
        - `search_issues`
        - `get_issue`
        - `search_users`
        - `list_sprint_issues`
        - `get_issue_changelog`
        - `get_issue_links`
        - `list_epic_children`
        - `list_boards`
        - `list_sprints`

    - **Write-capable operations**

        ---

        - `create_issue`
        - `update_issue`
        - `transition_issue`
        - `add_comment`

    - **Destructive operation**

        ---

        - `delete_issue`

    </div>

    !!! warning "Read-only release boundary"
        Issue creation is declared in source and must be excluded or denied in the initial read-only release.

    !!! info "More details: Visit the [:material-jira: Jira Integration](../integrations/jira.md)."

=== ":material-slack: Slack"

    <div class="grid cards" markdown>

    - **Read-capable operations**

        ---

        - `list_channels`
        - `get_channel_history`
        - `search_messages`
        - `get_thread_replies`
        - `get_user`
        - `get_channel_info`

    - **Write-capable operations**
        
        ---

        - `send_message`
        - `update_message`

    - **Destructive operation**

        ---

        - `delete_message`
    
    </div>

    !!! warning "Read-only release boundary"
        Sending a message is outside the initial read-only scope and must not be executable in that release.

    !!! info "More details: Visit the [:material-slack: Slack Integration](../integrations/slack.md)."     

=== ":material-google-drive: Google Drive"

    <div class="grid cards" markdown>

    - **Read-capable operations**

        ---

        - `list_files`
        - `search_files`
        - `get_file`
        - `search_by_type`
        - `search_by_date`
        - `search_shared_files`
        - `search_starred_files`
        - `list_folders`
        - `list_permissions`
        - `read_spreadsheet_range`
        - `read_file_content`

    - **Write-capable operations**

        ---

        - `create_folder`
        - `move_file`
        - `create_file`
        - `rename_file`
        - `update_file_content`
        - `copy_file`
        - `star_file`

    - **Destructive operations**

        ---

        - `delete_file`
        - `share_file`
        - `remove_permission`
    
    </div>

    !!! danger "Read-only release boundary"
        File creation, movement, renaming, deletion, copying, sharing, starring, and permission changes are outside a strictly read-only scope.

    !!! info "More details: Visit the [:material-google-drive: Google Drive Integration](../integrations/google-drive.md)."   

=== ":material-gmail: Google Gmail"

    <div class="grid cards" markdown>

    - **Read-capable operations**

        ---

        - `gmail_query`
        - `get_profile`
        - `get_inbox_stats`
        - `read_inbox`
        - `get_email`
        - `get_thread`
        - `list_attachments`
        - `download_attachment`
        - `read_attachment_text`
        - `read_drafts`
        - `get_label_stats`
        - `list_labels`

    - **Write-capable operations**
        
        ---

        - `draft_email`
        - `send_email`
        - `reply_email`
        - `forward_email`
        - `modify_labels`
        - `mark_read`
        - `mark_unread`
        - `archive_email`
        - `star_email`
        - `update_draft`

    - **Destructive operations**

        ---
        
        - `trash_email`
        - `delete_draft`
        - `delete_email`
    
    </div>

    !!! danger "Read-only release boundary"
        The source contains draft creation, sending, replies, forwarding, label changes, mailbox state changes, and a destructive trash operation. These tools must be excluded or reliably denied while the approved release scope is read-only.

    !!! info "More details: Visit the [:material-gmail: Gmail Integration](../integrations/gmail.md)."     

=== ":material-calendar: Google Calendar"

    <div class="grid cards" markdown>

    - **Read-capable operations**

        ---

        - `list_events`
        - `list_calendars`
        - `get_event`

    - **Write-capable operations**
        
        ---

        - `create_event`
        - `update_event`

    - **Destructive operation**

        ---

        - `delete_event`
    
    </div>

    !!! warning "Deletion classification"
        The current tool definition categorizes `delete_event` as `DESTRUCTIVE`. The central Chat dispatch path requires an approved pending action for both `WRITE` and `DESTRUCTIVE` tools; strict read-only mode must still deny it independently.

    !!! info "More details: Visit the [:material-calendar: Google Calendar Integration](../integrations/google-calendar.md)."
        
=== ":material-microsoft-teams: Microsoft Teams"

    <div class="grid cards" markdown>

    - **Read-capable operations**

        ---

        - `list_teams`
        - `list_channels`
        - `get_messages`
        - `get_message_replies`
        - `list_chats`
        - `get_chat_messages`
        - `get_user_info`
        - `list_members`
        - `search_messages`

    - **Write-capable operations**

        ---
        
        - `send_message`
        - `update_message`

    - **Destructive operation**

        ---

        - `delete_message`
    
    </div>
    
    !!! warning "Availability not established"
        The inspected frontend catalogue sets the Teams `live` flag to `true`. Verify configuration, connection flows, provider permissions, and representative operations before claiming runtime availability.

    !!! info "More details: Visit the [:material-microsoft-teams: Microsoft Teams Integration](../integrations/microsoft-teams.md)."
        

## 5. Read-only scope and permission policy

The initial product requirement is read-only access to the six integrations. However, the inspected source defines tools beyond read-only operations, so the presence of permission categories and confirmation flows must not be described as proof of strict read-only enforcement.

The plugin framework defines four operation categories:

| Category | Meaning in the inspected framework | Read-only release expectation |
|---|---|---|
| `READ` | Read-oriented operation | Allow only after normal authorization checks pass. |
| `WRITE` | State-changing operation | Deny in the read-only release. |
| `DESTRUCTIVE` | Destructive operation | Deny in the read-only release. |
| `UTILITY` | Utility operation | Allow only if explicitly reviewed and safe for the release. |

The default policy in `chat/package/app/plugins/permissions.py` allows `READ` and `UTILITY`, and requires confirmation for both `WRITE` and `DESTRUCTIVE`; unknown categories are denied. The dispatch layer independently treats `WRITE` and `DESTRUCTIVE` tools as approval-protected. The registry also checks permissions during dispatch and requires confirmation for write-capable and destructive tools. This is a confirmation/permission mechanism; it is not, by itself, a strict read-only policy.

### :material-shield-lock: Required controls before claiming read-only compliance

1. Define an explicit release policy that denies all write and destructive integration operations.
2. Enforce that policy in trusted backend dispatch code—not only in the frontend, tool descriptions, or model instructions.
3. Apply the policy consistently to every registered tool and every route or dispatch path.
4. Prove that each write-capable tool is denied even when a caller attempts to confirm the operation.
5. Test direct and alternate execution paths, including MCP-related paths where applicable.
6. Verify that read operations cannot bypass authorization or access another user's data.
7. Record automated and manual evidence in the Security and Testing documentation.

!!! danger "Release-blocking finding"
    Until the controls above are implemented and tested, describe the integrations as **read-capable implementations with additional write-capable operations present in source**—not as fully enforced read-only integrations.

```python title="Illustrative policy shape — not production code"
def is_allowed_in_read_only_release(operation_category: str) -> bool:
    """Conceptual rule; adapt it to the repository's trusted policy layer."""
    return operation_category == "READ"
```

The snippet illustrates the intended rule only. It does not represent a verified implementation or replace the repository's actual authorization and dispatch code. If a utility is required, allowlist it explicitly after review rather than automatically treating all utility tools as safe.

## 6. Identity, sessions, and user data

The repository contains authentication-related routes, profile operations, session-related processing, and database models or migrations supporting application state. The following behaviors need functional and security verification:

- Registration and login.
- Authentication token handling and refresh.
- Logout and session invalidation.
- Profile retrieval and updates.
- Password-change flows.
- Session creation, listing, switching, and deletion.
- Authorization boundaries for user-specific data.
- Failure handling when backing services are unavailable.

!!! warning "Security-sensitive behavior"
    Do not infer that authentication, session invalidation, or access isolation is secure merely because a corresponding route, model, migration, or code path exists. Verify both successful and denied scenarios.

## 7. Knowledge base and retrieval

The repository includes a retrieval-augmented generation (RAG) service and document-processing functionality. The intended feature area includes document ingestion, retrieval, and interaction with stored knowledge.

Before publishing specific guarantees, verify the following:

- [ ] Supported document formats and file-size limits.
- [ ] Ingestion success, partial failure, and retry behavior.
- [ ] Retrieval relevance and grounding of generated answers.
- [ ] Document deletion, retention, and data lifecycle behavior.
- [ ] User-level access controls and tenant/data isolation.
- [ ] Behavior when the retrieval service or embedding provider is unavailable.
- [ ] Treatment of malformed, empty, duplicated, or unsupported documents.

Do not publish unsupported claims about retrieval accuracy, throughput, ingestion capacity, or supported file formats. Record tested limits and the environment used for each measurement.

## 8. Deployment and operations

The repository contains Docker Compose configurations for local and production use. The inspected production configuration also defines frontend delivery through Nginx and a Certbot renewal process.

Deployment documentation and release tests should establish:

- Exact services, ports, and service dependencies in each environment.
- Required environment variables and secret-management practices.
- Health-check behavior and startup ordering.
- Database and message-broker initialization and migrations.
- TLS certificate issuance, renewal, and HTTPS routing.
- Backup and restore procedures.
- Monitoring, alerting, and incident-response procedures.

A Compose file is evidence of intended configuration; it is not proof of a successful or secure production deployment.

## 9. Feature lifecycle and evidence standard

Use the following lifecycle statuses consistently. Assign status to an individual feature or operation instead of applying one label to an entire integration when operations have different evidence levels.

| Status | Definition | Minimum evidence expectation |
|---|---|---|
| **Proposed** | Identified for consideration; implementation is not established. | Requirement or proposal recorded. |
| **In development** | Implementation work is in progress. | Work item and implementation activity identified. |
| **Implemented** | A corresponding code path exists and relevant basic checks pass. | Source/configuration review and basic checks recorded. |
| **Verified** | Defined acceptance criteria have passed with recorded evidence. | Test results identify environment, scenario, result, and date/version. |
| **Deprecated** | Scheduled for removal or replacement. | Replacement/removal plan and affected consumers identified. |
| **Blocked** | A dependency, defect, or decision prevents completion. | Blocker, owner, and next action recorded. |

!!! tip "Keep verification claims narrow"
    If `list_events` passes its acceptance tests, that does not verify `create_event`, OAuth renewal, or every Calendar tenant configuration. Record evidence at the smallest meaningful operation or behavior level.

## 10. Acceptance and release checklist

Use this checklist when promoting a feature from **Implemented** to **Verified**. Mark items only when evidence exists.

- [ ] Expected user behavior and explicit exclusions are documented.
- [ ] Source implementation and configuration have been inspected.
- [ ] Authentication, authorization, and user-data boundaries have been tested.
- [ ] Read-only restrictions are enforced in trusted backend code.
- [ ] Write and destructive operations are denied in the read-only release.
- [ ] Denial remains effective when confirmation is supplied or alternate dispatch paths are used.
- [ ] Success, failure, timeout, malformed-response, and provider-unavailable scenarios are tested.
- [ ] Automated results and required manual test evidence are recorded.
- [ ] Known limitations and release dependencies are documented.
- [ ] Published statements match the tested behavior and actual release configuration.

## 11. Review and maintenance

Review this catalogue whenever plugin tools, authorization policies, API behavior, product scope, model-provider configuration, document processing, or deployment configuration changes.

For every update:

1. Inspect the relevant source and configuration.
2. Identify which statements changed and whether operation classifications changed.
3. Run the applicable unit, integration, security, and end-to-end tests.
4. Update the relevant integration, Security, Testing, and release documentation.
5. Change a feature to **Verified** only when its acceptance evidence is available.

## :material-book-multiple-outline: Related documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">◈</span>
    <strong class="wl-doc-card__title">Integration overview</strong>
    <p class="wl-doc-card__description">Review the connected-provider landscape and individual integration references.</p>
    <a class="wl-doc-card__link" href="../integrations/overview.md">Explore integrations <span aria-hidden="true">→</span></a>
  </div>
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">Security overview</strong>
    <p class="wl-doc-card__description">Review security principles, access boundaries, and policy expectations.</p>
    <a class="wl-doc-card__link" href="../security/overview.md">Review security <span aria-hidden="true">→</span></a>
  </div>
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">✓</span>
    <strong class="wl-doc-card__title">Read-only test plan</strong>
    <p class="wl-doc-card__description">Inspect the test coverage required for read-only provider behavior.</p>
    <a class="wl-doc-card__link" href="../testing/read-only-integration-test-plan.md">View test plan <span aria-hidden="true">→</span></a>
  </div>
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">↗</span>
    <strong class="wl-doc-card__title">System architecture</strong>
    <p class="wl-doc-card__description">Understand the system's documented components and their responsibilities.</p>
    <a class="wl-doc-card__link" href="../architecture/overview.md">Explore architecture <span aria-hidden="true">→</span></a>
  </div>
</div>

[^1]: **Source-inspected** means the corresponding statement was identified during repository review. It does not indicate that the feature was executed or independently verified at runtime.
