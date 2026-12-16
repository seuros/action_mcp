# frozen_string_literal: true

module ActionMCP
  module Server
    # The session of one stateless request, built from its _meta and dropped with it.
    class StatelessSession < BaseSession
      PROTOCOL_VERSION_META = "io.modelcontextprotocol/protocolVersion"
      CLIENT_CAPABILITIES_META = "io.modelcontextprotocol/clientCapabilities"
      CLIENT_INFO_META = "io.modelcontextprotocol/clientInfo"
      SERVER_INFO_META = "io.modelcontextprotocol/serverInfo"

      # Capabilities whose stateless form needs subscriptions/listen or the tasks extension
      UNSERVED_CAPABILITIES = %i[logging tasks].freeze
      LISTED_CAPABILITIES = %i[tools prompts resources].freeze

      # @param meta [Hash] the request's _meta
      def self.build(meta)
        new(
          id: SecureRandom.uuid_v7,
          status: "initialized",
          initialized: true,
          role: "server",
          protocol_version: meta[PROTOCOL_VERSION_META],
          client_info: meta[CLIENT_INFO_META],
          client_capabilities: meta[CLIENT_CAPABILITIES_META],
          server_info: ActionMCP.configuration.server_info,
          server_capabilities: capabilities,
          tool_registry: SessionRegistries::WILDCARD.dup,
          prompt_registry: SessionRegistries::WILDCARD.dup,
          resource_registry: SessionRegistries::WILDCARD.dup,
          created_at: Time.current
        )
      end

      # Server capabilities as a stateless server offers them
      def self.capabilities
        ActionMCP.configuration.capabilities.deep_dup.tap do |capabilities|
          capabilities.except!(*UNSERVED_CAPABILITIES)
          LISTED_CAPABILITIES.each { capabilities[it] = {} if capabilities.key?(it) }
        end
      end

      def stateless? = true
    end
  end
end
