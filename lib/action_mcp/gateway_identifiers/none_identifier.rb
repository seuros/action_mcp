# frozen_string_literal: true

module ActionMCP
  module GatewayIdentifiers
    # Gateway identifier that lets every request in as an anonymous user.
    #
    # It applies only where config/mcp.yml lists "none", which the generated
    # config does for development and test.
    #
    # @example Usage in ApplicationGateway
    #   class ApplicationGateway < ActionMCP::Gateway
    #     identified_by ActionMCP::GatewayIdentifiers::NoneIdentifier
    #   end
    #
    # @example Configuration
    #   # config/mcp.yml
    #   development:
    #     authentication: ["none"]
    class NoneIdentifier < ActionMCP::GatewayIdentifier
      AnonymousUser = Data.define(:id, :name)
      ANONYMOUS = AnonymousUser.new(id: "anonymous", name: "Anonymous")

      identifier :user
      authenticates :none

      # Development and test only; a public server writes its own anonymous identifier.
      def resolve
        unless Rails.env.development? || Rails.env.test?
          raise Unauthorized, "Anonymous access is limited to development and test"
        end

        ANONYMOUS
      end
    end
  end
end
