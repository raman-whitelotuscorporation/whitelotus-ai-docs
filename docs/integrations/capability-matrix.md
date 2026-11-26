---
title: Integration Capability and Compliance Matrix
description: Source-reviewed inventory of WhiteLotusAI integration capabilities, OAuth permissions, read-only restrictions, and release verification requirements.
---

# :material-grid: Integration Capability and Compliance Matrix

This document provides a consolidated inventory of the capabilities identified in the WhiteLotusAI integration source code. It distinguishes read operations from write-capable operations and defines the verification evidence required before approving a strictly read-only deployment.

!!! info "Documentation status"

    **Status:** Source-reviewed inventory; runtime and end-to-end verification pending.

    This matrix records capabilities identified during source inspection. It does not certify endpoint availability, successful provider operations, deployed configuration, or effective security enforcement.

!!! warning "Read-only mode is not yet verified"

    The inspected implementation exposes write-capable tools and operations across multiple integrations. A read-only user interface or confirmation prompt is not sufficient to enforce a read-only security policy.

    Do not treat any integration as compliant until its tool registry, server-side routes, OAuth scopes, credential isolation, and negative tests have been reviewed.

## 1. Scope and objectives

The matrix serves as a shared reference for engineering, security, QA, and release management.

- **Capability inventory:** Identify the read and write operations represented in the inspected source.
- **Permission review:** Identify OAuth scopes that may permit mutations or broader access than required.
- **Policy enforcement:** Define requirements for blocking disallowed operations at the server boundary.
- **Release verification:** Track evidence for negative tests, authorization, and deployment behavior.
- **Ongoing maintenance:** Keep documented capabilities aligned with source code and deployed configuration.

### :material-bullseye-arrow: Intended outcomes

<div class="grid cards" markdown>

-   :material-magnify: **Source traceability**

    Identify operations and permissions that require review.

-   :material-shield-check: **Read-only enforcement**

    Require server-side denial of disallowed mutations.
</div>
<div class="grid cards" markdown>
-   :material-test-tube: **Testable compliance**

    Define evidence-based acceptance criteria.

-   :material-clipboard-check: **Release readiness**

    Maintain an auditable record of outstanding verification work.

</div>

## 2. Integration summary

The following table summarizes the capabilities identified during source inspection. It is an inventory, not a declaration that each operation is currently enabled or reachable.

| Integration | Identified read capabilities | Identified write capabilities | Read-only assessment |
|---|---|---|---|
| [:material-jira: **Jira**](../integrations/jira.md) | Project, issue, user, board, sprint, changelog, link, and epic-child retrieval | Create/update/transition issue, comment, delete issue | Not verified |
| [:material-slack: **Slack**](../integrations/slack.md) | Channel listing/history, message search, thread replies, user and channel details | Send/update/delete messages | Not verified |
| [:material-google-drive: **Google Drive**](../integrations/google-drive.md) | File/folder search and listing, metadata, permission listing, file content and spreadsheet ranges | Create/update/move/rename/copy/star files; delete/share/remove permissions | Not verified |
| [:material-gmail: **Gmail**](../integrations/gmail.md) | Query, profile, inbox statistics, message/thread, draft, label statistics, labels, attachments and attachment text | Draft/update/send/reply/forward, label/read-state/archive/star changes; trash and delete message/draft | Not verified |
| [:material-calendar: **Google Calendar**](../integrations/google-calendar.md) | Event listing, calendar listing and event retrieval | Create/update events; delete event | Not verified |
| [:material-microsoft-teams: **Microsoft Teams**](../integrations/microsoft-teams.md) | Team/channel listing, channel/chat messages and replies, chat listing, user/member information and search | Send/update/delete messages | Not verified; frontend catalogue lists the provider as live |

!!! note "Interpreting capability status"

    - **Identified:** The operation is represented in the inspected source.
    - **Not verified:** Evidence is insufficient to establish effective read-only enforcement.
    - **Frontend `live` flag:** A catalogue declaration only; either value is not proof of a working provider connection, backend reachability, or effective permission enforcement.

## 3. Capability and permission details

### 3.1 Jira

| Operation | Identified tool | Classification |
|---|---|---|
| List projects | `list_projects` | Read |
| Search issues | `search_issues` | Read |
| Retrieve an issue | `get_issue` | Read |
| Search users | `search_users` | Read |
| List sprint issues | `list_sprint_issues` | Read |
| Retrieve issue changelog | `get_issue_changelog` | Read |
| Retrieve issue links | `get_issue_links` | Read |
| List epic children | `list_epic_children` | Read |
| List boards | `list_boards` | Read |
| List sprints | `list_sprints` | Read |
| Create an issue | `create_issue` | Write |
| Update an issue | `update_issue` | Write |
| Transition an issue | `transition_issue` | Write |
| Add a comment | `add_comment` | Write |
| Delete an issue | `delete_issue` | Destructive |

**OAuth review:** `_JIRA_SCOPES` requests `read:jira-work`, `write:jira-work`, `read:jira-user`, `read:board-scope:jira-software`, and `offline_access`. The combined request is write-capable because it includes `write:jira-work`; the source comment associates that scope with `create_issue`.

**Required action:** Review issue-creation paths, alternate handlers, and authorization behavior. Confirm that token refresh capability does not bypass user or operation-level authorization.

### 3.2 Slack

| Operation | Identified tool | Classification |
|---|---|---|
| List channels | `list_channels` | Read |
| Retrieve channel history | `get_channel_history` | Read |
| Search messages | `search_messages` | Read |
| Retrieve thread replies | `get_thread_replies` | Read |
| Retrieve a user | `get_user` | Read |
| Retrieve channel information | `get_channel_info` | Read |
| Send a message | `send_message` | Write |
| Update a message | `update_message` | Write |
| Delete a message | `delete_message` | Destructive |

**OAuth review:** `_SLACK_SCOPES` requests `channels:read`, `channels:history`, `chat:write`, `groups:read`, `groups:history`, `channels:join`, and `users:read` for the bot grant. `_SLACK_USER_SCOPES` separately requests `search:read` for the user-token grant. `chat:write` posts messages and `channels:join` permits the app to join public channels; the complete request is not strictly read-only.

**Required action:** Determine whether message-writing permission can be removed for the intended deployment. Ensure that every message-sending path is denied when read-only mode is enabled.

### 3.3 Google Drive

**Identified read tools**

`list_files`, `search_files`, `get_file`, `search_by_type`, `search_by_date`, `search_shared_files`, `search_starred_files`, `list_folders`, `list_permissions`, `read_spreadsheet_range`, and `read_file_content`.

**Identified write-capable tools**

**Write:** `create_folder`, `move_file`, `create_file`, `rename_file`, `update_file_content`, `copy_file`, and `star_file`. **Destructive:** `delete_file`, `share_file`, and `remove_permission`.

**OAuth review:** `_GDRIVE_SCOPES` requests `openid`, `userinfo.email`, `drive`, `drive.readonly`, `drive.file`, and `drive.metadata.readonly`. The broad `drive` scope is explicitly present and is not constrained by the additional read-only scopes; the combined request is not read-only.

**Required action:** Determine the effective access granted by the complete scope set and existing user consent. Test file mutations, folder operations, sharing changes, and permission removal independently.

### 3.4 Google Gmail

**Identified read tools**

`gmail_query`, `get_profile`, `get_inbox_stats`, `read_inbox`, `get_email`, `get_thread`, `list_attachments`, `download_attachment`, `read_attachment_text`, `read_drafts`, `get_label_stats`, and `list_labels`.

**Identified write-capable tools**

**Write:** `draft_email`, `send_email`, `reply_email`, `forward_email`, `modify_labels`, `mark_read`, `mark_unread`, `archive_email`, `star_email`, and `update_draft`. **Destructive:** `trash_email`, `delete_draft`, and `delete_email`.

**OAuth review:** The primary Gmail handler requests `openid`, `userinfo.email`, `gmail.readonly`, `gmail.compose`, `gmail.modify`, and `https://mail.google.com/`. The full-mailbox scope is included for permanent message deletion according to the handler comment. The separate MCP OAuth handler requests the first five scopes but does not request `https://mail.google.com/`. Neither combined request should be described as read-only.

**Required action:** Review scope minimization, tool registration, and every write-capable route. Verify that disallowed operations are rejected before any provider mutation.

### 3.5 Google Calendar

| Operation | Identified tool | Classification |
|---|---|---|
| Retrieve calendar events | `list_events` | Read |
| List calendars | `list_calendars` | Read |
| Retrieve an event | `get_event` | Read |
| Create an event | `create_event` | Write |
| Update an event | `update_event` | Write |
| Delete an event | `delete_event` | Destructive |

**OAuth review:** `_GCAL_SCOPES` requests `openid`, `userinfo.email`, `calendar.readonly`, and `calendar.events`. `calendar.events` permits event management, so the combined request is not read-only.

**Required action:** Block event creation and deletion in strict read-only mode, including requests that bypass the chat interface and invoke integration routes directly.

### 3.6 Microsoft Teams

| Operation | Identified tool | Classification |
|---|---|---|
| List teams | `list_teams` | Read |
| List channels | `list_channels` | Read |
| Retrieve channel messages | `get_messages` | Read |
| Retrieve message replies | `get_message_replies` | Read |
| List chats | `list_chats` | Read |
| Retrieve chat messages | `get_chat_messages` | Read |
| Retrieve user information | `get_user_info` | Read |
| List members | `list_members` | Read |
| Search messages | `search_messages` | Read |
| Send a message | `send_message` | Write |
| Update a message | `update_message` | Write |
| Delete a message | `delete_message` | Destructive |

**OAuth review:** `_TEAMS_SCOPES` requests `Team.ReadBasic.All`, `Channel.ReadBasic.All`, `ChannelMessage.Read.All`, `ChannelMessage.Send`, `ChannelMessage.ReadWrite`, `TeamMember.Read.All`, `User.ReadBasic.All`, `Chat.ReadWrite`, and `offline_access`. The request includes message/chat write permissions. The chat plugin `REQUIRED_SCOPES` constant is a separate, shorter declaration and does not replace the handler request.

**Frontend status:** The plugin catalogue currently declares the provider as live. This does not establish a working OAuth connection or successful provider calls.

**Required action:** Independently verify backend route registration, OAuth scope requirements, tool availability, and message-sending restrictions. Do not infer runtime readiness from the frontend flag.

## 4. Read-only enforcement model

Strict read-only behavior must be enforced by trusted server-side components. The language model, frontend, and user confirmation flow must not be the final security boundary.

```mermaid
flowchart TD
    A["User request"] --> B["Authenticate\n identity"]
    B --> C{"Identity valid?"}
    C -- "No" --> X["Reject request"]
    C -- "Yes" --> D["Resolve tool\n and\n operation"]
    D --> E{"Explicitly\n allowlisted read?"}
    E -- "No" --> Y["Deny operation"]
    E -- "Yes" --> F["Authorize user\n and\n resource"]
    F --> G{"Access permitted?"}
    G -- "No" --> Z["Reject\n with\n safe error"]
    G -- "Yes" --> H["Call\n provider read\n operation"]
    H --> I["Return\n filtered result"]

    classDef decision fill:#E0E7FF,stroke:#4338CA,color:#1E1B4B,stroke-width:1.5px;
    classDef allow fill:#D1FAE5,stroke:#047857,color:#064E3B,stroke-width:1.5px;
    classDef deny fill:#FEE2E2,stroke:#B91C1C,color:#7F1D1D,stroke-width:1.5px;
    classDef process fill:#F1F5F9,stroke:#64748B,color:#0F172A,stroke-width:1px;

    class C,E,G decision;
    class H,I allow;
    class X,Y,Z deny;
    class A,B,D,F process;
```

The diagram uses explicit node colors and dark text for legibility in both light and dark documentation themes. Validate rendering against the installed Mermaid version before publishing.

### :material-gavel: Enforcement requirements

1. **Explicit allowlisting:** Only approved read operations may be dispatched in strict read-only mode.
2. **Server-side denial:** Reject write requests before calling the external provider.
3. **Consistent authorization:** Apply the same policy to primary, alternate, legacy, and directly accessible routes.
4. **Least privilege:** Request only the OAuth scopes necessary for the approved functionality.
5. **Credential isolation:** Use the authenticated user's own connection; never silently fall back to another user's credentials.
6. **Confirmation independence:** A confirmation prompt must not override the read-only policy.
7. **Negative testing:** Prove that rejected operations do not reach the provider.
8. **Safe auditing:** Record useful outcomes without exposing tokens, secrets, or unnecessary message content.

!!! danger "Confirmation is not authorization"

    A model-generated confirmation flag, frontend state, or user-facing warning must never grant permission to perform a write operation that server-side policy prohibits.

## 5. Verification matrix

Use this checklist during security review and release qualification. Keep each item marked **Not verified** until the required evidence has been reviewed and recorded.

| Verification item | Required evidence | Status |
|---|---|---|
| Gmail write operations are blocked | Negative tests for every identified write-capable tool and route | Not verified |
| Google Drive mutations are blocked | Negative tests for file, folder, sharing, and permission changes | Not verified |
| Google Calendar mutations are blocked | API and chat-path tests for event creation and deletion | Not verified |
| Jira issue creation is blocked | Tests for all reachable issue-creation paths | Not verified |
| Slack message sending is blocked | Tests for chat dispatch and integration endpoints | Not verified |
| Teams message sending is blocked | Tests for chat dispatch and integration endpoints | Not verified |
| OAuth scopes meet least-privilege requirements | Reviewed scope configuration, consent behavior, and effective permissions | Not verified |
| User credentials remain isolated | Cross-user authorization and connection-selection tests | Not verified |
| Alternate and legacy routes enforce policy | Route-registration review and direct-request negative tests | Not verified |
| Rejected operations do not reach providers | Mock, integration, or controlled provider-side evidence | Not verified |
| Errors and audit events are safe | Tests for redaction and appropriate rejection responses | Not verified |
| Deployment matches the documented policy | Controlled end-to-end results from the target configuration | Not verified |

### :material-file-document-outline: Verification evidence template

For each check, record the following information in the project's issue tracker or release record:

| Field | What to record |
|---|---|
| Requirement ID | Stable identifier for the check |
| Integration and operation | Provider, tool, and route under test |
| Test reference | Test name, test run, or linked CI job |
| Expected result | Request denied; provider mutation not invoked |
| Actual result | Observed response and provider-call evidence |
| Environment | Configuration and deployment tested |
| Reviewer | Responsible engineer or security reviewer |
| Decision | Pass, fail, or blocked, with rationale |

### :material-file-lock-outline: Example negative-test contract

The following is a language-neutral test contract, not a claim that an existing project test already implements it.

```python
def test_read_only_policy_blocks_write_operation():
    # Arrange: configure strict read-only mode and an authenticated user.
    # Act: invoke a write-capable operation through its real dispatch path.
    # Assert:
    #   - the operation is rejected;
    #   - the external provider mutation is not called;
    #   - the rejection is safely recorded.
    ...
```

!!! tip "Test the boundary, not just the interface"

    Test both the ordinary chat dispatch path and direct integration API routes. A hidden button or unavailable tool in the frontend does not prove that the backend rejects a request.

## 6. Findings and follow-up actions

The following items are investigation areas identified by the source-review baseline. They are not claims that a vulnerability has been exploited.

- Write-capable tools and API operations are present in the inspected implementation.
- Confirmation metadata and tool-dispatch checks require review against the strict read-only requirement.
- Some integrations request scopes that include write capabilities.
- Alternate or legacy handler modules require a route-reachability review.
- Token fallback behavior and user-specific credential isolation require integration testing.
- Frontend readiness flags must not be treated as evidence of backend enforcement.
- Automated tests must cover successful reads and the rejection of every disallowed mutation.

### :material-format-list-numbered: Recommended remediation sequence

```mermaid
flowchart TD
    A["Inventory tools\n and\n routes"] --> B["Define\n read allowlist"]
    B --> C["Enforce\n server-side\n policy"]
    C --> D["Review\n OAuth scopes"]
    D --> E["Run negative\n and\n isolation tests"]
    E --> F{"Evidence passes?"}
    F -- "No" --> G["Track defects\n and\n remediate"]
    G --> C
    F -- "Yes" --> H["Security review\n and\n release approval"]

    classDef work fill:#E0E7FF,stroke:#4338CA,color:#1E1B4B,stroke-width:1.5px;
    classDef pass fill:#D1FAE5,stroke:#047857,color:#064E3B,stroke-width:1.5px;
    classDef fail fill:#FEE2E2,stroke:#B91C1C,color:#7F1D1D,stroke-width:1.5px;

    class A,B,C,D,E work;
    class F fail;
    class G fail;
    class H pass;
```

## 7. Release acceptance criteria

Strict read-only compliance should be approved only when all applicable criteria have documented evidence.

- [ ] The approved read-operation allowlist is explicit and reviewed.
- [ ] Every identified write-capable tool is unavailable or rejected under the approved policy.
- [ ] All reachable write-capable API routes enforce the policy independently of the frontend.
- [ ] OAuth permissions have been reviewed and minimized where supported.
- [ ] Cross-user credential and authorization tests pass.
- [ ] Alternate and legacy routes have been reviewed and tested.
- [ ] Negative tests confirm that rejected operations do not invoke provider mutations.
- [ ] Errors and audit records meet the project's secret-redaction requirements.
- [ ] End-to-end tests pass against the intended deployment configuration.
- [ ] A designated reviewer has approved the evidence and documented any accepted residual risks.

!!! success "Release decision rule"

    Approve strict read-only mode only after the required controls and test evidence have been reviewed. If any mandatory check is incomplete or fails, retain the unverified status and track the issue to resolution.

## 8. Maintenance and ownership

Update this matrix whenever any of the following changes:

- An integration tool, API route, or provider capability is added, removed, or modified.
- OAuth scopes, token handling, or consent configuration changes.
- Tool registration, dispatch, or authorization logic changes.
- Frontend integration readiness declarations change.
- A security test identifies a new bypass or regression.
- Deployment configuration changes the effective permissions or reachable routes.

During release review, reconcile this document with the current source code, registered routes, OAuth configuration, automated tests, and deployment evidence.

!!! note "Source of truth"

    Source code establishes what is implemented; configuration and runtime tests establish what is enabled and reachable; security tests establish whether the intended restrictions are enforced. These sources of evidence must be reviewed together.

This matrix is a documentation and review aid. It does not itself enforce read-only behavior and must not be presented as a security certification.

---

## :material-book-multiple-outline: 9. Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⇄</span>
    <strong class="wl-doc-card__title">Third-Party Integrations</strong>
    <p class="wl-doc-card__description">
      Provider-specific architecture, registered capabilities, OAuth configuration, and integration behavior.
    </p>
    <a class="wl-doc-card__link" href="../integrations/overview.md">
      Explore Integration Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">Read-Only Integration Security Policy</strong>
    <p class="wl-doc-card__description">
      Server-side enforcement requirements, operation allowlisting, credential isolation, and prohibited mutations.
    </p>
    <a class="wl-doc-card__link" href="../security/read-only-integration-policy.md">
      Review Read-Only Security Policy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▦</span>
    <strong class="wl-doc-card__title">Read-Only Integration Test Plan</strong>
    <p class="wl-doc-card__description">
      Test scenarios for read operations, write-operation denial, authorization boundaries, and provider-call verification.
    </p>
    <a class="wl-doc-card__link" href="../testing/read-only-integration-test-plan.md">
      Explore Integration Test Plan <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">API Endpoint Inventory</strong>
    <p class="wl-doc-card__description">
      Registered API routes, HTTP methods, service boundaries, and integration endpoint exposure.
    </p>
    <a class="wl-doc-card__link" href="../api/endpoints.md">
      Review API Endpoint Inventory <span aria-hidden="true">→</span>
    </a>
  </div>
</div>