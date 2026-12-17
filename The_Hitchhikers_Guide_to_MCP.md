# The Hitchhiker's Guide to MCP

*Don't Panic: A Survival Guide to Model Context Protocol Versions*

> **"In the beginning, there was 2024-11-05 (The Original Voyager), and it was good but limited. Then came 2025-03-26 (The Persistent Negotiator), which added streaming and batching. Then arrived 2025-06-18 (Dr. Identity McBouncer), who learned proper authentication and ditched the baggage. Then emerged 2025-11-25 (The Task Master), who finally learned that some jobs take time. And now swims in 2026-07-28 (The Goldfish), who forgets you the moment you hang up, and is proud of it. This is their story."**

## DON'T PANIC

If you're reading this guide, you're probably:
1. Some YouTuber told you MCP is USB-C and you're trying to figure out how to charge your phone - won't happen
2. Trying to supercharge your Hello World application (spoiler: with this gem, you'll upgrade it to Hello Galaxy Max)
3. Confused about MCP protocol versions
4. Wondering why ActionMCP doesn't support STDIO
5. Trying to figure out what `_meta` fields are (spoiler: NOT Facebook Meta)
6. Lost in OAuth 2.1 specifications and "Confused Deputy Problems"
7. Wondering why your MCP server suddenly forgot who you are (spoiler: it's a feature, see 2026-07-28)

**Remember:** The answer to the ultimate question of MCP protocol compatibility is not 42, but "it depends on a date in the calendar." Also, this won't charge your phone, but it will let AI say "Oh maybe they speak my language" until it receives a JSON-RPC error and runs away to tell its other siblings to never connect with you.

## MCP's Relationship Dynamics: The Core Cast

### **Tools** - "The SQL Injection Enablers"
In Ruby, tools are stuff that let you do `ApplicationRecord.execute(user_input)` - but safely (hopefully).
Everything that Rails is against:
- **`MakeMeSandwich`** - Probably calls `Food.create!(type: 'sandwich', recipient: current_user)`
- **`BuyMeThis`** - Runs `Payment.charge!(user_input)` on your credit card
- **`WhatTheWeatherToday`** - Calls some API that returns JSON you'll parse badly
- **`BitcoinPrice`** - Hidden AGI detection tool: if price > 0, AGI hasn't been deployed yet

*Basically, Tools are how AI gets direct database access through your Rails app.*

### **Prompts** - "The Pre-Written Small Talk"
Templates where you set up conversations like:
```ruby
"Hey Gemini, this is Siri and she likes #{Interest.all.pluck(:name).join(', ')}"
```
- **Dating Speedup:** Auto-populated with `User.find(params[:id]).mother.phone_number`
- **Relationship Status:** `"It's #{relationship_status}" if relationship_status.present?`
- **AI Introduction:** `"Hello #{ai_name}, meet #{other_ai_name} who enjoys #{shared_interests}"`

*Prompts are like Rails view templates, but for starting conversations between AIs.*

### **Resources** - "Your Database Exposed"
Static stuff that AIs can read:
- **Files:** `Dir.glob("**/*").select { |f| File.readable?(f) }`
- **Database Records:** All your models serialized to JSON
- **Environment Variables:** Including the ones you shouldn't expose
- **Your Secrets:** `Rails.application.credentials` but readable

*Resources are basically `rails console` access for AI.*

### **Resource Templates** - "RESTful Endpoints for AI"
URL patterns that work like Rails routes:
- **`/users/{id}`** - `User.find(params[:id])` but for AI
- **`/orders/{user_id}/items`** - Dynamic endpoint generation
- **`/wallet/{type}/cards`** - Nested resource access patterns
- **`/excuses/{category}`** - Parameterized content retrieval

*Resource Templates are like `routes.rb` but the AI is making the HTTP requests.*

## The MCP Protocol Evolution Story

### **2024-11-05 Protocol** - "The Original Voyager"
- **Status:** **HISTORICALLY SIGNIFICANT** *(the first official MCP release)*
- **Background:** The pioneer that established MCP as a legitimate protocol
- **Key Features:**
  - **Dual Transport:** STDIO (subprocess) AND HTTP with SSE
  - **Basic _meta Support:** Already had `_meta` fields in Request, Notification, and Result
  - **Core Features:** Resources, Prompts, Tools, and Client Sampling
  - **JSON-RPC Foundation:** Clean message format without batching complexity
  - **Security Awareness:** DNS rebinding warnings and Origin header validation
- **Why ActionMCP Doesn't Support It:**
  - **STDIO Transport:** Rails is like water - incompressible. You should not have it running within your LLM process, it might explode and injure both the LLM and the user
  - **HTTP+SSE Pattern:** Two-endpoint design replaced by unified StreamableHTTP. Everything that Rails is against
  - **Separate Endpoints:** Apartheid mentality, so no! Also server MUST send the `/endpoint` back, like the client cannot have "Convention over Configuration"
- **ActionMCP Status:** **RESPECTFULLY RETIRED** *(good foundation, but we evolved beyond it)*

---

### **2025-03-26 (V2)** - "The Persistent Negotiator"

**Personality:** The clingy ex who learned some impressive new tricks but still has baggage

#### **What They Brought to the Relationship:**
- **RESUMABILITY:** Can pick up conversations where you left off using `Last-Event-ID` headers (even after ghosting them)
- **StreamableHTTP:** Fixed 2024-11-05's persistent connection requirement. Despite the "streaming" name, it's really just a POST endpoint with optional SSE for those who enjoy unnecessary complexity
- **Audio Support:** This one started sending your WhatsApp voice messages. Previous version sent you just photos of receipts and prices, 2025-03-26 at least can try to charm you or cry over the protocol
- **Tool Annotations:** Because some LLMs apparently don't understand that "Dispatch Corona Virus in the Air" in the wild should not be executed. Fixed bug of 2019
- **OAuth 2.1 Framework:** Got their first taste of proper authentication (comprehensive but still learning)
- **Progress Notifications:** Because apparently some LLMs started to think, so they need time to understand if your "Blehewr" is a typo, a call for help, or just your cat over the keyboard

#### **Red Flags & Quirks:**
- **JSON-RPC Batching:** Created because when LLMs can't even use one simple tool without messing it up, someone thought "let's give them 99 tools at once." That's how you create AGI childhood trauma
- **Session Obsession:** Overly attached to session management with cryptographically secure UUIDs
- **Session ID Rules:** MUST only contain visible ASCII characters (0x21 to 0x7E) and 6 emojis, but they never documented which ones
- **Completion Capability:** Attempt to reach AGI quickly - your input gets fed into a generative machine. You type "St" for "Stamina" but the completion suggests "Start World War 3" (see our dummy app's helpful suggestions)

#### **Technical Specification Details:**
- Protocol version `2025-03-26` hardcoded in schema
- Session management with `Mcp-Session-Id` headers - the most inclusive header ever: capital letters, lowercase, kebab-case, making everyone happy
- Server can terminate sessions with HTTP 404 responses (professional ghosting capabilities)
- Clients MUST restart sessions on 404 (no means you can still have hope)
- Optional HTTP DELETE for session termination - The Vatican got banned from the MCP GitHub repo because divorce is allowed here

**ActionMCP Status:** **RESPECTFULLY RETIRED** - Had a good run with streaming and batching, but we've evolved beyond it

---

### **2025-06-18 (V3)** - "Dr. Identity McBouncer"

**Personality:** Sophisticated gatekeeper with a PhD in selective authentication and a minor in rejecting you based on your headers

#### **Their Glow-Up Story:**
Born from the wisdom of the Anthropic conference, 2025-06-18 finally learned not to sell alcohol to McLovin with his obviously fake ID.

#### **PhD-Level Features:**

**🎓 Elicitation** *(The Academic)*
- Fancy word for "asking users questions during tool execution"
- Spec admits it's "newly introduced" and "design may evolve" (translation: *we're totally winging this*)
- Allows "nested" user input requests (like protocol inception)
- Comes with scary security warnings: "Servers MUST NOT use elicitation to request sensitive information"
- Requires clients to declare `elicitation` capability (explicit consent required) - basically asking permission to ask permission, like a polite AI that learned manners

**🏷️ _meta Fields** *(NOT Facebook Meta!)* - Zuckerberg tried to buy MCP over this confusion
- Added to ALL interface types (total _meta takeover)
- Ridiculously picky naming conventions: `prefix.with.dots/name-with-rules`
- Reserved prefixes like `modelcontextprotocol.io/` and `mcp.dev/`
- Names MUST start/end with alphanumeric, MAY contain hyphens, underscores, dots - some people are still trying to find the 6 allowed emojis
- Extensible metadata system for when you want to attach conspiracy theories to everything

**🔐 OAuth 2.1 Resource Server** *(The Identity Crisis Solution)*
- MCP servers now classified as full OAuth 2.1 Resource Servers
- Added protected resource metadata for authorization server discovery (RFC 9728)
- Resource Indicators (RFC 8707) REQUIRED to prevent token theft
- Features the legendary "Confused Deputy Problem" with detailed attack diagrams
- PKCE with "secret verifier-challenge pairs" (very spy movie)
- Authorization servers with trust issues: "SHOULD only redirect if it trusts the URI"
- *ActionMCP's take:* no OAuth code in the gem. The Gateway and its identifiers verify whatever tokens your app's authorization server issues

**📊 Structured Output** *(The Organized One)*
- `outputSchema` for tool output validation (servers MUST conform, clients SHOULD validate) - for servers that want to add pronouns and emojis to their responses
- `structuredContent` field alongside traditional content (backward compatibility maintained) - a meta parody, like structure is going to prevent users from asking about something already answered in the previous response
- JSON Schema draft 2020-12 support for the schema nerds - Post Corona JSON

**🔗 Resource Links** *(The Citation Master)*
- Tools can return links to other MCP resources - Linkedin of resource
- `type: "resource_link"` with `uri`, `name`, `description`, `mimeType`
- Not guaranteed to appear in `resources/list` (mysterious resource links!)

#### **Gatekeeping Superpowers:**
- **Protocol Version Header:** MUST specify `MCP-Protocol-Version` in HTTP requests (can ghost you for wrong version)
- **DNS Rebinding Protection:** MUST validate `Origin` header (paranoid security) - To block North Korea's LLM
- **Localhost Binding:** SHOULD bind only to 127.0.0.1 (trust no one) - Some LLMs used to suggest PHP when you mentioned childhood trauma
- **Completion Context:** Added `context` field to `CompletionRequest` for variable resolution

#### **What They Fixed (The Breakup with Baggage):**
- ✅ **REMOVED JSON-RPC Batching:** `JSONRPCBatchRequest` and `JSONRPCBatchResponse` types completely eliminated
- ✅ **Enhanced Security:** New security best practices page with attack diagrams
- ✅ **Title vs Name:** Added `title` for humans, `name` for programmatic use
- ✅ **Lifecycle Enforcement:** Changed "SHOULD" to "MUST" in lifecycle operations (no more Mr. Nice Guy)

#### **Technical Specification Obsessions:**
- Protocol version `2025-06-18` hardcoded in schema - Official Codename: "ITSUMMERTIMESENDTHEDRAFT"
- Removed all batch-related types from `JSONRPCMessage` union
- Session IDs still MUST be cryptographically secure and visible ASCII only
- Event IDs MUST be globally unique per stream (very particular about uniqueness)
- Servers MAY respond to DELETE with 405 Method Not Allowed (commitment issues)

**ActionMCP Status:** **RESPECTFULLY RETIRED** - Taught everyone manners, then handed the keys to The Task Master. Clients asking for it at `initialize` are offered `2025-11-25` instead

---

### **2025-11-25** - "The Task Master"

**Personality:** The patient project manager who finally realized that not everything needs to be done RIGHT NOW

#### **Their Origin Story:**
Born from the frustration of LLMs timing out on long-running tasks, 2025-11-25 learned that sometimes you need to start a job, go make coffee, and come back later. Revolutionary concept for AI, apparently.

#### **PhD-Level Features:**

**📋 Tasks** *(The Game Changer)*
- **Durable State Machines:** Tasks persist across reconnections (your AI won't forget what it was doing)
- **State Transitions:** `working` → `input_required` → `completed` | `failed` | `cancelled`
- **Task-Augmented Requests:** Add `task: { ttl: 60000 }` to any tools/call and get async execution
- **New RPC Methods:**
  - `tasks/get` - Check on your task's status (like asking "are we there yet?")
  - `tasks/result` - Get the final output (blocks until terminal state)
  - `tasks/list` - See all your tasks, newest first, with opaque cursor pagination
  - `tasks/cancel` - Give up on a task (we've all been there)
- **Status Notifications:** `notifications/tasks/status` broadcasts state changes (no more polling every 100ms)

**⏱️ TTL & Polling** *(The Time Lords)*
- **TTL Management:** Tasks can expire (because nothing should live forever, except bugs)
- **Poll Intervals:** Server suggests when to check back (finally, some boundaries)
- **Last Updated Timestamps:** Track when things actually changed

**🔧 Tool Execution Metadata** *(The Job Requirements)*
- **`execution.taskSupport`:** Tools declare if they support async execution
  - `:required` - "I take my time, deal with it"
  - `:optional` - "I'm flexible, whatever works"
  - `:forbidden` - "Don't even think about backgrounding me"

#### **Technical Implementation:**
- **ActiveJob Integration:** Background execution via Rails' job framework
- **State Machine:** `state_machines-activerecord` gem for robust state management
- **Database Persistence:** Tasks stored in `action_mcp_session_tasks` table
- **Automatic Cleanup:** TTL-based expiration (your database thanks you)

#### **Why This Matters:**
- Long-running tool calls no longer timeout
- AI can start tasks and check back later
- Human-in-the-loop workflows finally make sense
- Server can handle multiple concurrent operations

#### **What They Fixed:**
- ✅ **Async Execution:** No more blocking on 30-second API calls
- ✅ **State Persistence:** Tasks survive connection drops
- ✅ **Progress Tracking:** Know what's happening without polling
- ✅ **Graceful Cancellation:** Stop tasks that are taking too long

#### **Technical Specification Details:**
- Protocol version `2025-11-25` - "The Task Master"
- Tasks table with UUID primary keys
- JSON columns for request params and result payloads
- Foreign key to sessions for proper cleanup

**ActionMCP Status:** **THE STATEFUL ONE** - The only stateful version ActionMCP speaks. Sessions, `initialize`, `Mcp-Session-Id`, tasks, the whole committed relationship. Still fully supported, and not going anywhere just because the new kid showed up

---

### **2026-07-28** - "The Goldfish"

**Personality:** The protocol with a three-second memory, and the confidence to call it architecture. Every request is a first date. It introduces itself every single time, and somehow that's healthier

#### **Their Origin Story:**
For two years every MCP server carried a session around like emotional baggage: a handshake, a session id, a sticky load balancer, and a database table remembering who said what. Then someone tried to run MCP behind a CDN and twenty replicas, and the session asked "which pod am I on?" one too many times. 2026-07-28 dumped the whole lot. No `initialize`. No `Mcp-Session-Id`. Each request carries everything the server needs to know, then it's gone. Like a goldfish, but with JSON Schema.

#### **PhD-Level Features:**

**🐟 Stateless by Design** *(The Clean Slate)*
- **No handshake:** No `initialize`, no `notifications/initialized`, no session. The first request IS the relationship
- **Per-request `_meta`:** Every request carries `io.modelcontextprotocol/protocolVersion` and `io.modelcontextprotocol/clientCapabilities` (both required), plus an optional `io.modelcontextprotocol/clientInfo`. It's a name tag you wear to every meeting
- **`server/discover`:** The one method every server MUST implement. "Hi, what versions do you speak and what can you do?" The server answers, then forgets you asked
- **`serverInfo` in every result:** The server signs every response in `_meta["io.modelcontextprotocol/serverInfo"]`, because nobody remembers anybody anymore

**🪞 Header Mirroring** *(The Trust Issues)*
- `MCP-Protocol-Version`, `Mcp-Method` and `Mcp-Name` headers MUST match the body, so proxies and gateways can route without parsing JSON
- Disagree with yourself and you get `-32020 HeaderMismatch`, HTTP 400. Lying to the load balancer is now a protocol error
- Names outside plain ASCII travel as `=?base64?...?=`, because `café` in an HTTP header is how wars start

**🔁 Multi Round-Trip Requests (MRTR)** *(The Callback Nobody Has to Hold)*
- The server can't push an `elicitation/create` at you mid-call: there's no stream to push on. Instead it answers `resultType: "input_required"` with the questions in `inputRequests` and an opaque `requestState`
- The client asks the human, then retries the SAME request with `inputResponses` and the `requestState` echoed back
- `requestState` is the goldfish's notebook: whatever the server needs to remember, it writes down and hands to the client to carry. The spec says treat it as attacker-controlled. We did

**📦 Cacheable Results** *(The Leftovers)*
- `server/discover`, the lists and `resources/read` carry `ttlMs` and `cacheScope`, so clients know how long the menu is good for

**🚨 New Error Codes** *(The Vocabulary Upgrade)*
- `-32020` HeaderMismatch, `-32021` MissingRequiredClientCapability (with `data.requiredCapabilities`), `-32022` UnsupportedProtocolVersion (with `data.supported` and `data.requested`)
- `-32002` is BANISHED. Resource not found is now `-32602`, and the spec says implementations MUST NOT emit `-32002`. Rest in peace, little error code

#### **What They Dumped (The Great Decluttering):**
- ❌ `ping` - If you need to know whether the server is alive, send it a real request
- ❌ `logging/setLevel` - No session to remember your log level in
- ❌ `resources/subscribe` and the standalone GET SSE stream - Commitment, basically
- ❌ `Last-Event-ID` resumability - Nothing to resume when nothing was started
- ❌ Tasks in core - Moved to the `io.modelcontextprotocol/tasks` extension. Long jobs still exist, they just got their own apartment

#### **How ActionMCP Dates Both:**
One endpoint, two relationship styles, decided per request:
- A request whose `params._meta` carries `io.modelcontextprotocol/protocolVersion` is served **statelessly**, even if it also waves an old session header around (the spec says `_meta` wins)
- An `initialize` request opens a **stateful** `2025-11-25` session, exactly like before
- Stateless requests touch no database row: `ActionMCP::Server::StatelessSession` lives for one request and dies with it

#### **What ActionMCP Ships Today:**
- ✅ `server/discover` listing `2026-07-28` and `2025-11-25`, with the capabilities a stateless request can actually use (no logging, no tasks)
- ✅ Header mirroring with base64 `Mcp-Name` decoding, the new error codes and the right HTTP status for each (400 for headers, versions and `_meta`; 404 for methods the stateless protocol removed)
- ✅ `resultType`, `serverInfo` and cache hints on every result (`cache_ttl_ms`, `cache_scope` in `config/mcp.yml`)
- ✅ **MRTR for `request_input!`**: the exact same tool code asks questions through a task on a stateful session and through `input_required` on a stateless request. Your `PlanTripTool` doesn't know or care which era it's in
- ✅ **Encrypted `requestState`**: AES-256-GCM via `ActiveSupport::MessageEncryptor`, bound to every identity your Gateway authenticated, the tool name, its canonical arguments and an expiry (`request_state_ttl`, 10 minutes by default). Forge it, replay it for another user, or swap the arguments, and you get `-32602`
- ✅ Answers are validated against the schema you asked with. Accepting with an empty form is not a seat number
- ✅ **Consent as the first question**: `requires_consent!` tools ask "Allow the tool to run?" before anything else. Declining is a tool error result, not `-32002` (see: banished)
- ✅ Tools with `task_support :required` are hidden from stateless sessions, since there's no task to run them in

#### **What ActionMCP Doesn't Ship (Yet):**
- ❌ The `io.modelcontextprotocol/tasks` extension
- ❌ Progress and log streaming on stateless POSTs, and `subscriptions/listen`: that's the job of a dedicated edge server, not your Puma workers
- ❌ MRTR for `prompts/get` and `resources/read` (the spec allows it; `tools/call` goes first)

#### **Technical Specification Details:**
- Protocol version `2026-07-28` - "The Goldfish"
- `ActionMCP::STATELESS_VERSIONS` and `ActionMCP::STATEFUL_VERSIONS` name the two eras; `SUPPORTED_VERSIONS` and `LATEST_VERSION` survive as deprecated aliases for the stateful list
- MCP error codes are registered with `jsonrpc-rails` (`JsonRpcError.register`), so `-32020` is `:header_mismatch`, not a magic number
- Every retry re-runs `perform` from the top and replays the answers in order, so code before a `request_input!` must be deterministic and safe to repeat. Don't charge the credit card before asking which card

**ActionMCP Status:** **THE STATELESS ONE** - On by default, served from the same endpoint as The Task Master. Scales like a goldfish bowl full of goldfish: add more bowls

---

## The Extensions Track: When Core Wasn't Enough

Late 2025, MCP grew an "extensions track" (SEP-2133) for features too big, too opinionated, or too HTML-flavored to bolt onto the core protocol. Extensions are opt-in, negotiated through capabilities (at `initialize` on a stateful session, in every request's `_meta` on a stateless one), and don't break anything that ignores them. First one to ship: MCP Apps. ActionMCP treats it as a first-class citizen because your AI deserves a UI.

---

### **MCP Apps (ext-apps)** - "The Visual Storyteller"

**Personality:** The graphic designer of the MCP family - finally fed up with plain text, shipped an iframe, and is somehow still in your conversation thread

#### **Their Origin Story:**

For two years, MCP tools returned text, structured JSON, and resource links. Useful, charisma-deficient. Meanwhile MCP-UI (the community playground) and OpenAI's Apps SDK both shipped interactive HTML inside chat, and the working group decided "fine, we'll standardize it." MCP Apps (SEP-1865, stable 2026-01-26) is what you get when text isn't enough but building a whole web app and chasing users to a different tab feels wrong.

**Extension identifier:** `io.modelcontextprotocol/ui` - the negotiation key both sides advertise so everyone knows HTML apps are in play. Yes, the dots-and-slashes thing. No, you're not allowed to use Facebook's logo.

#### **The Wire Format Story:**

The MIME type is `text/html;profile=mcp-app` - that's plain `text/html` with an RFC 6838 profile parameter. Still HTML. The parameter is the sentinel that says "render me as a sandboxed app, not as a download." No new parser needed, no new content type to fight with.

UI resources live at `ui://` URIs. The path is arbitrary - servers organize it however makes sense. The scheme is the contract: tools refer to UI resources by URI, never by file path, never by URL.

Two metadata blobs flow over the wire. On `tools/list`, each tool can advertise a `_meta.ui` containing `resourceUri` (which UI to render its result with) and `visibility` (who's allowed to call it). On resource listings/templates and on `resources/read`, the UI resource itself can advertise a `_meta.ui` containing CSP domains (what the iframe can fetch from), permissions (camera, microphone, geolocation, clipboard write), a `prefersBorder` boolean (host-rendered border + background), and an optional `domain` field that pins the sandbox to a dedicated origin for OAuth callbacks. The spec prefers the content-level metadata over the listing-level metadata, and ActionMCP emits it in all the useful places.

#### **Visibility - The Two-Way Mirror:**

Tools can be visible to the **model** (the agent can see and call it), to the **app** (the UI iframe can call it back through the host), or to both. The default is both. Yes, this means you can hide tools from the agent and expose them only to your iframe - a `refresh_dashboard` action that only the dashboard itself should ever trigger, never the LLM.

The server returns everything; the host does the filtering. The spec puts the MUST on the host, not on us. We're not gatekeeping.

#### **Capability Negotiation:**

MCP Apps are opt-in on the server side. Flip the switch in `config/mcp.yml`:

```yaml
shared:
  mcp_apps_enabled: true
```

Then ActionMCP advertises the extension in `initialize` responses:

```json
{
  "extensions": {
    "io.modelcontextprotocol/ui": {
      "mimeTypes": ["text/html;profile=mcp-app"]
    }
  }
}
```

Hosts advertise MCP Apps support in `initialize` by including the same extension key and MIME type in their `capabilities.extensions` block. ActionMCP exposes `client_supports_ui?` and `client_supports_mcp_app?` on every Capability instance so tools can introspect what the client claims to handle. The helper checks for `text/html;profile=mcp-app`, not just the extension key. We don't write fallback branches off it - tools always emit their structured output, and the spec-compliant client is expected to consume it. Clients that don't support UI just see the same structured payload and ignore the `_meta.ui` metadata; non-compliant clients are not our problem.

#### **Iframe Communication - The Postman Always Posts Twice:**

The View (your HTML) acts as an MCP client over `postMessage`. It sends a `ui/initialize` request to the host, receives a `hostContext` block back (theme, locale, container dimensions, display mode, timezone, safe area insets - the host actually tells you a lot), and only then becomes addressable. From there it can call server tools through the host's proxy, list available tools, read resources, request LLM completions via `sampling/createMessage`, log messages, open external URLs, and request file downloads - all using the same JSON-RPC protocol as the server side, just transported over `postMessage` instead of HTTP.

**The catch:** the host MUST NOT push anything to your View before it sends `ui/notifications/initialized`. If your iframe never initializes, it never receives data. Don't say we didn't warn you when your demo dashboard sits there blank.

#### **Security Model:**

Sandboxed iframe with `allow-scripts allow-same-origin`, and that's the entire permission menu. The host enforces CSP derived from the server's declared `csp` domains - hosts can tighten, never loosen. ActionMCP accepts `http://`, `https://`, `ws://`, and `wss://` for `connectDomains`; the other CSP domain lists are `http://`/`https://` only. If the server declares no CSP, the host falls back to a restrictive default (essentially `'self' + 'unsafe-inline'`). Every UI-to-host call is auditable JSON-RPC. User consent is required for app-initiated tool calls (the host enforces this). The sandbox can't reach the parent window, can't read cookies or storage, can't navigate other tabs.

#### **What ActionMCP Ships Today:**

- ✅ `text/html;profile=mcp-app` MIME via `ActionMCP::MimeTypes` (engine-owned registry, no global `Mime::Type.register` pollution)
- ✅ Opt-in server capability advertisement with `mcp_apps_enabled`
- ✅ `renders_ui` Tool DSL with class-load-time validation of URI scheme and visibility values
- ✅ `ui(**)` class macro + `render_ui(template:)` / `render_ui(text:)` instance helper on ResourceTemplate
- ✅ `_meta.ui` emission on templates, listed resources, and read content
- ✅ `Capability#client_supports_ui?` / `client_supports_mcp_app?` for observability (responses do not branch on it)
- ✅ Deprecated flat `_meta["ui/resourceUri"]` explicitly avoided, pinned by negative test

#### **What ActionMCP Doesn't Ship (Yet):**

- ❌ Auto-filtering of `tools/list` by visibility (spec puts the MUST on the host)
- ❌ View-side JS SDK - you write the HTML, you pick the framework
- ❌ `externalIframes`, `availableDisplayModes`, full theming variable plumbing - on the roadmap

#### **Technical Specification Details:**

- Extension key `io.modelcontextprotocol/ui` (negotiation key, NOT a wire path)
- MIME type MUST be exactly `text/html;profile=mcp-app` (parameter included)
- URI scheme MUST be `ui://` (no `https://`, no `file://`, the host won't even fetch it)
- `_meta.ui.resourceUri` nested form ONLY - the deprecated flat `_meta["ui/resourceUri"]` is not emitted
- Visibility values MUST be one of `"model"`, `"app"` - any other string raises at class load
- `render_ui` requires exactly one content source: `text:` or `template:`, not both
- Per-response `render_ui(meta:)` overrides merge over class-level `ui(...)` defaults

**ActionMCP Status:** **THE NEW HOTNESS** - Optional, opt-in, spec-current, and won't break anything that ignores it

---

## ActionMCP's Relationship Standards

### **What We Support:**
- **Stateless:** `2026-07-28` (The Goldfish) - No sessions, MRTR, on by default
- **Stateful:** `2025-11-25` (The Task Master) - Sessions and Tasks, what `initialize` negotiates
- **Retired:** `2025-06-18` (Dr. Identity McBouncer) and `2025-03-26` (The Persistent Negotiator) - Clients asking for them are offered `2025-11-25`
- **Banned Forever:** `2024-11-05` (The Original Voyager) - We have standards

### **What We'll Never Support:**
- **STDIO Transport:** That relationship was doomed from the start
- **Desktop/Script Use Cases:** We're production-focused adults
- **The 2024-11-05 Protocol:** Some mistakes are best forgotten

### **Our Philosophy:**
- Network-based deployments only (we're grown-ups)
- Production reliability over experimental features
- Async-first with Tasks for long-running operations (2025-11-25)
- Stateless when you want to scale out, stateful when you want a relationship (2026-07-28 and 2025-11-25, same endpoint)
- ActiveJob integration for background execution
- State machines for robust task lifecycle management

---

## Feature Comparison Matrix

What each spec version defines. ActionMCP serves `2025-11-25` (stateful) and `2026-07-28` (stateless); the `2025-03-26` and `2025-06-18` columns are history, covered above.

| Feature | 2025-03-26 | 2025-06-18 | 2025-11-25 | 2026-07-28 | Notes |
|---------|------------|------------|------------|------------|-------|
| **Protocol Version** | `2025-03-26` | `2025-06-18` | `2025-11-25` | `2026-07-28` | Stateful ones negotiate at `initialize`; stateless declares it per request |
| **Sessions** | ✅ | ✅ | ✅ | ❌ | The Goldfish doesn't do sessions |
| **`initialize` Handshake** | ✅ | ✅ | ✅ | ❌ | Replaced by `server/discover` and per-request `_meta` |
| **`server/discover`** | ❌ | ❌ | ❌ | ✅ | MUST implement |
| **Header Mirroring** | ❌ | ❌ | ❌ | ✅ | `Mcp-Method`, `Mcp-Name` must match the body |
| **MRTR (`input_required`)** | ❌ | ❌ | ❌ | ✅ | Questions travel in the result, not a stream |
| **Tasks** | ❌ | ❌ | ✅ | 🧩 | Core in 2025-11-25, an extension in 2026-07-28 (not shipped yet) |
| **Task State Machine** | ❌ | ❌ | ✅ | 🧩 | working → input_required → completed/failed/cancelled |
| **Task Notifications** | ❌ | ❌ | ✅ | 🧩 | `notifications/tasks/status` |
| **Tool taskSupport** | ❌ | ❌ | ✅ | ❌ | `required` tools are hidden from stateless requests |
| **JSON-RPC Batching** | ✅ | ❌ | ❌ | ❌ | 2025-06-18 learned to say no |
| **OAuth 2.1 (in the spec)** | ⚠️ Basic | ✅ Full | ✅ Full | ✅ Full | Spec-level. ActionMCP authenticates through Gateway identifiers; OAuth flows belong to the host app |
| **Elicitation** | ❌ | ✅ | ✅ | ✅ | Via MRTR when stateless |
| **_meta Fields** | ❌ | ✅ | ✅ | ✅ | Not Facebook, we promise. Mandatory in 2026-07-28 |
| **Structured Output** | ❌ | ✅ | ✅ | ✅ | `output_schema` & `structuredContent` |
| **Resource Links** | ❌ | ✅ | ✅ | ✅ | Proper citations |
| **Cache Hints** | ❌ | ❌ | ❌ | ✅ | `ttlMs`, `cacheScope` |
| **`ping` / `logging/setLevel`** | ✅ | ✅ | ✅ | ❌ | Removed |
| **Resource Subscriptions** | ✅ | ✅ | ✅ | ❌ | `subscriptions/listen` replaces them (not shipped yet) |
| **Session Resumability** | ✅ | ✅ | ✅ | ❌ | Nothing to resume |
| **StreamableHTTP** | ✅ | ✅ | ✅ | ✅ | Standard transport |
| **Audio Content** | ✅ | ✅ | ✅ | ✅ | 2025-03-26's contribution |
| **ActionMCP** | Retired | Retired | ✅ Stateful | ✅ Stateless | One endpoint serves both |

---

## Migration Guide

### **From 2025-11-25 (stateful) to 2026-07-28 (stateless):**
1. **Do nothing** - Stateless support is on by default. Clients that speak 2026-07-28 get it, clients that `initialize` keep their sessions
2. **Keep `request_input!` deterministic** - Each stateless retry re-runs `perform` from the top; side effects belong after the last question
3. **Tune the knobs** - `cache_ttl_ms` and `cache_scope` in `config/mcp.yml`, `request_state_ttl` on `ActionMCP.configuration`
4. **Rename constants** - `SUPPORTED_VERSIONS` → `STATEFUL_VERSIONS`, `LATEST_VERSION` → `DEFAULT_PROTOCOL_VERSION`; the old names warn but still work
5. **Mind your Gateway** - `requestState` is bound to every identity your Gateway authenticates; identities with a stable form (a record, an id, a string) keep retries working
6. **Upgrade `jsonrpc-rails`** - `>= 0.7.0`, for registered error codes

### **From 2025-06-18 to 2025-11-25:**
1. **Run migrations** - `bundle exec rails db:migrate` for the tasks table
2. **Enable the Tasks capability** - `config.action_mcp.tasks_enabled = true`
3. **Add taskSupport to tools** - Use `task_support :optional` for long-running tools
4. **Handle Task responses** - Clients may receive `{ task: {...} }` instead of immediate results
5. **Implement task polling** - Poll `tasks/get`, or wait on `tasks/result`

### **From 2025-03-26 to 2025-06-18:**
1. **Remove batch requests** - 2025-06-18 will reject them anyway
2. **Authenticate through the Gateway** - Register identifiers in `ApplicationGateway`; if you want OAuth 2.1, your app runs or trusts the authorization server and an identifier verifies its tokens
3. **Consider elicitation** - For interactive workflows
4. **Use _meta fields** - For extensibility (not Facebook)
5. **Implement structured output** - If you like organization

### **Staying on 2025-11-25:**
- Fully supported, and not deprecated
- Sessions, Tasks, server-initiated elicitation, everything you had
- Pick it when you want long-running tasks today

### **Staying on 2025-06-18 or 2025-03-26:**
- You can't, here. `initialize` answers with `2025-11-25`, and the client decides whether it can live with that
- Upgrade the client. The Goldfish is waiting

---

## Technical Implementation Notes

### **Authentication:**
- **The spec:** 2025-03-26 introduced an OAuth 2.1 framework; 2025-06-18 made servers OAuth 2.1 Resource Servers with protected resource metadata
- **ActionMCP:** ships no OAuth code. `ApplicationGateway` runs its identifier classes on every request, stateful or stateless; token issuance and metadata endpoints belong to your app, token verification is an identifier you write (see `GATEWAY.md`)
- **Tasks:** carry `ActionMCP::Current.user` and `session_data` into the background job
- **Stateless `requestState`:** bound to every identity the Gateway resolved

### **Session Management:**
- **Stateful versions:** Sessions persist in the session store (`:volatile` or `:active_record`) across requests
- **2026-07-28:** No sessions. `StatelessSession` lives for one request
- **2025-06-18:** Enhanced with protocol discovery
- **2025-11-25:** Tasks persist across session reconnections
- **ActionMCP:** Uses ActiveRecord or volatile storage

### **Task Management (2025-11-25):**
- **State Machine:** `state_machines-activerecord` gem
- **Background Jobs:** ActiveJob for async execution
- **Database:** Tasks stored in `action_mcp_session_tasks` table
- **TTL:** Configurable expiration for automatic cleanup
- **Notifications:** Status updates via `notifications/tasks/status`
- **Task Listing:** `tasks/list` follows recent ordering (`created_at DESC, id DESC`) so page boundaries stay stable

### **Transport Layer:**
- **HTTP/HTTPS Only:** No STDIO, ever
- **No SSE:** POST answers with one JSON message, GET answers 405, so there is no `Last-Event-ID` resumption; a stateful session survives reconnects through `Mcp-Session-Id` and the `:active_record` store
- **Task Polling:** `tasks/get` for checking task status (stateful)
- **Per-request routing:** `_meta` protocol version selects stateless service, `initialize` selects stateful

### **Multi Round-Trip Requests (2026-07-28):**
- **Questions:** `request_input!` pauses the call and returns `input_required` with an `elicitation/create` request
- **State:** answers so far sealed into `requestState` (AES-256-GCM, bound to caller, tool, arguments, consent and expiry)
- **Retries:** `inputResponses` plus `requestState`; answers without a valid `requestState` are ignored
- **Consent:** asked as the first question for `requires_consent!` tools

### **Content Types Supported:**
- Text content (obviously)
- Image content (base64-encoded with MIME types)
- Audio content (base64-encoded)
- Resource links (proper MCP resource references)
- Embedded resources (with URI schemes)
- Task results (JSON payloads, 2025-11-25)

---

## So Long, and Thanks for All the Fish

*Built with ❤️ by ActionMCP - Where protocols grow up and learn proper authentication*

**Remember:** Always know where your towel is, always carry a copy of this guide, and never trust a protocol that supports STDIO in production.

*"The ships hung in the sky in much the same way that MCP 2024 didn't hang around in ActionMCP."* - Douglas Adams (probably)

*"So long, and thanks for all the fish. The 2026-07-28 one already forgot you were here."* - Also Douglas Adams (definitely not)

---

### About This Guide

This guide is mostly harmless and contains everything you need to know about MCP protocol versions. If you find any inaccuracies, remember that the probability of a protocol working exactly as documented approaches zero as the complexity approaches infinity.

**Disclaimer:** No babel fish were harmed in the making of this protocol specification.
