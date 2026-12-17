# ActionMCP Gateway Guide

The Gateway authenticates MCP callers and hands their identity to tools, prompts and resource templates. ActionMCP ships the Gateway, an identifier base class and a few ready-made identifiers; token formats, OAuth flows and user lookup belong to your application.

## What the Gateway Does

- Runs on every MCP HTTP request: `initialize`, every later stateful request, GET, DELETE, and every stateless (`2026-07-28`) request.
- Tries its identifier classes in order; the first one whose `resolve` returns an identity wins.
- Seeds `ActionMCP::Current` with the resolved identities for the request.
- Calls `configure_session(session)` so you can store context on the session.
- Answers HTTP 401 with `WWW-Authenticate: Bearer` and a JSON-RPC error body when every identifier fails; no tool code runs.

The gateway class is `ApplicationGateway` when it is defined, or the class named by `gateway_class` in `config/mcp.yml`. Without a gateway class, requests are not authenticated. A gateway with no identifiers rejects every request.

```mermaid
sequenceDiagram
  participant C as Client
  participant G as ApplicationGateway
  participant I as Identifiers
  participant T as Tool / Prompt / Template
  C->>G: MCP request
  G->>I: resolve, in order
  I-->>G: identity, or Unauthorized
  G-->>C: 401 when all fail
  G->>G: ActionMCP::Current + configure_session(session)
  G->>T: dispatch
  T-->>C: result
```

## Implementing `ApplicationGateway`

`action_mcp:install` generates `app/mcp/application_gateway.rb` with no identifiers registered. Register identifier classes with `identified_by` and optionally override the hooks:

```ruby
# app/mcp/application_gateway.rb
class ApplicationGateway < ActionMCP::Gateway
  identified_by JwtIdentifier, ActionMCP::GatewayIdentifiers::ApiKeyIdentifier

  def configure_session(session)
    session.session_data = { "user_id" => user.id, "company_id" => user.company_id }
  end
end
```

### Identifier Classes

An identifier inherits from `ActionMCP::GatewayIdentifier`, names the identity it provides (`identifier`), names its auth method (`authenticates`), and implements `resolve`, which returns the identity or raises `Unauthorized`:

```ruby
# app/mcp/jwt_identifier.rb (uses the jwt gem)
class JwtIdentifier < ActionMCP::GatewayIdentifier
  identifier :user
  authenticates :jwt

  def resolve
    token = extract_bearer_token
    raise Unauthorized, "Missing token" unless token

    payload = JWT.decode(token, Rails.application.secret_key_base, true, algorithm: "HS256").first
    User.find_by(id: payload["user_id"]) || raise(Unauthorized, "Unknown user")
  rescue JWT::DecodeError
    raise Unauthorized, "Invalid token"
  end
end
```

Helpers available in `resolve`: `extract_bearer_token`, `extract_basic_auth`, `extract_api_key`, `user_from_middleware` (`warden.user` / `devise.user`), `session` (Rack session), `env_value(*keys)`, `development_env?`.

Built-in identifiers in `ActionMCP::GatewayIdentifiers`:

| Class | `auth_method` | Reads |
|-------|---------------|-------|
| `WardenIdentifier` | `warden` | `request.env["warden"]` |
| `DeviseIdentifier` | `devise` | `request.env["devise.user"]` |
| `ApiKeyIdentifier` | `api_key` | `X-API-Key`, Bearer token or `api_key` param |
| `RequestEnvIdentifier` | `request_env` | headers set by an upstream proxy (`X-User-ID`, ...) |
| `NoneIdentifier` | `none` | nothing; resolves an anonymous user |

The generated `ApplicationGateway` registers all but `RequestEnvIdentifier`, which is added only behind a trusted proxy; `NoneIdentifier` refuses every request outside development and test; the generated `config/mcp.yml` sets `authentication: ["none"]` for development and test and `["api_key"]` everywhere else.

Generate a new one with `bin/rails generate action_mcp:identifier ApiToken --auth-method=api_token` (writes `app/mcp/identifiers/api_token_identifier.rb`). More examples (JWT, bearer token, Rack session, custom header, open access) are in `test/dummy/app/mcp`.

### Choosing Identifiers per Environment

`authentication` in `config/mcp.yml` lists the `auth_method`s the gateway may try. Identifiers whose `auth_method` is not listed are skipped; an empty or missing list allows every registered identifier except `none`, which applies only when listed.

```yaml
development:
  authentication: ["jwt", "none"]
production:
  authentication: ["jwt"]
```

### Identity Names

Each identifier's `identifier` name becomes a reader on the gateway (`gateway.user`) and, when `ActionMCP::Current` has a matching attribute, is copied there. Names must be listed in `config.action_mcp.allowed_identity_keys` (default `user api_key jwt bearer token account session`); extend the list for custom names.

## Accessing Identity

Tools, prompts and resource templates have `current_user`, `current_gateway` and `session_data`:

```ruby
class MyTool < ApplicationMCPTool
  def perform
    render text: "Hi #{current_user.name}"
  end
end
```

## Persisting Context on Sessions

`ActionMCP::Current` resets after every request. To keep auth context for later requests, audit trails or background jobs, set it on the session in `configure_session`:

```ruby
class ApplicationGateway < ActionMCP::Gateway
  identified_by ActionMCP::GatewayIdentifiers::WardenIdentifier

  def configure_session(session)
    session.session_data = { "user_id" => user.id, "tenant_id" => user.tenant_id, "roles" => user.roles.pluck(:name) }
    session.save!
  end
end
```

Tools read it with `session_data["user_id"]`. The hook runs on every authenticated request, so keep it idempotent. On a stateless request the session lives for that request only.

| | `ActionMCP::Current` | `session.session_data` |
|---|---|---|
| **Scope** | Current request | Session (one request when stateless) |
| **Access** | `current_user`, `current_gateway` | `session_data["key"]` |
| **Use for** | Authorization checks, rendering | Audit trails, cross-request context |
| **Set by** | Gateway, automatically | `configure_session` |

Task-mode tools carry `ActionMCP::Current.user` and `session_data` into `ToolExecutionJob` when Active Job can serialize them.

A stateless `requestState` (multi round-trip input) is bound to every identity the gateway resolved, so a retry by another caller is rejected. Identities with a stable form (a record, an id, a string) keep retries working.

## Authentication Patterns

- **Bearer tokens / JWT:** `extract_bearer_token`, verify, resolve the user. OAuth 2.1 authorization servers, token issuance and metadata endpoints are your application's concern; the gateway only verifies what arrives.
- **API keys:** look up a key table; throttle invalid attempts.
- **Warden/Devise:** `WardenIdentifier` or `DeviseIdentifier`, with the middleware in the MCP app's stack.
- **Session cookies:** MCP clients are rarely browsers; prefer tokens.

## Authorization vs Authentication

The gateway authenticates and attaches identity. Authorization stays in tools, prompts and templates, where the operation is known (e.g. `authorize! current_user, :action`).

## Profile Switching

`apply_profile_from_authentication(identities)` runs after identities are assigned and does nothing by default. `ActionMCP::Gateway` provides no profile helper, so an override selects the profile itself; `test/dummy/app/mcp/jwt_profile_gateway.rb` shows the hook's shape. A stateful session keeps the tools, prompts and resources of the profile active when it was created.

## Error Handling

- Raise `Unauthorized` from identifiers, or `ActionMCP::UnauthorizedError` from gateway hooks; the message is returned to the client, so keep it user-safe.
- Any other exception in the gateway is reported to `Rails.error` and answered as 401 "Authentication system error".

## Testing Checklist

- Missing credentials: 401.
- Invalid credentials: 401.
- Valid credentials: `ActionMCP::Current.user` set.
- Multi-tenant: the right tenant is bound.
- `configure_session` stores the expected `session_data`.

## Production Hardening

- Keep `resolve` fast (database lookups are fine; remote HTTP calls add latency to every request).
- Prefer short-lived tokens; rotate signing keys.
- Log auth failures at warn level without secrets.
- Limit `configure_session` to setting session data.
