---
title: API Request and Response Schemas
description: Source-derived reference for WhiteLotusAI gateway request models, response models, validation rules, and open API contract findings.
---

# :material-code-json: API Request and Response Schemas

This reference documents the request and response models defined in the WhiteLotusAI REST API gateway. It covers authentication, profile management, sessions, chat, and retrieval-augmented generation (RAG), including field constraints, defaults, and outstanding contract-verification work.

!!! info "Documentation status"
    This page is a **source-derived schema reference**. Model definitions establish expected data shapes, but they do not prove that every endpoint returns the declared response model or that every contract has been verified at runtime.

## :material-eye-outline: At a glance

<div class="grid cards" markdown>

-   :material-shape-outline: **Request models**

    ---

    Field types, required values, defaults, and validation constraints for incoming requests.

-   :material-text-box-check-outline: **Response models**

    ---

    Documented response structures for authentication, sessions, chat, and RAG.
</div>
<div class="grid cards" markdown>
-   :material-shield-check-outline: **Validation behaviour**

    ---

    Shared model configuration, password validation, and file-ingestion constraints.

-   :material-clipboard-check-outline: **Contract verification**

    ---

    Open findings covering route differences, response bodies, enum values, and runtime validation.

</div>

## 1. Scope and source layout

The primary gateway schema definitions are located in `rest_api/package/app/schemas/`.

| Schema module | Responsibility |
|---|---|
| `common.py` | Shared model configuration and base response schemas |
| `user.py` | Registration, login, tokens, user profiles, and password changes |
| `session.py` | Session metadata, messages, and conversation history |
| `chat.py` | Chat request and response models |
| `rag.py` | Document ingestion, search, search results, and document metadata |
| `__init__.py` | Schema package exports; verify the current source for the exported models |

This page does not claim to cover every request and response model in the integrations package or internal services.

### :material-graph: Schema interaction overview

The following diagram illustrates the relationship between client requests, gateway validation, and service handling. It is a conceptual view, not proof that every endpoint follows an identical execution path.

```mermaid
flowchart TD
    CLIENT["Client request"]
    GATEWAY["REST API\n gateway"]
    VALIDATE["Request\n schema\n validation"]
    HANDLER["Route handler"]
    SERVICE["Downstream\n service"]
    RESPONSE["Response\n serialization"]
    ERROR["Validation\n or\n handler error"]

    CLIENT --> GATEWAY
    GATEWAY --> VALIDATE
    VALIDATE -->|Valid input| HANDLER
    VALIDATE -->|Invalid input| ERROR
    HANDLER --> SERVICE
    SERVICE --> RESPONSE

    classDef client fill:#E8F0FE,stroke:#5277B8,color:#172B4D
    classDef gateway fill:#EDE7F6,stroke:#8064A2,color:#35234A
    classDef validation fill:#DDF4EA,stroke:#38866A,color:#153D30
    classDef service fill:#FFF0D8,stroke:#B98132,color:#56390E
    classDef error fill:#FCE8E6,stroke:#C65D54,color:#632B26

    class CLIENT client
    class GATEWAY gateway
    class VALIDATE validation
    class HANDLER,SERVICE service
    class RESPONSE validation
    class ERROR error
```

## 2. Shared schema behaviour

**Source:** `rest_api/package/app/schemas/common.py`

The shared `BaseModel` configures the following behaviour:

| Behaviour | Description |
|---|---|
| String whitespace | Leading and trailing whitespace is stripped from string values. |
| Extra fields | Unrecognised fields are ignored. |
| Attribute-based construction | Models support construction from object attributes. |
| Datetime serialization | An ISO-formatted JSON encoder is configured for datetime values. |

These settings describe the shared model configuration. Confirm inheritance and any model-specific overrides before assuming that every schema behaves identically.

=== "**2.1 Base response schema**"

    Model: `BaseResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `message` | Optional string | No |
    | `errors` | Optional dictionary | No |
    | `special_code` | Optional integer | No |
    | `warning` | Optional string | No |

=== "**2.2 Validation error schema**"

    Model: `ValidationErrorResponseSchema`

    | Field | Type | Behaviour |
    |---|---|---|
    | `message` | String | Defaults to `"Validation error"` |
    | `errors` | Dictionary | Carries validation error details |

    !!! warning "Response consistency"
        The existence of a shared response schema does not establish that every route uses it. Inspect the route's exception handling, response declarations, and actual returned body before treating this as a universal error-response contract.

## 3. Authentication schemas

**Source:** `rest_api/package/app/schemas/user.py`

=== "**3.1 Registration request**"

    Model: `RegisterRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `email` | Email address | Must satisfy email validation. |
    | `display_name` | String | 2–100 characters. |
    | `password` | String | Must satisfy `PasswordField` validation. |

    The password validator requires at least eight characters, including all of the following:

    - At least one digit.
    - At least one uppercase letter.
    - At least one lowercase letter.
    - At least one special character from the configured allowed set.

    The configured special-character set should be checked in the current implementation rather than inferred from an example password.

=== "**3.2 Login request**"

    Model: `LoginRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `email` | Email address | Must satisfy email validation. |
    | `password` | String | 1–128 characters. |

=== "**3.3 Refresh and logout request**"

    Model: `RefreshRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `refresh_token` | String | No additional field-level length constraint is declared. |

    The inspected source uses this model for both refresh and logout handlers.

=== "**3.4 Token response**"

    Model: `TokenResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `access_token` | String | Yes |
    | `refresh_token` | String | Yes |
    | `token_type` | String | No; defaults to `bearer` |

=== "**3.5 User response**"

    Model: `UserResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `user_id` | String | Yes |
    | `email` | String | Yes |
    | `display_name` | String | Yes |
    | `role` | String | Yes |
    | `is_active` | Boolean | Yes |
    | `avatar_url` | Optional string | No |
    | `created_at` | Optional string | No |
    | `updated_at` | Optional string | No |

=== "**3.6 Login and registration responses**"

    Models: `LoginResponseSchema` and `RegisterResponseSchema`

    Both models contain:

    | Field | Type | Required |
    |---|---|---|
    | `access_token` | String | Required |
    | `refresh_token` | String | Yes |
    | `token_type` | String | No; defaults to `bearer` |
    | `user` | `UserResponseSchema` | Yes |

    The registration route declares HTTP status `201`. The login handler sets its response status from the downstream user-service response.

    !!! note "Verify the effective contract"
        Check the actual status codes and response bodies for successful and unsuccessful requests. A typed success model alone does not describe all possible responses.

## 4. Profile schemas

**Source:** `rest_api/package/app/schemas/user.py`

=== "**4.1 Profile update**"

    Model: `UpdateProfileRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `display_name` | Optional string | 2–100 characters when supplied. |
    | `avatar_url` | Optional string | Maximum 500 characters when supplied. |

    The handler uses `model_dump(exclude_unset=True)`. Consequently, omitted fields are not forwarded as explicit updates by that serialization step.

=== "**4.2 Password change**"

    Model: `ChangePasswordRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `current_password` | String | 1–128 characters. |
    | `new_password` | String | Must satisfy `PasswordField` validation. |

    The new password uses the shared password validation rules described in [Section 3](#3-authentication-schemas).

## 5. Session schemas

**Source:** `rest_api/package/app/schemas/session.py`

=== "**5.1 Session rename**"

    Model: `SessionRenameSchema`

    | Field | Type | Required |
    |---|---|---|
    | `title` | String | Yes |

    No field-level length constraint for `title` is declared in the inspected model.

=== "**5.2 Session response**"

    Model: `SessionResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `session_id` | String | Yes |
    | `title` | Optional string | No; defaults to `New chat` |
    | `created_at` | Optional datetime | No |
    | `updated_at` | Optional datetime | No |

=== "**5.3 Message schema**"

    Model: `MessageSchema`

    | Field | Type | Default or constraint |
    |---|---|---|
    | `role` | Literal string | `user` or `assistant` |
    | `type` | Literal string | `text`, `action`, or `document_selector`; defaults to `text` |
    | `content` | String | Defaults to an empty string. |
    | `data` | Dictionary | Defaults to an empty dictionary. |

=== "**5.4 History response**"

    Model: `HistoryResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `session_id` | String | Yes |
    | `messages` | List of `MessageSchema` | No; defaults to an empty list. |

## 6. Chat schemas

**Source:** `rest_api/package/app/schemas/chat.py`

=== "**6.1 Chat request**"

    Model: `ChatRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `session_id` | String | 1–64 characters. |
    | `message` | String | 1–4,000 characters. |
    | `display_message` | Optional string | Maximum 4,000 characters when supplied. |

    The request contains `session_id` and `message`. The optional `display_message` field can represent display text separately from the main message.

=== "**6.2 Chat response**"

    Model: `ChatResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `response` | String | Yes |
    | `session_id` | String | Yes |

    !!! warning "Streaming route requires verification"
        The schema documentation references `/api/chat/stream`, but the inspected gateway chat router is empty and streaming is handled separately through proxy routing. Confirm the effective public URL, event format, and response payload before treating `ChatResponseSchema` as the contract for the live streaming endpoint.

## 7. RAG schemas

**Source:** `rest_api/package/app/schemas/rag.py`

=== "**7.1 Text ingestion request**"

    Model: `IngestRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `text` | String | Minimum 10 characters. |
    | `source` | String | 1–255 characters. |

=== "**7.2 Search request**"

    Model: `SearchRequestSchema`

    | Field | Type | Constraints |
    |---|---|---|
    | `query` | String | 1–4,000 characters. |
    | `top_k` | Integer | 1–10; defaults to `3`. |

=== "**7.3 Search result**"

    Model: `SearchResultSchema`

    | Field | Type | Required |
    |---|---|---|
    | `chunk_id` | String | Yes |
    | `source` | String | Yes |
    | `content` | String | Yes |
    | `score` | Float | Yes |
    | `page_number` | Optional integer | No |
    | `doc_id` | Optional string | No |
    | `metadata` | Dictionary | No; defaults to an empty dictionary. |

=== "**7.4 Search response**"

    Model: `SearchResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `query` | String | Yes |
    | `results` | List of `SearchResultSchema` | No; defaults to an empty list. |

=== "**7.5 Document information**"

    Model: `DocumentInfoSchema`

    | Field | Type | Required |
    |---|---|---|
    | `doc_id` | String | Yes |
    | `source` | String | Yes |
    | `chunk_count` | Integer | Yes |
    | `status` | `DocumentStatus` enum | Yes |
    | `file_type` | Optional string | No |
    | `mime_type` | Optional string | No |
    | `file_size` | Optional integer | No |
    | `user_id` | Optional string | No |
    | `tenant_id` | Optional string | No |
    | `company_visible` | Boolean | No; defaults to `false`. |
    | `created_at` | Optional string | No |
    | `updated_at` | Optional string | No |

    The allowed `status` values are defined by the shared `DocumentStatus` enum. Consult the enum's current source for the exact values.

=== "**7.6 Ingestion response**"

    Model: `IngestResponseSchema`

    | Field | Type | Required |
    |---|---|---|
    | `doc_id` | String | Yes |
    | `source` | String | Yes |
    | `chunk_count` | Integer | Yes |
    | `status` | `DocumentStatus` enum | Yes |

    This model is documented for text and file ingestion responses. Error paths may return different response shapes.

## 8. File ingestion constraints

**Route source:** `rest_api/package/app/api/rag.py`

The file-ingestion handler:

- Accepts a multipart file upload.
- Accepts an optional `source` form field.
- Uses the original filename as the source label when no source is supplied.
- Validates that the source label is non-empty and no longer than 255 characters.
- Checks the filename extension against the `SUPPORTED_EXTENSIONS` set in `rest_api/package/app/document_extractor.py`.
- Applies a maximum upload size from `MAX_DOCUMENT_SIZE_MB`; the REST API settings default is `20` MB.
- Rejects legacy binary `.doc`, `.xls`, and `.ppt` files with a conversion-to-modern-format error.
- Attempts to extract text from the uploaded file.

The inspected source includes error responses for unsupported file types, oversized files, unreadable files, empty extracted text, and duplicate documents.

**Source-declared supported extensions:** `.pdf`, `.txt`, `.md`, `.csv`, `.tsv`, `.json`, `.xml`, `.html`, `.htm`, `.rtf`, `.eml`, `.docx`, `.xlsx`, `.pptx`, `.odt`, `.ods`, `.odp`, `.png`, `.jpg`, `.jpeg`, `.webp`, `.bmp`, `.tiff`, and `.tif`.

The default REST API upload limit is `20` MB (`MAX_DOCUMENT_SIZE_MB`); the environment can override it. The extractor also rejects archives with more than 3,000 members or more than 150 MiB of uncompressed archive content. These archive limits are source constants, not environment variables.

!!! warning "Deployment-specific upload limit"
    The `20` MB value is the source default, not proof of the value configured in a deployed environment. Check `MAX_DOCUMENT_SIZE_MB` in the target deployment before relying on the effective limit.

### :material-file-upload-outline: File-ingestion flow

```mermaid
flowchart TD
    UPLOAD["Multipart file\n upload"]
    SOURCE["Resolve\n source label"]
    EXT{"Extension\n supported?"}
    SIZE{"Within\n size limit?"}
    EXTRACT["Extract\n document text"]
    CONTENT{"Text\n extracted?"}
    DUPLICATE{"Duplicate\n document?"}
    ACCEPT["Continue\n ingestion"]
    REJECT["Return\n an error\n response"]

    UPLOAD --> SOURCE
    SOURCE --> EXT
    EXT -->|Yes| SIZE
    EXT -->|No| REJECT
    SIZE -->|Yes| EXTRACT
    SIZE -->|No| REJECT
    EXTRACT --> CONTENT
    CONTENT -->|Yes| DUPLICATE
    CONTENT -->|No| REJECT
    DUPLICATE -->|No| ACCEPT
    DUPLICATE -->|Yes| REJECT

    classDef input fill:#E8F0FE,stroke:#5277B8,color:#172B4D
    classDef check fill:#FFF0D8,stroke:#B98132,color:#56390E
    classDef success fill:#DDF4EA,stroke:#38866A,color:#153D30
    classDef failure fill:#FCE8E6,stroke:#C65D54,color:#632B26

    class UPLOAD,SOURCE input
    class EXT,SIZE,CONTENT,DUPLICATE check
    class ACCEPT success
    class REJECT failure
```

The diagram summarises the documented checks; verify the exact order and all failure paths against the current handler.

## 9. Example payloads

The following payloads are illustrative and contain no production credentials or private user data.

=== "Registration"

    ```json
    {
      "email": "user@example.com",
      "display_name": "Example User",
      "password": "<your_password>"
    }
    ```

=== "Login"

    ```json
    {
      "email": "user@example.com",
      "password": "<your_password>"
    }
    ```

=== "RAG ingestion"

    ```json
    {
      "text": "Example document content with sufficient length.",
      "source": "example-document.txt"
    }
    ```

=== "RAG search"

    ```json
    {
      "query": "What information is available in the example document?",
      "top_k": 3
    }
    ```

!!! danger "Credential handling"
    Never include real passwords, access tokens, refresh tokens, private user content, or production data in documentation examples. Use synthetic values and non-production test accounts.

## 10. Open schema and contract findings

The following items remain verification tasks. They should be closed only when supported by source inspection, generated schema output, or test evidence.

| ID | Finding | Required verification |
|---|---|---|
| `SCHEMA-01` | The schema inventory does not cover all integration endpoints. | Inspect integration request models and provider handlers. |
| `SCHEMA-02` | Some handlers return error dictionaries despite declaring typed success models. | Verify response bodies and status codes for success and failure paths. |
| `SCHEMA-03` | The chat schema's documented route differs from the streaming routing arrangement. | Confirm the public URL and actual streaming contract. |
| `SCHEMA-04` | The exact `DocumentStatus` values are not listed here. | Inspect the shared enum definition. |
| `SCHEMA-05` | Runtime validation and generated OpenAPI output have not been tested for every route. | Compare generated schemas with representative valid and invalid requests. |
| `SCHEMA-06` | Shared model configuration ignores extra fields. | Confirm that this behaviour is intended for every request model and document exceptions. |

!!! tip "Recommended verification order"
    1. Resolve the public route and streaming contract.
    2. Compare route response declarations with actual returned payloads.
    3. Document the exact enum values and file-upload limits.
    4. Generate OpenAPI output and exercise valid and invalid requests.
    5. Expand the inventory to cover integration endpoints.

These findings identify documentation and verification gaps. They do not imply that a particular runtime failure has been reproduced.

## 11. Source references

The following source files are the primary references for this page:

- `rest_api/package/app/schemas/common.py`
- `rest_api/package/app/schemas/user.py`
- `rest_api/package/app/schemas/session.py`
- `rest_api/package/app/schemas/chat.py`
- `rest_api/package/app/schemas/rag.py`
- `rest_api/package/app/schemas/__init__.py`
- `rest_api/package/app/api/auth.py`
- `rest_api/package/app/api/profile.py`
- `rest_api/package/app/api/session.py`
- `rest_api/package/app/api/rag.py`

---

## :material-book-multiple-outline: Related documentation

Explore the following resources for additional context on API architecture, endpoint definitions, authentication requirements, and response-handling standards.

<div class="wl-doc-cards">
  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⌘</span>
    <strong class="wl-doc-card__title">API Reference</strong>
    <p class="wl-doc-card__description">
      API architecture, gateway routing, service responsibilities, and API design conventions.
    </p>
    <a class="wl-doc-card__link" href="overview.md">
      Explore API Reference <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⇄</span>
    <strong class="wl-doc-card__title">API Endpoint Inventory</strong>
    <p class="wl-doc-card__description">
      HTTP methods, endpoint paths, service ownership, integration routes, and operational considerations.
    </p>
    <a class="wl-doc-card__link" href="endpoints.md">
      Explore Endpoint Inventory <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">🔐</span>
    <strong class="wl-doc-card__title">Authentication and Authorization</strong>
    <p class="wl-doc-card__description">
      JWT lifecycle, token validation, role-based access control, protected routes, and security requirements.
    </p>
    <a class="wl-doc-card__link" href="authentication.md">
      Explore Authentication and Authorization <span aria-hidden="true">→</span>
    </a>
  </div>

  <div class="wl-doc-card">
    <span class="wl-doc-card__icon" aria-hidden="true">⚠</span>
    <strong class="wl-doc-card__title">API Error Handling</strong>
    <p class="wl-doc-card__description">
      Validation failures, exception handling, HTTP status codes, provider errors, and consistent error responses.
    </p>
    <a class="wl-doc-card__link" href="errors.md">
      Explore API Error Handling <span aria-hidden="true">→</span>
    </a>
  </div>
</div>