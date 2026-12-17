# frozen_string_literal: true

module ActionMCP
  class UnauthorizedError < StandardError; end

  class Gateway
    class << self
      # pluck in one or many GatewayIdentifier classes
      def identified_by(*klasses)
        @identifier_classes = klasses.flatten
      end

      def identifier_classes
        @identifier_classes || []
      end
    end

    # @return [Hash{Symbol => Object}] what authenticate! identified, by identity name
    attr_reader :identities

    def initialize(request)
      @request = request
      @identities = {}
    end

    # called by your rack/websocket layer
    def call
      identities = authenticate!
      assign_identities(identities)
      apply_profile_from_authentication(identities)
      self
    end

    # Hook to persist gateway context on the session.
    # Called on every authenticated request. Implementations should be idempotent.
    #
    # Example:
    #
    #   class ApplicationGateway < ActionMCP::Gateway
    #     def configure_session(session)
    #       session.session_data = {
    #         "user_id" => user.id,
    #         "company_id" => user.company_id
    #       }
    #     end
    #   end
    #
    # @param session [ActionMCP::Session] The current MCP session
    def configure_session(session)
      # Default: no-op. Override in subclass.
    end

    protected

    def authenticate!
      active_identifiers = filter_active_identifiers

      raise ActionMCP::UnauthorizedError, "No authentication methods available" if active_identifiers.empty?

      # Try identifiers in order, use the first one that succeeds
      last_error = nil
      active_identifiers.each do |klass|
        result = klass.new(@request).resolve
        return { klass.identifier_name => result }
      rescue ActionMCP::GatewayIdentifier::Unauthorized => e
        last_error = e
        # Try next identifier
        next
      end

      # If we get here, all identifiers failed
      # Use the last specific error message if available, otherwise generic message
      error_message = last_error&.message || "Authentication failed"
      raise ActionMCP::UnauthorizedError, error_message
    end

    private

    def filter_active_identifiers
      configured_methods = ActionMCP.configuration.authentication_methods || []

      # Unconfigured, every identifier applies except anonymous, which must be listed
      if configured_methods.empty?
        return self.class.identifier_classes.reject { |klass| klass.auth_method.to_s == "none" }
      end

      # Normalize configured methods to strings for consistent comparison
      normalized_methods = configured_methods.map(&:to_s)

      # Filter identifiers to only those matching configured authentication methods
      self.class.identifier_classes.select do |klass|
        normalized_methods.include?(klass.auth_method.to_s)
      end
    end

    def assign_identities(identities)
      @identities = identities.to_h.transform_keys(&:to_sym)
      identities.each do |name, value|
        name_str = name.to_s

        # Validate identity key against whitelist to prevent method shadowing
        unless allowed_identity_keys.include?(name_str)
          raise ArgumentError, "Invalid identity key: '#{name_str}'. " \
                               "Allowed keys: #{allowed_identity_keys.join(', ')}"
        end

        # define accessor on the fly
        self.class.attr_reader name unless respond_to?(name)
        instance_variable_set("@#{name_str}", value)

        # also set current context if you have one
        ActionMCP::Current.public_send("#{name_str}=", value) if
          ActionMCP::Current.respond_to?("#{name_str}=")
      end
      ActionMCP::Current.gateway = self if
        ActionMCP::Current.respond_to?(:gateway=)
    end

    # Hook called after authentication to allow profile switching based on authenticated identities
    # Override in subclass to implement custom profile switching logic
    #
    # Example:
    #
    #   class MyGateway < ActionMCP::Gateway
    #     def apply_profile_from_authentication(identities)
    #       if user&.admin?
    #         use_profile(:admin)
    #       else
    #         use_profile(:minimal)
    #       end
    #     end
    #   end
    #
    # @param identities [Hash] The authenticated identities from authenticate!
    def apply_profile_from_authentication(identities)
      # Default: do nothing. Override in subclass if you want profile switching.
    end

    def allowed_identity_keys
      ActionMCP.configuration.allowed_identity_keys
    end
  end
end
