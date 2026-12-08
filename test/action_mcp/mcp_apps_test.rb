# frozen_string_literal: true

require "test_helper"

module ActionMCP
  class McpAppsTest < ActiveSupport::TestCase
    include ActionMCP::TestHelper

    test "weather tool declares renders_ui pointing at the dashboard" do
      assert_equal({ ui: { resourceUri: "ui://weather/dashboard" } }, WeatherTool.to_h[:_meta])
    end

    test "renders_ui never emits the deprecated flat ui/resourceUri key" do
      meta = WeatherTool.to_h[:_meta]
      refute meta.key?("ui/resourceUri")
      refute meta.key?(:"ui/resourceUri")
    end

    test "renders_ui serializes resourceUri and visibility under _meta.ui" do
      assert_equal(
        { resourceUri: "ui://demo/panel", visibility: [ "model", "app" ] },
        RendersUiDemoTool.to_h.dig(:_meta, :ui)
      )
    end

    test "renders_ui composes with meta on orthogonal keys" do
      assert_equal "bar", RendersUiDemoTool.to_h.dig(:_meta, :foo)
    end

    test "tool listing resolves a compiled view logical URI without mutating class metadata" do
      original = WeatherTool._meta.deep_dup
      resolver = lambda do |uri|
        uri == "ui://weather/dashboard" ? "ui://weather/dashboard.html?v=abc123" : uri
      end

      serialized = Apps::ViewManifest.stub(:resolve_resource_uri, resolver) { WeatherTool.to_h }

      assert_equal "ui://weather/dashboard.html?v=abc123", serialized.dig(:_meta, :ui, :resourceUri)
      assert_equal original, WeatherTool._meta
    end

    test "ui_resource_uri resolves through the view manifest and is nil without renders_ui" do
      resolver = ->(uri) { "#{uri}.html?v=abc123" }

      assert_equal "ui://weather/dashboard.html?v=abc123",
                   Apps::ViewManifest.stub(:resolve_resource_uri, resolver) { WeatherTool.ui_resource_uri }
      assert_nil CalculateSumTool.ui_resource_uri
    end

    test "weather dashboard resolves to HTML content with content-level _meta.ui" do
      response = resolve_mcp_resource("ui://weather/dashboard")
      content = response.contents.first

      assert_equal MIME_TYPE_APP_HTML, content.mime_type
      refute_empty content.text
      assert_equal({ csp: { connectDomains: [ "https://api.openweathermap.org" ] }, prefersBorder: true },
                   content.meta[:ui])
    end

    test "weather dashboard template declares template-level _meta.ui" do
      assert_equal(
        { csp: { connectDomains: [ "https://api.openweathermap.org" ] }, prefersBorder: true },
        WeatherDashboardTemplate.to_h.dig(:_meta, :ui)
      )
    end

    test "build_resource includes class ui metadata and preserves explicit meta" do
      original_templates = ResourceTemplate.registered_templates.dup
      template = Class.new(ResourceTemplate) do
        def self.name = "ListedUiTemplate"
        uri_template "ui://listed/panel"
        description "Listed UI"
        mime_type :mcp_app
        ui prefersBorder: true
      end

      resource = template.build_resource(uri: "ui://listed/panel", name: "Listed", meta: { foo: "bar" })

      assert_equal({ ui: { prefersBorder: true }, foo: "bar" }, resource.meta)
      assert_equal({ ui: { prefersBorder: true }, foo: "bar" }, resource.to_h[:_meta])
    ensure
      ResourceTemplate.instance_variable_set(:@registered_templates, original_templates)
    end

    test "render_ui merges response meta over class ui metadata" do
      content = WeatherDashboardTemplate.new.render_ui(
        text: "<!doctype html><title>override</title>",
        meta: { ui: { prefersBorder: false }, source: "test" }
      )

      assert_equal(
        { csp: { connectDomains: [ "https://api.openweathermap.org" ] }, prefersBorder: false },
        content.meta[:ui]
      )
      assert_equal "test", content.meta[:source]
    end

    test "render_ui rejects both text and template" do
      assert_raises(ArgumentError) do
        WeatherDashboardTemplate.new.render_ui(
          text: "<!doctype html>",
          template: "mcp/ui/weather_dashboard"
        )
      end
    end

    test "render_ui emits the concrete URI used to process a parameterized template" do
      original_templates = ResourceTemplate.registered_templates.dup
      original_registry = ResourceTemplatesRegistry.items.dup
      template = Class.new(ResourceTemplate) do
        def self.name = "ParameterizedUiTemplate"

        parameter :id, description: "Panel identifier", required: true
        uri_template "ui://parameterized/{id}"
        mime_type :mcp_app
      end

      record = template.process("ui://parameterized/42")
      content = record.render_ui(text: "<!doctype html><title>42</title>")

      assert_equal "ui://parameterized/42", record.resolved_uri
      assert_equal "ui://parameterized/42", content.uri
      assert_raises(ArgumentError) do
        template.new(id: "42").render_ui(text: "<!doctype html><title>42</title>")
      end
    ensure
      ResourceTemplate.instance_variable_set(:@registered_templates, original_templates)
      ResourceTemplatesRegistry.instance_variable_set(:@items, original_registry)
    end

    test "render_ui validates content and MCP Apps MIME type" do
      assert_raises(ArgumentError) { WeatherDashboardTemplate.new.render_ui(text: 123) }

      original_templates = ResourceTemplate.registered_templates.dup
      original_registry = ResourceTemplatesRegistry.items.dup
      template = Class.new(ResourceTemplate) do
        def self.name = "WrongMimeUiTemplate"

        uri_template "ui://wrong-mime/panel"
        mime_type "text/html"
      end

      assert_raises(ArgumentError) { template.new.render_ui(text: "<!doctype html>") }
    ensure
      ResourceTemplate.instance_variable_set(:@registered_templates, original_templates) if original_templates
      ResourceTemplatesRegistry.instance_variable_set(:@items, original_registry) if original_registry
    end

    test "renders_ui rejects non-String URI" do
      assert_raises(ArgumentError) { RendersUiDemoTool.renders_ui :"ui://widgets/panel" }
      assert_raises(ArgumentError) { RendersUiDemoTool.renders_ui nil }
    end

    test "renders_ui rejects non-ui:// URI" do
      assert_raises(ArgumentError) { RendersUiDemoTool.renders_ui "http://widgets/panel" }
      assert_raises(ArgumentError) { RendersUiDemoTool.renders_ui "" }
    end

    test "renders_ui rejects unknown visibility values" do
      assert_raises(ArgumentError) do
        RendersUiDemoTool.renders_ui "ui://widgets/panel", visibility: %i[model agent]
      end
    end

    # The rejection tests target the validation invoked by the `ui` macro.
    # `validate_ui_csp_origins!` raises before any state is merged into
    # `@ui_meta`, so calling `.ui csp: { bad }` on a real fixture template is
    # safe — no mutation leaks across tests.
    test "ui macro rejects CSP origins without scheme" do
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui csp: { connectDomains: %w[api.example.com] }
      end
    end

    test "ui macro rejects unsupported schemes in CSP origins" do
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui csp: { resourceDomains: %w[ftp://files.example.com] }
      end
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui csp: { resourceDomains: %w[wss://stream.example.com] }
      end
    end

    test "ui macro accepts http origins and websocket connect origins" do
      connect = UiOriginsDemoTemplate.ui_meta[:csp][:connectDomains]
      resource = UiOriginsDemoTemplate.ui_meta[:csp][:resourceDomains]

      assert_includes connect, "https://api.example.com"
      assert_includes connect, "http://localhost:3000"
      assert_includes connect, "wss://stream.example.com"
      assert_includes resource, "https://*.cloudflare.com"
      assert_includes resource, "https://cdn.example.com/static"
    end

    test "ui macro rejects unknown permission keys" do
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui permissions: { clipboard_read: {} }
      end
    end

    test "ui macro rejects metadata types outside the stable schema" do
      assert_raises(ArgumentError) { UiOriginsDemoTemplate.ui csp: "https://api.example.com" }
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui csp: { connectDomains: "https://api.example.com" }
      end
      assert_raises(ArgumentError) { UiOriginsDemoTemplate.ui domain: 7 }
      assert_raises(ArgumentError) { UiOriginsDemoTemplate.ui prefersBorder: "true" }
    end

    test "ui macro rejects unknown metadata and CSP keys" do
      assert_raises(ArgumentError) { UiOriginsDemoTemplate.ui futureMode: "fullscreen" }
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui csp: { scriptDomains: [ "https://cdn.example.com" ] }
      end
    end

    test "render_ui validates response-level ui metadata after merging" do
      assert_raises(ArgumentError) do
        WeatherDashboardTemplate.new.render_ui(
          text: "<!doctype html>",
          meta: { ui: { prefersBorder: "true" } }
        )
      end

      assert_raises(ArgumentError) do
        WeatherDashboardTemplate.new.render_ui(
          text: "<!doctype html>",
          meta: { ui: { futureMode: "fullscreen" } }
        )
      end
    end

    test "ui macro rejects non-hash permission values" do
      assert_raises(ArgumentError) do
        UiOriginsDemoTemplate.ui permissions: { clipboardWrite: true }
      end
    end

    test "client_supports_ui? is true when extension advertises mcp app mime type" do
      assert capability_for(
        extensions: {
          "io.modelcontextprotocol/ui" => { "mimeTypes" => [ MIME_TYPE_APP_HTML ] }
        }
      ).client_supports_ui?
    end

    test "client_supports_mcp_app? aliases client_supports_ui?" do
      capability = capability_for(
        extensions: {
          "io.modelcontextprotocol/ui" => { "mimeTypes" => [ MIME_TYPE_APP_HTML ] }
        }
      )

      assert capability.client_supports_mcp_app?
    end

    test "client_supports_ui? is false when extension omits mcp app mime type" do
      refute capability_for(extensions: { "io.modelcontextprotocol/ui" => {} }).client_supports_ui?
    end

    test "client_supports_ui? rejects a scalar mimeTypes capability" do
      refute capability_for(
        extensions: { "io.modelcontextprotocol/ui" => { "mimeTypes" => MIME_TYPE_APP_HTML } }
      ).client_supports_ui?
    end

    test "client_supports_ui? is false when the extension key is absent" do
      refute capability_for(extensions: { "tools" => {} }).client_supports_ui?
    end

    test "client_supports_ui? is false when there is no session" do
      refute Capability.new.client_supports_ui?
    end

    test "client_supports_ui? is false when client_capabilities is nil" do
      session = Session.new(protocol_version: "2025-11-25")
      session.client_capabilities = nil

      refute Capability.new.with_context(session: session).client_supports_ui?
    end

    private

    def capability_for(extensions:)
      session = Session.new(protocol_version: "2025-11-25")
      session.client_capabilities = { "extensions" => extensions }
      Capability.new.with_context(session: session)
    end
  end
end
