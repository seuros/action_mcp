# frozen_string_literal: true

require "rails"
require "active_support"
require "active_support/rails"
require "concurrent"
require "active_record/railtie"
require "jsonrpc-rails"
require "action_controller/railtie"
require "action_mcp/configuration"
require "action_mcp/log_subscriber"
require "action_mcp/engine"
require "zeitwerk"


lib = File.dirname(__FILE__)

Zeitwerk::Loader.for_gem.tap do |loader|
  loader.ignore(
    "#{lib}/generators",
    "#{lib}/action_mcp/version.rb",
    "#{lib}/action_mcp/gem_version.rb",
    "#{lib}/actionmcp.rb"
  )

  loader.inflector.inflect("action_mcp" => "ActionMCP")
end.setup

module ActionMCP
  require_relative "action_mcp/version"

  # Error raised when structured content doesn't match the declared output_schema
  class StructuredContentValidationError < StandardError; end

  # Raised when a schema keyword proc fails while a tool schema is built.
  # The tool is left out of tools/list and answers tools/call as unavailable.
  class SchemaResolutionError < StandardError; end

  # Stateful versions open a session with initialize and carry Mcp-Session-Id
  STATEFUL_VERSIONS = [ "2025-11-25" ].freeze
  # Stateless versions carry version, identity and capabilities in each request's _meta
  STATELESS_VERSIONS = [ "2026-07-28" ].freeze

  # Every version this endpoint serves, as server/discover and version errors list them
  SERVED_VERSIONS = (STATELESS_VERSIONS + STATEFUL_VERSIONS).freeze

  # The version initialize negotiates
  DEFAULT_PROTOCOL_VERSION = STATEFUL_VERSIONS.first

  SUPPORTED_VERSIONS = STATEFUL_VERSIONS
  LATEST_VERSION = DEFAULT_PROTOCOL_VERSION
  deprecate_constant :SUPPORTED_VERSIONS, :LATEST_VERSION

  # Error codes MCP defines in the JSON-RPC server range (2026-07-28)
  JSON_RPC::JsonRpcError.register(:header_mismatch, code: -32_020, message: "Header mismatch")
  JSON_RPC::JsonRpcError.register(:missing_required_client_capability, code: -32_021,
                                                                      message: "Missing required client capability")
  JSON_RPC::JsonRpcError.register(:unsupported_protocol_version, code: -32_022, message: "Unsupported protocol version")

  MIME_TYPE_APP_HTML = Apps::MIME_TYPE # MCP Apps UI resources (ext-apps, stable 2026-01-26)
  class << self
    # Returns a Rack-compatible application for serving MCP requests
    # @return [#call] A Rack application that can be used with `run ActionMCP.server`
    def server
      Engine
    end

    # Returns the configuration instance.
    #
    # @return [Configuration] the configuration instance
    def configuration
      @configuration ||= Configuration.new
    end

    # Configures the ActionMCP module.
    #
    # @yield [configuration] the configuration instance
    # @return [void]
    def configure
      yield(configuration)
    end
  end

  module_function

  # Returns the tools registry.
  #
  # @return [Hash] the tools registry
  def tools
    ToolsRegistry.tools
  end

  # Returns the prompts registry.
  #
  # @return [Hash] the prompts registry
  def prompts
    PromptsRegistry.prompts
  end

  # Returns the available tools.
  #
  # @return [ActionMCP::RegistryBase::RegistryScope] the available tools
  def available_tools
    ToolsRegistry.non_abstract
  end

  # Returns the available prompts.
  #
  # @return [ActionMCP::RegistryBase::RegistryScope] the available prompts
  def available_prompts
    PromptsRegistry.non_abstract
  end

  ActiveModel::Type.register(:string_array, StringArray)
  ActiveModel::Type.register(:integer_array, IntegerArray)
end
