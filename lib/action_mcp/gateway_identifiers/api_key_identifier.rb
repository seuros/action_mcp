# frozen_string_literal: true

module ActionMCP
  module GatewayIdentifiers
    # Example Gateway identifier for API key-based authentication.
    #
    # This identifier looks for API keys in various locations:
    # - Authorization header (Bearer token)
    # - Custom X-API-Key header
    # - Query parameters
    #
    # @example Usage in ApplicationGateway
    #   class ApplicationGateway < ActionMCP::Gateway
    #     identified_by ActionMCP::GatewayIdentifiers::ApiKeyIdentifier
    #   end
    #
    # @example Configuration
    #   # config/mcp.yml
    #   authentication: ["api_key"]
    #
    # @example API Key usage
    #   # Via Authorization header:
    #   # Authorization: Bearer your-api-key-here
    #   #
    #   # Via custom header:
    #   # X-API-Key: your-api-key-here
    #   #
    #   # Via query parameter:
    #   # ?api_key=your-api-key-here
    class ApiKeyIdentifier < ActionMCP::GatewayIdentifier
      identifier :user
      authenticates :api_key

      def resolve
        api_key = extract_api_key
        raise Unauthorized, "Missing API key" unless api_key.is_a?(String) && api_key.present?

        user = find_user(api_key)
        raise Unauthorized, "Invalid API key" unless user

        # Optional: Check if API key is still valid (not expired, user active, etc.)
        if user.respond_to?(:api_key_expired?) && user.api_key_expired?
          raise Unauthorized, "API key expired"
        end

        if user.respond_to?(:active?) && !user.active?
          raise Unauthorized, "User account inactive"
        end

        user
      end

      private

      # Looks up User by whichever of api_key / api_token columns it has.
      def find_user(api_key)
        columns = %w[api_key api_token] & User.column_names
        raise Unauthorized, "User has no api_key or api_token column" if columns.empty?

        columns.lazy.filter_map { |column| User.find_by(column => api_key) }.first
      end
    end
  end
end
