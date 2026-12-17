# ActionMCP Tools Guide

## Start with the Generator

```bash
bin/rails generate action_mcp:tool AddNumbers --properties a:number:First:true b:number:Second:true
bin/rails generate action_mcp:tool GetUserInfo --read-only
bin/rails generate action_mcp:tool CreateOrder --destructive --description="Create an order"
bin/rails generate action_mcp:tool ShowDashboard --ui=ui://views/dashboard
```

## Generator Options

- `--properties name:type:description:required ...` - Properties to declare (space-separated)
- `--description="..."` - Tool description
- `--title="..."` - Human-readable title annotation
- `--read-only` - Annotates the tool as read-only
- `--destructive` - Annotates the tool as destructive
- `--idempotent` - Annotates the tool as idempotent
- `--open-world` - Annotates the tool as reaching external systems
- `--category=name` - Adds a `category` annotation
- `--ui=ui://views/name` - Links the tool to an MCP Apps view with `renders_ui`

## What the Generator Creates

`bin/rails generate action_mcp:tool CalculateSum` writes `app/mcp/tools/calculate_sum_tool.rb` (template: `lib/generators/action_mcp/tool/templates/tool.rb.erb`):

```ruby
class CalculateSumTool < ApplicationMCPTool
  tool_name "calculate-sum"
  description "Describe what this tool does"

  property :input, type: "string", description: "Input", required: true

  def perform
    render(text: "Processing ")
  rescue => e
    report_error("Error: #{e.message}")
  end
end
```

The generated file also carries commented examples for `renders_ui`, `additional_properties` and other render types. Rename `tool_name` if you prefer underscores.

## Three Complete Examples

### 1. Calculator Tool

```bash
bin/rails generate action_mcp:tool AddNumbers --properties a:number:First:true b:number:Second:true
```

```ruby
def perform
  render(text: "#{a} + #{b} = #{a + b}")
end
```

### 2. Database Reader Tool

```bash
bin/rails generate action_mcp:tool GetUserCount --read-only
```

```ruby
def perform
  render(text: "Total users: #{User.count}")
end
```

### 3. Weather API Tool

```bash
bin/rails generate action_mcp:tool GetWeather --properties city:string:City:true --read-only --open-world
```

`--open-world` marks it as calling an external API. Then:

```ruby
def perform
  weather = fetch_weather_for(city)
  render(text: "Weather in #{city}: #{weather[:temp]}°C, #{weather[:description]}")
rescue => e
  report_error("Could not fetch weather: #{e.message}")
end
```

## Base Classes and `abstract!`

The generator creates `ApplicationMCPTool` as your base class. If you create additional intermediate base classes (e.g., for shared behavior across a group of tools), mark them with `abstract!` so they don't appear in tool listings:

```ruby
class AdminBaseTool < ApplicationMCPTool
  abstract!

  # Shared behavior for all admin tools
  before_perform :require_admin!

  private

  def require_admin!
    return if current_user&.admin?

    report_error("Admin access required")
    throw :abort
  end
end

class ManageUsersTool < AdminBaseTool
  tool_name "manage_users"
  description "Manage user accounts"
  # This tool WILL appear in listings
end
```

Without `abstract!`, your base class would register as a tool and appear in `rails action_mcp:list_tools`. The same applies to `ApplicationMCPPrompt` and `ApplicationMCPResTemplate` — the install generator already handles this for the top-level base classes, but any intermediate base classes you create need `abstract!` explicitly.

## The Core Pattern

Every tool follows this pattern:

```ruby
class YourToolNameTool < ApplicationMCPTool
  tool_name "your_tool_name"        # Required: unique identifier
  description "What this tool does"  # Required: explain the purpose

  # Define inputs (properties become method names!)
  property :user_id, type: "string", description: "The user's ID", required: true
  property :limit, type: "number", description: "Max results", required: false

  def perform
    # Your logic here
    # Access properties as methods: user_id, limit

    # Return results using render
    render(text: "Your result here")
  end
end
```

## Property Types

- `"string"` - Text input
- `"number"` - Numeric input (cast to Float)
- `"integer"` - Integer input
- `"boolean"` - true/false
- `"object"` - Limited support; see Input Schema Limitations below

For lists, use `collection :name, type: "string"` (or `"number"`, `"integer"`), which emits a JSON Schema array.

## Schema Keywords

Extra keywords on `property` and `collection` become JSON Schema keywords and are enforced before `perform`. Write them in snake_case; they are emitted as JSON Schema (`max_items` → `maxItems`). On a `collection`, `min_items`, `max_items` and `unique_items` apply to the array, everything else to each item:

```ruby
property :port, type: "integer", minimum: 1, maximum: 65_535
collection :labels, type: "string", enum: %w[bug feature docs], min_items: 1, unique_items: true
```

### Dynamic Values

A keyword given as a proc is resolved on every `tools/list` and `tools/call`, with `session`, `session_data` and `current_user` in scope:

```ruby
property :operation, type: "string", required: true, enum: -> { current_user.allowed_operations }
```

If the proc raises, the tool is hidden for that request (reported to `Rails.error`); other tools are unaffected. Test your procs.

## Property Aliases

Use `alias_property` when a tool should accept more than one input name for the same value:

```ruby
class SendMessageTool < ApplicationMCPTool
  tool_name "send_message"
  description "Send a message in a thread"

  property :thread_id, type: "string", description: "Thread ID", required: true
  alias_property :root_id, :thread_id
  property :message, type: "string", description: "Message body", required: true

  def perform
    # root_id and thread_id read from the same underlying property
    render(text: "Sending to #{thread_id}")
  end
end
```

Both `thread_id` and `root_id` are accepted when the tool is called. The canonical property
stays in `inputSchema`, so `thread_id` remains the documented schema field while `root_id`
works as a compatibility alias.

## ⚠️ Input Schema Limitations

**Important:** The MCP specification currently only supports **flat, single-level** input schemas. While JSON Schema technically allows nested objects, the MCP spec intentionally keeps input parameters at one level.

### Why Flat Schemas?

1. **LLM Performance** - Language models work better with flat parameter lists
2. **Spec Compliance** - Prevents drift from official MCP specification
3. **SDK Compatibility** - Strict validation in newer SDKs will reject nested structures

### Complex Data Workaround

For complex configuration or nested data, use the **JSON string pattern**:

```ruby
class ConfigUpdateTool < ApplicationMCPTool
  tool_name "config_update"
  description "Update multiple configuration properties"

  # Use JSON string instead of nested object
  property :config_json, type: "string", description: "JSON string of configuration object"

  def perform
    # Parse the JSON string to get your complex object
    config = JSON.parse(config_json)

    # Now you can work with nested data
    config.each do |key, value|
      update_config(key, value)
    end

    render(text: "Updated #{config.keys.length} configuration properties")
  end
end
```

**Example tool call:**
```json
{
  "config_json": "{\"database_host\": \"localhost\", \"cache_ttl\": 3600, \"debug_mode\": true}"
}
```

### Spec Compliance Notes

- **Use `"number"` not `"float"`** - `"float"` is not valid JSON Schema
- **Test with MCP Inspector** - Frontier models may "fix" invalid schemas, but strict SDKs will reject them
- **Avoid `type: "object"`** for input properties unless you're implementing experimental features

## Additional Properties (Dynamic Inputs)

Tools can accept extra parameters beyond those explicitly defined using `additional_properties`:

```ruby
class FlexibleApiTool < ApplicationMCPTool
  tool_name "flexible_api"
  description "API caller that accepts dynamic parameters"

  # Define core properties
  property :endpoint, type: "string", description: "API endpoint", required: true
  property :method, type: "string", description: "HTTP method", default: "GET"

  # Allow any additional properties
  additional_properties true

  def perform
    # Access defined properties normally
    url = endpoint
    http_method = method

    # Access additional properties through special method
    extra_params = additional_params

    render(text: "Calling #{url} with method #{http_method}")
    extra_params.each do |key, value|
      render(text: "Extra param #{key}: #{value}")
    end
  end
end
```

**Additional Properties Options:**

```ruby
# Allow any additional properties of any type
additional_properties true

# Explicitly disallow additional properties
additional_properties false

# Allow additional properties but restrict to strings
additional_properties({"type" => "string"})

# Allow additional properties with more complex schemas
additional_properties({
  "type" => "object",
  "properties" => {
    "timeout" => {"type" => "number"}
  }
})
```

**Use Cases for Additional Properties:**

1. **API Proxy Tools** - Forward arbitrary parameters to external APIs
2. **Configuration Tools** - Accept flexible configuration options
3. **Open World Tools** - Handle unpredictable input structures
4. **Dynamic Data Processing** - Work with varying data schemas

**Example Usage:**

```json
// Tool call with additional properties
{
  "endpoint": "/api/users",
  "method": "POST",
  "auth_token": "secret123",    // Additional property
  "timeout": 5000,             // Additional property
  "debug": true                // Additional property
}
```

## Output Schema (Structured Responses)

Tools can define structured output schemas to provide predictable, validated responses that LLMs can reliably parse and use:

```ruby
class WeatherTool < ApplicationMCPTool
  tool_name "weather"
  description "Get weather with structured output"

  property :location, type: "string", required: true

  # Define the structure of your tool's output
  output_schema do
    boolean :success, required: true
    string :message

    object :current do
      number :temperature, required: true
      string :condition, required: true
      number :humidity, minimum: 0, maximum: 100
    end

    array :forecast do
      object do
        string :date, format: "date", required: true
        number :high, required: true
        number :low, required: true
      end
    end
  end

  def perform
    # Return structured data that matches your schema
    render structured: {
      success: true,
      message: "Weather retrieved for #{location}",
      current: { temperature: 22.5, condition: "Sunny", humidity: 65 },
      forecast: [
        { date: "2025-01-01", high: 25, low: 18 }
      ]
    }
  end
end
```

### Output Schema DSL Methods

- `string :name` - Text property
- `number :price` - Numeric property
- `boolean :active` - True/false property
- `object :data do...end` - Nested object with properties
- `array :items do...end` - Array with item schema
- `additional_properties true` - Allow extra properties

### Schema Constraints

- `required: true` - Property must be present
- `minimum: 0, maximum: 100` - Numeric bounds
- `format: "date"` - String format (date, date-time, uri, email)
- `enum: ["option1", "option2"]` - Allowed values
- `default: "value"` - Default value

### Real Examples

**Complex nested schema:** See `test/dummy/app/mcp/tools/weather_tool.rb`
- Shows nested objects, arrays, timestamps
- Demonstrates optional vs required fields
- Includes metadata and forecast arrays

**Configuration schema:** See `test/dummy/app/mcp/tools/config_update_tool.rb`
- Shows flat and nested object patterns
- Array of simple string warnings
- Success/message response pattern

### When to Use Output Schemas

✅ **Use output schemas when:**
- LLMs need to parse your data programmatically
- Building multi-step workflows with tool chaining
- Providing structured data (JSON, database records)
- Creating consistent API-like responses

❌ **Skip output schemas for:**
- Simple text responses or status messages
- Creative content generation
- Progress updates during execution
- Human-readable summaries

**Key benefit:** LLMs can reliably extract specific data from your tool's response instead of parsing free-form text.

### Schema-Data Alignment (MCP Compliance)

Per MCP specification, servers **MUST** provide structured results that conform to the declared `output_schema`. Your data structure must exactly match your schema declaration.

**Named objects in arrays create wrappers:**

```ruby
output_schema do
  array :items do
    object :entry do        # Named object = items have "entry" wrapper
      property :name, type: "string"
      property :value, type: "number"
    end
  end
end

def perform
  # Data MUST include the "entry" wrapper to match schema
  render structured: {
    items: [
      { entry: { name: "foo", value: 42 } }
    ]
  }
end
```

**Validation:** when a tool declares `output_schema`, `render structured:` validates the data against it (with `json_schemer`, a gem dependency) and raises `ActionMCP::StructuredContentValidationError` on a mismatch.

### Input vs Output Schema Differences

**Important distinction:**

| Feature | Input Schema | Output Schema |
|---------|--------------|---------------|
| **Nesting Level** | Flat only (single level) | Unlimited nesting depth |
| **Object Types** | Discouraged/Limited | Fully supported |
| **Spec Status** | Strictly defined | More flexible |
| **Why Different?** | LLMs handle flat params better | LLMs need structured data parsing |

**Input schemas** must be flat because:
- LLMs process simple parameter lists more reliably
- Prevents infinite nesting complexity (HomeAssistant configs going 10 levels deep)
- Maintains MCP specification compliance

**Output schemas** can be deeply nested because:
- LLMs need to parse complex returned data structures
- Response parsing is different from parameter understanding
- Tools often return rich, structured data (APIs, databases, etc.)

## Render Options

You can call `render` multiple times; every rendered item is returned together in the tool result:

```ruby
def perform
  render(text: "Starting process...")

  # Do some work
  result = process_data

  render(text: "Processing complete!")
  render(text: "Result: #{result}")

  # You can also render:
  render(image: base64_image_data, mime_type: "image/png")
  render(audio: base64_audio_data, mime_type: "audio/mpeg")

  # For errors, use the helper method:
  report_error("Something went wrong")
end
```

## Adding Validation

Use standard Rails validations:

```ruby
class CreateUserTool < ApplicationMCPTool
  property :email, type: "string", description: "User email", required: true
  property :age, type: "number", description: "User age", required: true

  # Rails validations work!
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :age, numericality: { greater_than: 0, less_than: 150 }

  def perform
    # Validation runs automatically before perform
    User.create!(email: email, age: age)
    render(text: "User created successfully")
  end
end
```

## Consent Management for Sensitive Tools

Some tools perform sensitive operations and require explicit user consent:

```ruby
class DeleteUserTool < ApplicationMCPTool
  tool_name "delete_user"
  description "Delete a user account"

  # Require explicit consent before execution
  requires_consent!

  property :user_id, type: "string", description: "User ID to delete", required: true

  def perform
    # This code only runs after user grants consent
    user = User.find(user_id)
    user.destroy!
    render(text: "User #{user.name} has been deleted")
  end
end
```

**When to use consent:**
- File system operations
- Database modifications
- External API calls that change data
- Any destructive operations

**Consent flow:**
- **Stateful session:** a call without consent answers JSON-RPC error `-32002`. Consent is session-scoped and lasts until revoked:

  ```ruby
  session.consent_granted_for?("delete_user")
  session.grant_consent("delete_user")
  session.revoke_consent("delete_user")
  ```

- **Stateless request:** consent is asked as the tool's first input request ("Allow the tool 'delete_user' to run?"). Declining returns a tool error result.

## Asking the User for Input

`request_input!` asks the client a question through form-mode elicitation and returns the answer, an indifferent-access hash with `action` (`"accept"`, `"decline"`, `"cancel"`) and `content`. An accepted answer that does not match `requested_schema` ends the call as a tool error. Declare `asks_for_input!` on tools that call it, so an edge serving the tool can refuse a client that cannot answer before the tool runs.

```ruby
class PlanTripTool < ApplicationMCPTool
  asks_for_input!

  def perform
    destination = request_input!(
      prompt: "Where to?",
      requested_schema: { type: "object", properties: { city: { type: "string" } }, required: [ "city" ] }
    )
    return render(text: "Trip cancelled") unless destination[:action] == "accept"

    render(text: "Planning a trip to #{destination[:content][:city]}")
  end
end
```

`request_input!` needs a context that can pause:

- **Task (stateful):** the task moves to `input_required` and the server sends `elicitation/create`; the client's response resumes the task.
- **Stateless request:** the call answers `resultType: "input_required"` with the question and an encrypted `requestState`; the client retries the same request with `inputResponses` and the `requestState`.
- **Plain synchronous stateful call:** reports a tool error.

Each resumed run starts `perform` over and replays earlier answers in call order, so code before a `request_input!` call must be deterministic and safe to repeat. Do side effects after the last question. Working examples: `test/dummy/app/mcp/tools/plan_trip_tool.rb`, `book_flight_tool.rb`.

## Testing Your Tool

### 1. Check that it is registered

```bash
bin/rails action_mcp:list_tools
```

### 2. Exercise it with MCP Inspector

```bash
bin/mcp
npx @modelcontextprotocol/inspector --url http://localhost:62770
```

Test with the Inspector or a strict SDK as well as with an LLM client: frontier models paper over broken schemas and missing fields, and SDK validation keeps getting stricter. (`"float"` and `"array_float"` types worked until the JavaScript SDK started enforcing JSON Schema types.)

### 3. Write a test

```ruby
# test/mcp/tools/add_numbers_tool_test.rb
require "test_helper"
require "action_mcp/test_helper"

class AddNumbersToolTest < ActiveSupport::TestCase
  include ActionMCP::TestHelper

  test "adds" do
    assert_mcp_tool_findable("add-numbers")
    result = execute_mcp_tool("add-numbers", a: 1, b: 2)
    assert_mcp_tool_output([ { type: "text", text: "1.0 + 2.0 = 3.0" } ], result)
  end
end
```

`execute_mcp_tool` calls the tool directly, without a session, Gateway or consent check. Test consent, input requests and tasks with integration tests against the endpoint (see `test/integration` in this repository).

## Quick Checklist

- Generated with `bin/rails generate action_mcp:tool ToolName`?
- Inherits from `ApplicationMCPTool`?
- Unique `tool_name` and a clear `description`?
- Properties match what `perform` uses?
- Results returned with `render` (or `render structured:`)?
- Listed by `bin/rails action_mcp:list_tools`?

## Error Handling and Clear Messages

Report failures the LLM should see with `report_error`, which returns a tool error result:

```ruby
class FileReaderTool < ApplicationMCPTool
  property :file_path, type: "string", required: true

  def perform
    return report_error("File not found: #{file_path}") unless File.exist?(file_path)

    render(text: File.read(file_path))
  rescue => e
    report_error("Could not read file: #{e.message}")
  end
end
```

**Error types:**
- **Validation errors** - from property schemas and Rails validations, before `perform`
- **Consent required** - JSON-RPC `-32002` on a stateful session
- **Tool errors** - `report_error("Clear message for LLM")`
- **Unhandled exceptions** - reported to `Rails.error`, answered as an internal error

## Common Issues

**Tool not listed?**
- It inherits from `ApplicationMCPTool` and lives under `app/mcp/`
- It is in the active profile (`bin/rails action_mcp:show_profile[primary]`)
- In stateless requests, `task_required!` tools are hidden
- Restart the server

**"undefined method" errors?**
- Property names become methods: `property :user_id` → `user_id` in `perform`

**Validation errors?**
- Required properties must be provided; the error lists what failed

**Session not found?**
- The `Mcp-Session-Id` is unknown or terminated, or lives in another process under the `:volatile` store

## Advanced Features

### Multiple Output Types

```ruby
def perform
  render(text: "Report ready")
  render(image: chart_png_base64, mime_type: "image/png")
  render(audio: speech_mp3_base64, mime_type: "audio/mpeg")
  render(resource: "file://output.json", mime_type: "application/json", text: results.to_json)
  render_resource_link(uri: "reports://42.json", name: "Report 42", mime_type: "application/json")
end
```

### Authentication Context

```ruby
def perform
  render(text: "Hello, #{current_user&.name || 'anonymous'}!")
  render(text: "Tenant: #{session_data['tenant_id']}")
end
```

`current_user` comes from the Gateway; `session_data` is whatever `ApplicationGateway#configure_session` stored. See [GATEWAY.md](GATEWAY.md).

### Profile-Based Tool Exposure

List tools by name under a profile in `config/mcp.yml`:

```yaml
shared:
  profiles:
    admin:
      tools: [manage_users, delete_user]
```

## Performance Tips

1. Use database indexes for property lookups
2. Limit output size for large datasets
3. Run long operations as tasks (below)

## Tasks (Long-Running Operations)

On a stateful session, tools can run as MCP Tasks: the call returns a task at once and the tool runs in `ActionMCP::ToolExecutionJob` (Active Job, queue `mcp_tasks`).

```ruby
# config/application.rb
config.action_mcp.tasks_enabled = true
```

```ruby
class BatchIndexTool < ApplicationMCPTool
  task_required!   # or task_optional!; default is task_forbidden!
  collection :items, type: "string", required: true

  def perform
    items.each_with_index do |item, index|
      index_item(item)
      report_progress!(percent: ((index + 1) * 100.0 / items.size).round,
                       message: "Indexed #{index + 1} of #{items.size}")
    end
    render(text: "Indexed #{items.size} items")
  end
end
```

The client adds `"task": { "ttl": 120000 }` to the `tools/call` params, then uses `tasks/get` (status and progress), `tasks/result` (waits for a terminal state), `tasks/list` and `tasks/cancel`. `report_progress!` is a no-op outside task mode. A task in `input_required` is waiting for the answer to a `request_input!` question. Transient database errors are retried; other failures mark the task `failed`.

## Introspection API

### `schema_property_keys`

Returns an array of string keys for all accepted properties on a tool class, including aliases. Useful for logging, debugging, or building dynamic tool wrappers:

```ruby
CalculateSumTool.schema_property_keys
# => ["a", "b"]

FlexibleApiTool.schema_property_keys
# => ["endpoint", "method"]
```

This is a class method available on any `ActionMCP::Tool` subclass. The result is cached and automatically invalidated when properties change.

## Security Best Practices

1. **Validate all inputs** using Rails validations
2. **Use consent for sensitive operations**
3. **Never expose secrets** in tool outputs
4. **Implement proper authorization** in perform method
5. **Sanitize user inputs** before database queries
6. **Use parameterized queries** to prevent SQL injection

