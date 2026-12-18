# ActionMCP

**ActionMCP** adds Model Context Protocol (MCP) server capability to Ruby on Rails applications.

MCP is an open protocol that standardizes how applications provide context to large language models: an LLM can request information or actions from your application, and your app answers through a well-defined JSON-RPC interface.

ActionMCP gives you base classes for **Tools**, **Prompts** and **Resource Templates**, a Gateway for authentication, and a Rack endpoint that speaks the protocol. It is built for network deployments; STDIO transport is out of scope.

## Protocol Support

One endpoint serves two protocol eras, chosen per request:

| Era | Version | How a client uses it |
|-----|---------|----------------------|
| Stateless | `2026-07-28` | Every request carries `io.modelcontextprotocol/protocolVersion` and `clientCapabilities` in `params._meta`. No `initialize`, no session row. `server/discover` lists versions and capabilities. |
| Stateful | `2025-11-25` | `initialize` opens a session, later requests carry `Mcp-Session-Id`. This is the version `initialize` negotiates (`ActionMCP::DEFAULT_PROTOCOL_VERSION`). |

The versions live in `ActionMCP::STATELESS_VERSIONS`, `ActionMCP::STATEFUL_VERSIONS` and `ActionMCP::SERVED_VERSIONS` (`lib/action_mcp.rb`).

```mermaid
flowchart TD
  A[POST /] --> B{initialize?}
  B -- yes --> S[Stateful session 2025-11-25]
  B -- no --> C{"_meta protocolVersion present?"}
  C -- yes --> L[Stateless request 2026-07-28]
  C -- no --> D{"Mcp-Session-Id header?"}
  D -- yes --> S
  D -- no --> E{"MCP-Protocol-Version header is stateless?"}
  E -- yes --> L
  E -- no --> X[400: Mcp-Session-Id required]
```

Stateless requests serve tools, prompts, resources and completions; logging, tasks and subscriptions are stateful-only. Tools that ask for input use multi round-trip requests (`input_required` plus an encrypted `requestState`) when stateless, and task elicitation when stateful.

The built-in Streamable HTTP endpoint answers each POST with one `application/json` message and answers GET with HTTP 405, since it provides no SSE stream. Outbound server messages are stored on the session; pushing them to a client outside an active request needs another transport. [SolidMCP](https://github.com/seuros/solid_mcp) is a Rust MCP edge that runs your Rails app behind it for that (SSE, elicitation and more).

See [The Hitchhiker's Guide to MCP](The_Hitchhikers_Guide_to_MCP.md) for protocol history and design decisions.

## Requirements

- **Ruby**: 4.0+
- **Rails**: 8.1.1+
- **Database**: PostgreSQL or SQLite3 (both in CI); any Active Record adapter should work

## Installation

```bash
bundle add actionmcp
bin/rails action_mcp:install:migrations
bin/rails generate action_mcp:install
bin/rails db:migrate
```

The install generator creates:

- `app/mcp/tools/application_mcp_tool.rb`, `app/mcp/prompts/application_mcp_prompt.rb`, `app/mcp/resource_templates/application_mcp_res_template.rb` (abstract base classes)
- `app/mcp/application_gateway.rb` (authentication)
- `config/mcp.yml` (configuration and profiles)
- `mcp/config.ru` (standalone Rack app)
- `bin/mcp` (server binstub, Falcon when available, Puma otherwise)

## Core Components

### ActionMCP::Prompt

Reusable prompt templates. Each prompt inherits from `ApplicationMCPPrompt`, declares arguments, and builds messages with `render`. See [PROMPTS.MD](PROMPTS.MD).

```ruby
class AnalyzeCodePrompt < ApplicationMCPPrompt
  prompt_name "analyze_code"
  description "Analyze code for potential improvements"

  argument :language, description: "Programming language", default: "Ruby"
  argument :code, description: "Code to analyze", required: true

  validates :language, inclusion: { in: %w[Ruby Python JavaScript] }

  def perform
    render(text: "Please analyze this #{language} code for improvements:")
    render(text: code)
    render(text: "Here are some things to focus on:", role: :assistant)
  end
end

AnalyzeCodePrompt.new(language: "Ruby", code: "def hello; end").call
```

### ActionMCP::Tool

Functions an LLM calls with arguments. Each tool inherits from `ApplicationMCPTool`, declares properties, and returns content with `render`. See [TOOLS.MD](TOOLS.MD).

```ruby
class CalculateSumTool < ApplicationMCPTool
  tool_name "calculate_sum"
  description "Calculate the sum of two numbers"

  property :a, type: "number", description: "The first number", required: true
  property :b, type: "number", description: "The second number", required: true

  def perform
    sum = a + b
    return report_error("Sum exceeds the limit") if sum > 1000

    render(text: "The sum is #{sum}")
  end
end

CalculateSumTool.new(a: 5, b: 10).call
```

#### Schema Keywords

Extra keyword arguments on `property` and `collection` become JSON Schema keywords, and arguments are validated against that schema before `perform` runs. Write them in snake_case (`min_length`, `multiple_of`); they are emitted with their JSON Schema names (`minLength`, `multipleOf`). On a `collection`, `min_items`, `max_items` and `unique_items` describe the array; every other keyword describes each item:

```ruby
property :priority, type: "string", enum: %w[low normal high]
property :retries, type: "integer", minimum: 0, maximum: 5
collection :labels, type: "string", enum: %w[bug feature docs], min_items: 1, unique_items: true
```

A keyword given as a proc is resolved each time the schema is built, both for `tools/list` and for argument validation. The proc runs with `session`, `session_data`, `current_user` and `current_gateway` in scope, so each client sees and is held to its own values:

```ruby
property :tool, type: "string", required: true, enum: -> { current_user.allowed_tools }
collection :labels, type: "string", enum: -> { current_user.project.labels.pluck(:name) }, max_items: -> { session_data["label_limit"] }
```

Tools without procs keep a cached validator. Outside a request (rake tasks), `session` and `current_user` are `nil`.

A proc that raises is reported to `Rails.error` as `ActionMCP::SchemaResolutionError`. That tool is left out of `tools/list` and answers `tools/call` like an unknown tool; every other tool is unaffected.

#### Consent

`requires_consent!` marks a tool as needing the user's approval before it runs:

- **Stateful:** a call without consent answers JSON-RPC error `-32002`. Consent is session-scoped: `session.grant_consent("read_file")`, `session.revoke_consent("read_file")`, `session.consent_granted_for?("read_file")`.
- **Stateless:** consent is asked as the tool's first input request; declining returns a tool error result.

#### Asking for Input

`request_input!` asks the client a question through form-mode elicitation and returns the answer (`action` and `content`). Declare `asks_for_input!` on tools that call it, so an edge serving the tool can turn away a client that cannot answer before the tool runs:

```ruby
class BookFlightTool < ApplicationMCPTool
  asks_for_input!

  def perform
    seat = request_input!(
      prompt: "Which seat?",
      requested_schema: { type: "object", properties: { seat: { type: "string" } }, required: [ "seat" ] }
    )
    return render(text: "Booking cancelled") unless seat[:action] == "accept"

    render(text: "Booked seat #{seat[:content][:seat]}")
  end
end
```

`request_input!` works in a task (stateful) or on a stateless request. Each resumed run starts `perform` over and replays earlier answers in order, so code before a `request_input!` call must be deterministic and safe to repeat. See `test/dummy/app/mcp/tools/plan_trip_tool.rb`.

#### Structured Output

`output_schema` advertises a JSON Schema for the tool's `structuredContent`; `render structured:` emits it and is validated against the schema (`ActionMCP::StructuredContentValidationError` on mismatch).

```ruby
class PriceQuoteTool < ApplicationMCPTool
  property :sku, type: "string", required: true

  output_schema do
    string :sku, required: true
    number :price_cents, required: true
    object :meta do
      string :currency, required: true, enum: %w[USD EUR GBP]
    end
  end

  def perform
    render structured: { sku: sku, price_cents: lookup_price_cents(sku), meta: { currency: "USD" } }
  end
end
```

#### Resource Links

`render_resource_link(uri:, name:, description:, mime_type:)` returns a `resource_link` content item instead of embedding the payload; clients fetch it with `resources/read`.

#### Tasks (stateful)

Long-running tools can run as MCP Tasks on a stateful session. Enable the capability, then mark tools with `task_required!` or `task_optional!`:

```ruby
# config/application.rb
config.action_mcp.tasks_enabled = true
```

```ruby
class BatchIndexTool < ApplicationMCPTool
  task_required!
  collection :items, type: "string", required: true

  def perform
    items.each_with_index do |item, idx|
      index_item(item)
      report_progress!(percent: ((idx + 1) * 100.0 / items.size).round, message: "Indexed #{idx + 1}/#{items.size}")
    end
    render(text: "Indexed #{items.size} items")
  end
end
```

A client opts in by adding `"task": { "ttl": 120000 }` to the `tools/call` params; the call creates a task row and runs the tool through `ActionMCP::ToolExecutionJob`. `tasks/get`, `tasks/result`, `tasks/list` and `tasks/cancel` are served. `tasks/result` waits until the task reaches `completed`, `failed` or `cancelled`, polling the database every `tasks_result_poll_interval` (default 0.25s). `tasks/list` always paginates (50 per page, or `pagination_page_size`). Stateless requests hide `task_required!` tools.

### ActionMCP::ResourceTemplate

URI templates for dynamic resources. Templates serve `resources/templates/list`, and `resources/list` when they implement `self.list`. See [RESOURCE_TEMPLATES.md](RESOURCE_TEMPLATES.md).

```ruby
class ProductResourceTemplate < ApplicationMCPResTemplate
  uri_template "store://products/{id}"
  description "Access product information by ID"
  mime_type "application/json"

  parameter :id, description: "Product identifier", required: true
  validates :id, format: { with: /\A\d+\z/ }

  def self.list(session: nil)
    Product.limit(50).map { |p| build_resource(uri: "store://products/#{p.id}", name: p.name) }
  end

  def resolve
    product = Product.find_by(id: id)
    return unless product

    ActionMCP::Content::Resource.new("store://products/#{id}", mime_type, text: product.to_json)
  end
end
```

`before_resolve`, `around_resolve` and `after_resolve` callbacks wrap `resolve`. Resource templates also serve MCP Apps UI views (`ui://`); see the MCP Apps section of [RESOURCE_TEMPLATES.md](RESOURCE_TEMPLATES.md).

## Documentation

- [TOOLS.MD](TOOLS.MD): tool generator, properties, schemas, consent, input requests, tasks, testing
- [PROMPTS.MD](PROMPTS.MD): prompt templates, arguments, callbacks
- [RESOURCE_TEMPLATES.md](RESOURCE_TEMPLATES.md): URI templates, `resources/list`, pagination, MCP Apps
- [GATEWAY.md](GATEWAY.md): authentication with `ApplicationGateway` and identifiers
- [The Hitchhiker's Guide to MCP](The_Hitchhikers_Guide_to_MCP.md): protocol versions, stateless and stateful eras
- `test/dummy/app/mcp`: working examples of every component and identifier

## Configuration

ActionMCP reads `config.action_mcp` (an `ActionMCP::Configuration`, also reachable through `ActionMCP.configure`) and `config/mcp.yml`.

```ruby
# config/application.rb
config.action_mcp.name = "Friendly MCP"   # defaults to Rails.application.name
config.action_mcp.version = "1.2.3"       # defaults to the rails_app_version gem's version, else "0.0.1"
config.action_mcp.base_path = "/"         # endpoint path
config.action_mcp.server_instructions = [ "Use this server to manage Tron system programs" ]
```

`config/mcp.yml` is loaded with `Rails.application.config_for(:mcp)` (use `shared:` plus per-environment sections). Keys read from it:

| Key | Purpose |
|-----|---------|
| `authentication` | Identifier `auth_method`s the Gateway may try, in order (empty: all registered identifiers) |
| `gateway_class` | Gateway class name (defaults to `ApplicationGateway` when defined) |
| `profile` | Active profile (default `primary`) |
| `profiles` | Profile definitions, merged over the built-in `primary` and `minimal` |
| `session_store_type`, `server_session_store_type` | `volatile`, `active_record` or `test` |
| `server_instructions` | String or list describing the server's purpose |
| `pagination_page_size` | Page size for list endpoints (unset: no pagination) |
| `tasks_result_poll_interval` | Seconds between `tasks/result` polls |
| `cache_ttl_ms`, `cache_scope` | Stateless cache hint on discover, lists and reads (default `0`, `"private"`) |
| `mcp_apps_enabled`, `mcp_apps_views_path` | MCP Apps extension |
| `allowed_origins` | Browser origins allowed to reach the endpoint |
| `verbose_logging` | Extra ActionMCP logging |

Set only on `config.action_mcp`: `tasks_enabled`, `tasks_list_enabled`, `tasks_cancel_enabled`, `request_state_ttl` (stateless `requestState` lifetime, default 10 minutes), `allowed_identity_keys`, `logging_enabled`, `logging_level`, `list_changed`, `resources_subscribe` (the last four are normally set per profile). `bin/rails action_mcp:info` prints the live configuration.

### Pagination

`tools/list`, `prompts/list`, `resources/list` and `resources/templates/list` return everything in one response unless `pagination_page_size` is set; then they return an opaque `nextCursor` when more items remain. Enable it only for clients that follow cursors.

### Custom JSON-RPC Methods

Vendor methods (`vendor/method`) can be served next to the MCP core methods. The MCP namespaces (`tools/`, `prompts/`, `resources/`, `notifications/`, ...) are reserved. The handler receives the request params and the session, and its return value becomes the JSON-RPC result:

```ruby
# config/initializers/action_mcp.rb
ActionMCP.configure do |config|
  config.register_method("acme/toolsets/list") do |params, session|
    { toolsets: Toolset.visible_to(ActionMCP::Current.user).as_json }
  end
end
```

Raise `JSON_RPC::JsonRpcError` to answer with a specific error code; any other exception is reported to `Rails.error` and answered with `internal_error`.

### Server Instructions

Server instructions tell the LLM what the server is for and when to use it. They are joined with newlines and returned in the `initialize` result (stateful) and `server/discover` (stateless).

## Session Storage

Stateful sessions live in a session store chosen by `session_store_type` (or `server_session_store_type`, which takes precedence):

- **`:volatile`**: in memory, lost on restart, single process only. Default outside production.
- **`:active_record`**: database-backed. Default in production. Needed when several processes serve the endpoint.
- **`:test`**: records operations for the `ActionMCP::TestHelper` session assertions. Configure it explicitly in the test environment to use them.

`ActionMCP::Server.session_store` returns the active store. Stateless requests use a throwaway `ActionMCP::Server::StatelessSession` and touch no store.

A request naming an unknown or terminated `Mcp-Session-Id` gets HTTP 404; the client starts a new session with `initialize`. `DELETE` with the session header terminates a session.

## Running the Server

ActionMCP runs as its own Rack application from `mcp/config.ru`, on its own port, outside your app's `routes.rb`. The endpoint lives at `config.action_mcp.base_path` (default `/`), with a health check at `<base_path>/up`.

```ruby
# mcp/config.ru (generated)
require_relative "../config/environment"
$stdout.sync = true
Rails.application.eager_load!
run ActionMCP.server
```

```bash
bin/mcp                                                       # Falcon if bundled, else Puma, on 62770
bin/mcp dev                                                   # server plus the MCP Apps view watcher
bundle exec falcon serve --bind http://0.0.0.0:62770 --config mcp/config.ru
bundle exec rails s -c mcp/config.ru -p 62770
```

### Middleware Conflicts

The MCP app inherits your application's middleware. If some of it interferes (Devise/Warden, Ahoy, Rack::Attack, Rack::Cors, anything expecting cookies or HTML), start from the minimal rackup in `test/dummy/mcp_vanilla.ru`, then add back the instrumentation and logging middleware you need.

### Production Deployment

Run the MCP app as a separate process from your main Rails server, on a TCP port (62770 by convention) or a Unix socket, behind a reverse proxy. Any Rack server works; Falcon suits concurrent workloads.

```bash
bundle exec falcon serve --bind unix:/tmp/mcps0.sock --config mcp/config.ru
bundle exec puma -b unix:///tmp/mcps0.sock mcp/config.ru
passenger start --rackup mcp/config.ru --socket /tmp/mcps0.sock
```

```nginx
location /mcp {
  proxy_pass http://unix:/tmp/mcps0.sock:;
  proxy_set_header Host $host;
  proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
}
```

When the proxy serves the endpoint under a path, set `config.action_mcp.base_path` to match (here `"/mcp"`). With Passenger inside Nginx, point `passenger_startup_file` at `mcp/config.ru` in a separate `passenger_app_group_name`.

#### SolidMCP

[SolidMCP](https://github.com/seuros/solid_mcp) replaces the Rack server with a Rust edge that starts and supervises your Rails app. The edge holds SSE streams, stateful sessions and tools waiting on `request_input!`, so Rails threads only run tool calls. It needs PostgreSQL, and Gateways that authenticate through Rack middleware (Warden, Devise JWT) are not supported behind it yet.

```ruby
# Gemfile
gem "solid_mcp"
```

```bash
bundle exec solid_mcp serve   # 127.0.0.1:62770, endpoint /mcp
```

Configuration lives in `SOLID_MCP_*` environment variables; see its README.

## Authentication with Gateway

`ApplicationGateway` authenticates every MCP HTTP request (stateful and stateless, including `initialize`, GET and DELETE). It tries its identifier classes in order; the first that resolves an identity wins. Failures answer HTTP 401 with a `WWW-Authenticate: Bearer` challenge and a JSON-RPC error body. When no gateway class is defined, requests are not authenticated. Full reference: [GATEWAY.md](GATEWAY.md).

```ruby
# app/mcp/application_gateway.rb
class ApplicationGateway < ActionMCP::Gateway
  identified_by ApiTokenIdentifier, ActionMCP::GatewayIdentifiers::WardenIdentifier

  def configure_session(session)
    session.session_data = { "user_id" => user.id, "tenant_id" => user.tenant_id }
  end
end

# app/mcp/api_token_identifier.rb
class ApiTokenIdentifier < ActionMCP::GatewayIdentifier
  identifier :user
  authenticates :api_token

  def resolve
    token = extract_bearer_token
    raise Unauthorized, "Missing token" unless token

    User.find_by(api_token: token) || raise(Unauthorized, "Invalid token")
  end
end
```

Built-in identifiers in `ActionMCP::GatewayIdentifiers`: `WardenIdentifier`, `DeviseIdentifier`, `ApiKeyIdentifier`, `RequestEnvIdentifier`, `NoneIdentifier` (anonymous). The generated `ApplicationGateway` registers all but `RequestEnvIdentifier` (trusted proxies only), `NoneIdentifier` works only in development and test, and the generated `config/mcp.yml` allows `none` in development and test, `api_key` elsewhere. Generate your own with `bin/rails generate action_mcp:identifier Name --auth-method=name`. Examples (JWT, bearer token, session, custom header) are in `test/dummy/app/mcp`.

Tools, prompts and templates read the caller through `current_user`, `current_gateway` and `session_data`. Identity names must be listed in `config.action_mcp.allowed_identity_keys` (default `user api_key jwt bearer token account session`).

### Per-Request `_meta`

Tools, prompts and resource templates read the `_meta` object of the current `tools/call`, `prompts/get` or `resources/read` request through `request_meta` (an indifferent-access hash, empty when the client sent none):

```ruby
class OrdersTemplate < ApplicationMCPResTemplate
  def resolve
    trace_id = request_meta["example.com/trace"]
    # ...
  end
end
```

The MCP specification does not authenticate `_meta`. Use it as a lookup hint, and authorize from the session.

### Stateless Requests from Other Transports

`ActionMCP::Server::StatelessRequest` serves one stateless request outside the built-in controller, for edges and custom transports. It authenticates through the Gateway with the request you pass:

```ruby
answer = ActionMCP::Server::StatelessRequest.new(payload, request: request).call
answer.status   # :ok, :bad_request, :unauthorized, ...
answer.body     # JSON-RPC response hash (nil for notifications)
answer.headers
```

Pass `mirrored_headers: false` when the edge has already checked the `MCP-Protocol-Version`, `Mcp-Method` and `Mcp-Name` headers.

## Generators

```bash
bin/rails generate action_mcp:install
bin/rails generate action_mcp:tool CalculateSum --properties a:number:First:true b:number:Second:true
bin/rails generate action_mcp:prompt AnalyzeCode
bin/rails generate action_mcp:resource_template Products [--ui]
bin/rails generate action_mcp:view Dashboard
bin/rails generate action_mcp:identifier ApiToken --auth-method=api_token
```

The tool generator also takes `--description`, `--read-only`, `--destructive`, `--category` and `--ui=ui://views/name`.

## Testing with TestHelper

```ruby
require "test_helper"
require "action_mcp/test_helper"

class CalculateSumToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  test "adds" do
    assert_mcp_tool_findable("calculate_sum")
    result = execute_mcp_tool("calculate_sum", a: 5, b: 10)
    assert_mcp_tool_output([ { type: "text", text: "The sum is 15.0" } ], result)
  end
end
```

- Tools: `assert_mcp_tool_findable(name)`, `execute_mcp_tool(name, args)`, `execute_mcp_tool_with_error(name, args)`, `assert_mcp_tool_output(expected_contents, response)`
- Prompts: `assert_mcp_prompt_findable(name)`, `execute_mcp_prompt(name, args)`, `assert_mcp_prompt_output(expected_messages, response)`
- Resource templates: `assert_mcp_resource_template_findable(name)`, `resolve_mcp_resource(uri)`, `resolve_mcp_resource_with_error(uri)`
- Errors: `assert_mcp_error_code(code, response)`
- With the `:test` session store: `assert_session_created`, `assert_session_loaded`, `assert_session_saved`, `assert_session_deleted` (and `_not_` variants), `assert_session_operation_count`, plus progress notification assertions

These helpers call components directly, without the Gateway or a session. For protocol-level tests, post JSON-RPC to the endpoint in an integration test.

## Inspecting Your MCP Server

```bash
bin/mcp
npx @modelcontextprotocol/inspector --url http://localhost:62770
```

## Development Commands

```bash
bin/rails action_mcp:list              # tools, prompts, resources, UI widgets, profiles
bin/rails action_mcp:list_tools
bin/rails action_mcp:list_prompts
bin/rails action_mcp:list_resources
bin/rails action_mcp:list_widgets
bin/rails action_mcp:list_profiles
bin/rails action_mcp:show_profile[profile_name]
bin/rails action_mcp:info              # live configuration
bin/rails action_mcp:stats             # session and database statistics
bin/rails action_mcp:apps:schema       # tool schemas as JSON, for @action-mcp/vite-plugin
```

### Linting

[Dictator](https://crates.io/crates/dictator) runs as a git pre-commit hook on staged changes (rules in `.dictate.toml`). Enable it once per clone:

```bash
git config core.hooksPath .githooks
```

## Error Handling and Troubleshooting

### Error Codes

| Code | Meaning |
|------|---------|
| `-32600` | Invalid request |
| `-32601` | Method not found |
| `-32602` | Invalid params (also resource not found on stateless requests) |
| `-32603` | Internal error |
| `-32002` | Consent required, or resource not found (stateful) |
| `-32020` | Header mismatch (stateless, HTTP 400) |
| `-32021` | Missing required client capability (stateless, HTTP 400) |
| `-32022` | Unsupported protocol version (stateless, HTTP 400) |

Authentication failures answer HTTP 401. Tool failures the LLM should see go through `report_error("message")`, which returns a tool error result rather than a protocol error.

### Common Issues

1. **Session not found (404)**: the session expired, was terminated, or lives in another process with the `:volatile` store
2. **Tool not listed**: check it inherits from `ApplicationMCPTool`, sits in `app/mcp`, and is in the active profile (`action_mcp:show_profile`)
3. **Every request is 401**: `ApplicationGateway` registers no identifier, none resolves (production defaults to `api_key`), or `authentication` in `config/mcp.yml` names no registered identifier's `auth_method`
4. **Middleware conflicts**: start from `test/dummy/mcp_vanilla.ru`

## Profiles

Profiles select which tools, prompts and resources a server exposes. The gem defines `primary` (everything) and `minimal` (nothing); `config/mcp.yml` adds or overrides profiles under the `profiles:` key:

```yaml
shared:
  profile: primary
  profiles:
    primary:
      tools: [all]
      prompts: [all]
      resources: [all]
      options:
        list_changed: false
        logging_enabled: true
        logging_level: info
        resources_subscribe: false

    api_only:
      tools: [calculator, weather]
      prompts: []
      resources: [user_profile]
      options:
        logging_level: warn
```

`tools`, `prompts` and `resources` take names or `all`. `options` sets `list_changed`, `logging_enabled`, `logging_level`, `resources_subscribe` and `mcp_apps_enabled` while the profile is active.

```ruby
ActionMCP.configuration.use_profile(:api_only)   # process-wide
ActionMCP.with_profile(:minimal) { ... }         # current thread, for the block
```

A stateful session records the tools, prompts and resources of the profile active when it was created. `action_mcp:list_profiles` and `action_mcp:show_profile[name]` flag configured names that do not exist.

## Production Considerations

### Security

- Authenticate through the Gateway and authorize inside tools and prompts
- Validate inputs with property definitions and Rails validations
- Use `requires_consent!` for sensitive operations
- ActionMCP validates the `Origin` header on every request. Loopback origins (`localhost`, `127.0.0.1`, `::1`) are allowed by default; other browser origins get HTTP 403 unless listed in `allowed_origins`. Clients that send no `Origin` are unaffected:

  ```ruby
  ActionMCP.configure do |config|
    config.allowed_origins = ["app.example.com", "api.example.com"]
  end
  ```

  Also set Rails `config.hosts` to restrict accepted `Host` headers; ActionMCP inserts `ActionDispatch::HostAuthorization` for the endpoint when it is set.

### Performance and Operations

- Use the `:active_record` session store when more than one process serves the endpoint
- Run task-mode tools on a real Active Job backend (queue `mcp_tasks`)
- Use profiles to limit exposed capabilities
- Monitor sessions with `action_mcp:stats`
- Terminate TLS at a reverse proxy and health-check `<base_path>/up`
