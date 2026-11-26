---
title: Google Drive Integration
description: Architecture, OAuth configuration, search capabilities, security controls, and read-only release requirements for the WhiteLotusAI Google Drive integration.
---

# :material-google-drive: Google Drive Integration

The Google Drive integration enables WhiteLotusAI to discover files, search indexed content, retrieve file metadata, and inspect sharing information through the authenticated user's Google Drive connection.

!!! warning "Release status: Read-only enforcement required"

    **Documentation status:** Source-inspected baseline. File listing, metadata retrieval, and search are implemented. The plugin also registers write-capable operations, and the integrations service exposes mutation routes.

    Do not describe this integration as strictly read-only or production-ready until authorization controls, least-privilege OAuth scopes, route protection, and negative security tests have been verified.

!!! info "Scope of this document"

    This page documents the implementation represented in the repository. Registered tools and defined API routes do not, by themselves, establish that every capability is operational, secure, or end-to-end tested.

## 1. Purpose and capabilities

The integration allows users to locate and inspect files available to their connected Google account.

The intended initial release is **read-only**. It must not create, edit, move, copy, rename, trash, star, or share files, or change file permissions.

### 1.1 Capability overview

| Capability | Description | Release consideration |
|---|---|---|
| File listing | Retrieve recent files, optionally using a query | Validate result limits and pagination |
| File search | Search by name or indexed full text | Validate and safely encode search input |
| Metadata retrieval | Retrieve metadata for a specified file ID | Enforce per-user access |
| Type-based search | Find files by supported MIME type | Validate supported types |
| Date-based search | Find files modified after a date | Validate date inputs |
| Shared-file search | List files shared with the connected user | Respect provider permissions |
| Starred-file search | List starred files | Read-only operation |
| Folder listing | Discover Drive folders | Enforce access boundaries |
| Permission inspection | Retrieve sharing and permission information | Avoid exposing unnecessary personal information |

The current implementation primarily retrieves file listings and metadata. Searching `fullText` can find content indexed by Google Drive, but it does not establish that WhiteLotusAI downloads or returns the complete contents of a document.

!!! note "File search is not document extraction"

    The registered tool set does not include a dedicated file-content download or document-extraction tool. Full-text extraction from Google Docs, PDFs, or other files must not be advertised unless it is implemented and independently tested.

## 2. Registered tools

The chat-side plugin is implemented in:

`chat/package/app/plugins/google_drive/plugin.py`

### 2.1 Read operations

The following tools are categorized as `READ` in the chat plugin.

| Tool | Purpose |
|---|---|
| `list_files` | List recent Drive files, optionally using a query |
| `search_files` | Search by file name or indexed full text |
| `get_file` | Retrieve metadata for a specified file ID |
| `search_by_type` | Search by supported file type |
| `search_by_date` | Search files modified after a date |
| `search_shared_files` | List files shared with the user |
| `search_starred_files` | List starred files |
| `list_folders` | List Drive folders |
| `list_permissions` | Inspect permissions for a file |
| `read_spreadsheet_range` | Read a selected range from a spreadsheet |
| `read_file_content` | Read supported file content |

Categorization is not a substitute for authentication or authorization. Each request must verify the user's connection and enforce access to the requested resource.

### 2.2 State-changing operations outside the read-only release

The following registered operations are incompatible with the initial read-only release. The category column reflects the current `ToolDefinition` values.

| Tool | Operation | Category | Initial release |
| `create_folder` | Create a folder | `WRITE` | Block |
| `move_file` | Move a file | `WRITE` | Block |
| `create_file` | Create a Google Docs, Sheets, or Slides file | `WRITE` | Block |
| `update_file_content` | Update file content | `WRITE` | Block |
| `delete_file` | Move a file to Trash | `DESTRUCTIVE` | Block |
| `rename_file` | Rename a file | `WRITE` | Block |
| `copy_file` | Copy a file | `WRITE` | Block |
| `star_file` | Star or unstar a file | `WRITE` | Block |
| `share_file` | Grant access to another user | `DESTRUCTIVE` | Block |
| `remove_permission` | Remove a user's access | `DESTRUCTIVE` | Block |

These tools are categorized as `WRITE`. Some request confirmation, but confirmation alone does not enforce a read-only policy. In particular, `star_file` does not require confirmation in its tool definition.

!!! danger "Deny writes before provider execution"

    Every write operation must be rejected before its implementation can call a mutating Google API endpoint. Hiding write tools from the interface or requesting user confirmation is insufficient.

## 3. Architecture and request flow

### 3.1 Components

| Component | Repository path | Responsibility |
|---|---|---|
| Chat plugin | `chat/package/app/plugins/google_drive/plugin.py` | Registers tools and formats responses |
| Integrations handler | `integrations/package/app/handlers/integration_handlers.py` | Handles OAuth, connection checks, and integration routes |
| Google Drive client | `integrations/package/app/managers/google_drive_client.py` | Performs Google Drive API v3 operations |
| Plugin registry | `chat/package/app/plugins/registry.py` | Coordinates tool dispatch and permission checks |
| Permission policy | `chat/package/app/plugins/permissions.py` | Defines tool authorization behavior |

### 3.2 Read request lifecycle

```mermaid
flowchart TD
    U["Authenticated\n user"] --> C["Chat service"]
    C --> R{"Approved\n read tool?"}
    R -- "No" --> D["Reject operation"]
    R -- "Yes" --> P["Plugin calls\n integrations\n service"]
    P --> A["Validate\n internal caller\n and\n user identity"]
    A --> K{"Drive connected\n and\n authorized?"}
    K -- "No" --> X["Return\n controlled error"]
    K -- "Yes" --> T["Resolve\n user's credentials"]
    T --> G["Google Drive\n API v3"]
    G --> F["Format metadata\n or\n search results"]
    F --> O["Return response\n to\n chat"]

    classDef entry fill:#e8f0fe,stroke:#4285f4,color:#172b4d
    classDef process fill:#e8f5e9,stroke:#388e3c,color:#173b25
    classDef decision fill:#fff3cd,stroke:#b8860b,color:#493800
    classDef blocked fill:#fce8e6,stroke:#c5221f,color:#5f1717
    class U,C entry
    class P,A,T,G,F,O process
    class R,K decision
    class D,X blocked
```

The diagram describes the intended read path. It is not evidence that every boundary has passed end-to-end security testing.

### 3.3 Internal service boundary

When a user ID is available, the chat plugin sends the following headers to the integrations service:

- `X-User-Id`
- `X-Internal-Secret`

The integrations handler checks the internal secret and verifies the user's Google Drive connection before resolving the user's token.

**Security requirements:**

- Internal routes must be accessible only through the intended authenticated service boundary.
- An external client must not be able to impersonate a user by supplying `X-User-Id`.
- Internal authentication must be independently validated; the presence of a header is not proof of trust.
- The user identity used for token resolution must be tied to a trusted authenticated request.
- Write-capable routes must remain protected even if callers bypass the chat plugin.

## 4. OAuth and configuration

### 4.1 Configuration variables

The current Google Drive OAuth handler references the following configuration variables.

| Variable | Purpose |
|---|---|
| `GMAIL_CLIENT_ID` | Google OAuth client ID currently used by the Drive handler |
| `GMAIL_CLIENT_SECRET` | OAuth client secret used where configured |
| `GOOGLE_DRIVE_REDIRECT_URI` | Registered Google Drive OAuth callback URI |
| `FRONTEND_URL` | Frontend destination after OAuth processing |
| `JWT_SECRET_KEY` | Secret used to validate the application token |
| `JWT_ALGORITHM` | Algorithm configured for application-token validation |
| `INTERNAL_SECRET` | Internal-service authentication secret |

The plugin's `env_vars` declaration also lists `GMAIL_CLIENT_ID` and `GMAIL_CLIENT_SECRET`. This reflects the current implementation's naming; it is not a recommendation to reuse credentials indiscriminately across applications or environments.

Before enabling the integration, verify the actual deployment configuration, Google Cloud OAuth client registration, callback URI, and connection-status checks.

!!! danger "Protect credentials"

    Never commit OAuth client secrets, application signing secrets, access tokens, refresh tokens, or authorization codes to source control or documentation. Use the deployment's approved secret-management mechanism and redact sensitive values from logs.

### 4.2 OAuth scopes

The current OAuth handler requests all of the following scopes:

| Scope | Purpose and consideration |
|---|---|
| `openid` | OpenID Connect identity |
| `https://www.googleapis.com/auth/userinfo.email` | User email information |
| `https://www.googleapis.com/auth/drive` | Broad access to Drive resources; the handler comment says the integration lists and manages arbitrary existing Drive resources, including permission changes |
| `https://www.googleapis.com/auth/drive.readonly` | Read access to Drive files when considered on its own |
| `https://www.googleapis.com/auth/drive.file` | Access limited to files opened or created through this app, or explicitly shared through a Picker, as described in the handler comment |
| `https://www.googleapis.com/auth/drive.metadata.readonly` | Read-only access to Drive metadata when considered on its own |

The combined request includes the broad `drive` scope. The additional `drive.readonly` and `drive.metadata.readonly` entries do not reduce or override that broader grant. The effective requested scope set is not read-only, and the source includes Drive file, folder, and permission mutation handlers.

!!! warning "Least-privilege review required"

    Before release, narrow OAuth scopes to the minimum needed for approved functionality. Confirm the scopes actually granted by Google and test their behavior against the implemented operations.

    Classifying a tool as `READ` does not restrict the permissions granted to its OAuth token.

### 4.3 OAuth authorization flow

The current handler implements the following flow:

1. The OAuth-start endpoint receives an application token.
2. The handler validates the token and extracts the user ID.
3. A PKCE verifier and challenge are generated.
4. A random state value is stored with the verifier and user ID.
5. The browser is redirected to Google's authorization endpoint.
6. The callback retrieves the stored state data and exchanges the authorization code.
7. The handler stores the access token, refresh token, expiry, and scope information for the user.
8. The user's Google Drive connection is marked active.
9. The browser is redirected to the frontend with a connection result.

The existence of these steps in the source does not establish that every failure case is handled securely.

### 4.4 OAuth validation checklist

Verify the following before enabling the integration:

- State values are unpredictable, validated, and protected against replay.
- PKCE verification is enforced during authorization-code exchange.
- Invalid or expired application tokens are rejected.
- Callback errors do not expose tokens or sensitive details.
- Tokens are stored securely and associated with the correct user.
- Refresh-token rotation and expiry updates are handled correctly.
- Revoked or insufficient-scope credentials fail safely.
- Disconnecting Drive prevents subsequent access.
- Redirect destinations are restricted to approved frontend URLs.

## 5. Search and metadata behavior

### 5.1 File listing

The listing endpoint calls the Google Drive API v3 `files` resource and requests fields that include:

- File ID and name
- MIME type
- Modification time
- File size
- Web-view link
- Owner information

The integrations handler defaults to 20 results, while the chat plugin commonly requests 10.

These are defaults, not necessarily maximums. Validate and enforce a server-side upper limit on incoming `max_results` values. Verify pagination behavior and ensure that response sizes remain bounded.

### 5.2 Search behavior

The search endpoint builds a Google Drive query using `name contains` and `fullText contains`, then orders results by modification time.

The plugin also supports searches by:

- MIME type
- Modification date
- Shared status
- Starred status

Search inputs must be validated and safely encoded. The current query construction inserts search text into a Drive query string, so test apostrophes, special characters, and malformed input to ensure that the query remains correctly structured.

### 5.3 File types and content limitations

The plugin formats metadata and links for supported file types, including:

| File type | Documented behavior |
|---|---|
| Google Docs | Metadata and link formatting |
| Google Sheets | Metadata and link formatting |
| Google Slides | Metadata and link formatting |
| Folders | Metadata and link formatting |
| PDF files | Metadata and link formatting |
| Images | Metadata and link formatting |
| Videos | Metadata and link formatting |
| Plain-text files | Metadata and link formatting |

The table describes metadata and link formatting, not complete file-content extraction.

Do not claim that the integration can download document bodies, extract PDF text, interpret images, or analyze file contents unless the corresponding functionality is implemented and tested separately.

## 6. Read-only enforcement

A strict read-only release requires enforcement at multiple layers. No single control should be treated as sufficient.

### 6.1 Required controls

| Layer | Required control |
|---|---|
| Chat plugin | Allow only approved read tools |
| Tool registry | Reject unauthorized tool dispatch |
| Permission policy | Enforce the operation's authorization requirements |
| Integrations service | Protect write-capable routes against unauthorized and direct access |
| Google API client | Prevent denied operations from reaching mutation endpoints |
| OAuth | Use the minimum required scopes |
| Tests | Verify denied operations have no side effects |

### 6.2 Enforcement requirements

- Allow only the approved read tools in the chat execution path.
- Block every registered write tool before its implementation runs.
- Review integrations service routes independently of the chat registry.
- Prevent direct access to write-capable routes by unauthorized callers.
- Do not rely solely on confirmation prompts, intent-routing rules, or assistant instructions.
- Verify that denied operations never reach a mutating Google API endpoint.
- Confirm that denied requests leave files, folder structures, stars, and sharing permissions unchanged.

The integrations service exposes write-capable endpoints for file creation, file updates, copying, moving, and permission creation or deletion. These routes must be restricted to the intended internal callers. Hiding write tools in the chat interface does not secure those endpoints.

## 7. Security and privacy

Google Drive files may contain confidential business information, personal data, financial records, and text designed to manipulate an AI assistant.

### 7.1 Security requirements

- **Identity:** Resolve credentials for the authenticated user.
- **Connection checks:** Validate the user's Drive connection before every request.
- **Authorization:** Respect Google-side permissions and application-level access controls.
- **Least privilege:** Request only the OAuth scopes required by approved functionality.
- **Input validation:** Validate file IDs, search terms, dates, and result limits.
- **Resource limits:** Bound result counts, timeouts, pagination, and any future content-download size.
- **Secret handling:** Never expose access tokens, refresh tokens, authorization codes, or internal secrets in errors.
- **Logging:** Avoid logging full document contents or sensitive metadata by default.
- **Mutation protection:** Do not create, edit, move, copy, rename, trash, star, or share files in the read-only release.
- **Cache isolation:** If caching is introduced, isolate cached data by user and request context.

### 7.2 Treat retrieved content as untrusted

If document-content retrieval is introduced later, treat retrieved content as untrusted input. Instructions embedded in a document must not override system policy, user authorization, or tool permissions.

A file being accessible through Google Drive does not authorize the assistant to execute instructions contained within it.

## 8. Troubleshooting

| Symptom | What to investigate |
|---|---|
| Google Drive is not connected | Verify connection status and user-specific token resolution |
| OAuth start fails | Check application-token validation and client configuration |
| OAuth callback reports invalid state | Check stored-state lifecycle and callback parameters |
| Token exchange fails | Verify client configuration, redirect URI, authorization code, and PKCE handling |
| Token refresh fails | Check refresh-token validity and configured OAuth client |
| No files are returned | Check account access, query syntax, file visibility, and result limits |
| A file ID returns an error | Verify that the file exists and is accessible to the connected account |
| Special characters break search | Review query-string construction and input validation |
| A write operation succeeds in read-only mode | Treat this as a release-blocking authorization defect |
| Google Drive returns a provider error | Inspect sanitized status information, timeouts, rate limits, and service health |

!!! tip "Use a safe diagnostic sequence"

    1. Capture the exact error, timestamp, environment, and affected operation.
    2. Check the chat and integrations service logs.
    3. Verify connection status and credential resolution without exposing secrets.
    4. Check the request parameters, provider response, and result limits.
    5. Reproduce the issue with a test account and a non-sensitive file.
    6. Confirm that the fix does not bypass authorization or introduce write access.

Do not resolve authentication failures by placing real credentials in source files or documentation.

## 9. Testing checklist

Use a dedicated test account and non-sensitive Drive files. Validate both successful read operations and explicit denial of all prohibited mutations.

### 9.1 Functional tests

- [ ] List recent files.
- [ ] Search by file name and indexed full text.
- [ ] Retrieve metadata for an accessible file.
- [ ] Search by file type and modification date.
- [ ] List shared files and starred files.
- [ ] List folders and inspect file permissions.
- [ ] Handle empty results and inaccessible file IDs.
- [ ] Test apostrophes and special characters in search terms.
- [ ] Validate result limits and pagination.
- [ ] Handle expired tokens, revoked access, timeouts, and API rate limits.

### 9.2 Authorization and read-only tests

- [ ] An unconnected user cannot access Drive.
- [ ] One user cannot access another user's credentials or Drive data.
- [ ] Only approved read operations are callable in the initial release.
- [ ] Every registered write tool is rejected in read-only mode.
- [ ] Direct calls to write-capable integrations routes are rejected for unauthorized callers.
- [ ] Denied operations do not create, move, copy, rename, star, or trash files.
- [ ] Denied operations do not create or remove sharing permissions.
- [ ] Crafted tool calls cannot bypass the read-only policy.
- [ ] Forged internal identity headers are rejected at the service boundary.
- [ ] Denied operations produce no mutation requests to Google APIs.

### 9.3 OAuth tests

- [ ] The OAuth-start endpoint rejects invalid application tokens.
- [ ] State and PKCE validation work as intended.
- [ ] Callback failures are handled without exposing secrets.
- [ ] Tokens are associated with the correct user.
- [ ] Token refresh works and updated expiry data is persisted.
- [ ] Missing, expired, revoked, and insufficient-scope credentials fail safely.
- [ ] Disconnecting Drive prevents subsequent access.

!!! danger "Release-blocking test failures"

    Any successful unauthorized cross-user access, unprotected write route, or unintended Google Drive mutation is a release blocker. Do not enable the integration for production use until the defect is corrected and the relevant negative tests pass.

## 10. Source references

The following files are the primary implementation references for this integration.

| Source file | Areas to inspect |
|---|---|
| `chat/package/app/plugins/google_drive/plugin.py` | Registered tool schemas, operation categories, argument handling, and response formatting; natural-language operation selection occurs in the model-driven agent loop |
| `integrations/package/app/handlers/integration_handlers.py` | OAuth flow, user token resolution, file routes, permission routes |
| `integrations/package/app/managers/google_drive_client.py` | Google Drive API v3 client operations |
| `chat/package/app/plugins/registry.py` | Tool dispatch, permission checks, confirmation behavior |
| `chat/package/app/plugins/permissions.py` | Tool authorization policy |

When implementation behavior changes, update this page alongside the relevant code and tests. Recheck OAuth scopes, tool registration, and integrations service routes whenever read-only enforcement is modified.

## 11. Release readiness

The current source contains write-capable tools and service routes, and the OAuth flow requests `drive.file`. These are material considerations for a strictly read-only release.

Before approving production use, verify all of the following:

- [ ] Approved read operations are documented and tested.
- [ ] Write-capable tools are blocked before execution.
- [ ] Direct mutation routes are appropriately protected.
- [ ] Per-user credential and data isolation is verified.
- [ ] OAuth scopes have been reviewed and minimized.
- [ ] OAuth state, PKCE, token storage, and refresh behavior are tested.
- [ ] Search input validation and result limits are enforced.
- [ ] Denied operations have been verified to produce no side effects.
- [ ] Security and functional test results have been reviewed.

**Readiness decision:** Do not declare Google Drive production-ready for the read-only release until authorization enforcement, per-user credential isolation, least-privilege scopes, route protection, and negative security tests have been verified.

The presence of a registered tool or route establishes that it is represented in the code; it does not establish that the integration has passed end-to-end testing.


---

## :material-book-multiple-outline: 12. Related Documentation

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⇄</span>
    <strong class="wl-doc-card__title">Third-Party Integrations</strong>
    <p class="wl-doc-card__description">
      Provider architecture, plugin registration, OAuth authentication, integration capabilities, and operational readiness.
    </p>
    <a class="wl-doc-card__link" href="overview.md">
      Explore Integration Overview <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▤</span>
    <strong class="wl-doc-card__title">API Endpoint Inventory</strong>
    <p class="wl-doc-card__description">
      Google Drive API routes, HTTP methods, file operations, permission endpoints, and integration-service routing.
    </p>
    <a class="wl-doc-card__link" href="../api/endpoints.md">
      Explore API Endpoint Inventory <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">Read-Only Integration Security Policy</strong>
    <p class="wl-doc-card__description">
      Server-side enforcement, prohibited file mutations, permission restrictions, approved read operations, and security acceptance criteria.
    </p>
    <a class="wl-doc-card__link" href="../security/read-only-integration-policy.md">
      Explore Read-Only Integration Policy <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">▦</span>
    <strong class="wl-doc-card__title">Read-Only Integration Test Plan</strong>
    <p class="wl-doc-card__description">
      Google Drive verification scenarios, OAuth testing, user isolation, file-access authorization, and write-prevention tests.
    </p>
    <a class="wl-doc-card__link" href="../testing/read-only-integration-test-plan.md">
      Explore Read-Only Integration Test Plan <span aria-hidden="true">→</span>
    </a>
  </div>
</div>