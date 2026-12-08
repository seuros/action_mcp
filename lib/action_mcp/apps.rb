# frozen_string_literal: true

module ActionMCP
  # Constants and helpers for the MCP Apps extension (ext-apps, SEP-1865,
  # stable 2026-01-26).
  # See: https://github.com/modelcontextprotocol/ext-apps/blob/main/specification/2026-01-26/apps.mdx
  module Apps
    EXTENSION_KEY = "io.modelcontextprotocol/ui"
    VISIBILITY_VALUES = %w[model app].freeze
    URI_SCHEME = %r{\Aui://\S+\z}
    MIME_TYPE = MimeTypes::APP_HTML
    EXTENSION_SETTINGS = { mimeTypes: [ MIME_TYPE ] }.freeze

    # `_meta.ui` fields and nested CSP directive keys per ext-apps spec.
    UI_META_KEYS = %i[csp permissions domain prefersBorder].freeze
    CSP_KEYS = %i[connectDomains resourceDomains frameDomains baseUriDomains].freeze
    PERMISSION_KEYS = %i[camera microphone geolocation clipboardWrite].freeze

    # The stable MCP Apps spec allows WebSocket endpoints for connect-src only.
    CONNECT_ORIGIN_PATTERN = %r{\A(?:https?|wss?)://[^\s"'<>]+\z}
    RESOURCE_ORIGIN_PATTERN = %r{\Ahttps?://[^\s"'<>]+\z}

    # Vendored browser bridge: the official self-contained ESM bundle from
    # @modelcontextprotocol/ext-apps (app-with-deps export). Refresh with
    # bin/update-apps-bridge.
    BRIDGE_PACKAGE = "@modelcontextprotocol/ext-apps"
    BRIDGE_VERSION = "2.0.4"
    BRIDGE_PATH = File.expand_path("apps/javascript/ext_apps.js", __dir__)

    # Local name for the bundle's App class (its export list only aliases a minified local).
    BRIDGE_APP_BINDING = "ActionMCPBridgeApp"
    BRIDGE_APP_EXPORT = /\b([\w$]+) as App\b/

    module_function

    # Inlinable bundle source (`</script` neutralized) that binds BRIDGE_APP_BINDING.
    def bridge_source
      @bridge_source ||= begin
        source = File.read(BRIDGE_PATH).gsub("</script", "<\\/script")
        local = source[BRIDGE_APP_EXPORT, 1] or
          raise "#{BRIDGE_PATH} exports no App; re-run bin/update-apps-bridge"
        "#{source}\nconst #{BRIDGE_APP_BINDING} = #{local};".freeze
      end
    end

    def extension_settings
      EXTENSION_SETTINGS.deep_dup
    end

    def client_supports?(client_capabilities)
      settings = client_capabilities&.dig("extensions", EXTENSION_KEY) ||
                 client_capabilities&.dig(:extensions, EXTENSION_KEY)
      return false unless settings.is_a?(Hash)

      mime_types = settings["mimeTypes"] || settings[:mimeTypes]
      mime_types.is_a?(Array) && mime_types.include?(MIME_TYPE)
    end
  end
end
