# frozen_string_literal: true

module ActionMCP
  module Server
    # One stateless MCP (2026-07-28) request, for the HTTP controller and edges like SolidMCP.
    class StatelessRequest
      PROTOCOL_VERSION_META = StatelessSession::PROTOCOL_VERSION_META
      CLIENT_CAPABILITIES_META = StatelessSession::CLIENT_CAPABILITIES_META
      SERVER_INFO_META = StatelessSession::SERVER_INFO_META

      DISCOVER = "server/discover"
      METHODS = [
        DISCOVER, "tools/list", "tools/call", "prompts/list", "prompts/get", "resources/list",
        "resources/read", "resources/templates/list", "completion/complete"
      ].freeze
      CACHEABLE_METHODS = [
        DISCOVER, "tools/list", "prompts/list", "resources/list", "resources/read", "resources/templates/list"
      ].freeze
      # Methods whose target is mirrored into the Mcp-Name header
      NAMED_METHODS = { "tools/call" => "name", "prompts/get" => "name", "resources/read" => "uri" }.freeze

      # Answered with 400 Bad Request instead of 200
      BAD_REQUEST_CODE = JSON_RPC::JsonRpcError[:missing_required_client_capability][:code]
      RESOURCE_NOT_FOUND_CODE = -32_002

      BASE64_HEADER_VALUE = /\A=\?base64\?(.*)\?=\z/m
      # Header values outside printable ASCII, or with edge whitespace, travel base64-encoded
      PLAIN_HEADER_VALUE = /\A(?:[\x21-\x7E](?:[\x20-\x7E]*[\x21-\x7E])?)?\z/

      # session: the one dispatched, nil when refused before one was built
      Response = Data.define(:status, :body, :headers, :session)

      def self.meta?(payload)
        meta_of(payload).key?(PROTOCOL_VERSION_META)
      end

      def self.params_of(payload)
        params = payload.params if payload.respond_to?(:params)
        params.is_a?(Hash) ? params : {}
      end

      def self.meta_of(payload)
        meta = params_of(payload)["_meta"]
        meta.is_a?(Hash) ? meta : {}
      end

      # @param payload [JSON_RPC::Request, JSON_RPC::Notification, Object]
      # @param request [ActionDispatch::Request] what the Gateway authenticates
      # @param mirrored_headers [Boolean] false for an edge that already checked them
      def initialize(payload, request:, mirrored_headers: true)
        @payload = payload
        @request = request
        @mirrored_headers = mirrored_headers
      end

      def call
        gateway, refusal = authenticate
        return refusal if refusal
        if @payload.is_a?(JSON_RPC::Notification)
          return Response.new(status: :accepted, body: nil, headers: {}, session: nil)
        end
        unless @payload.is_a?(JSON_RPC::Request)
          return error(:bad_request, :invalid_request, "Stateless clients send no responses", nil)
        end

        invalid = validation_error
        return invalid if invalid
        if (message_error = ProtocolValidator.client_message_validation_error(@payload))
          return error(:ok, message_error.code, message_error.message, @payload.id)
        end

        session = StatelessSession.build(self.class.meta_of(@payload))
        refusal = configure(gateway, session)
        return refusal.with(session: session) if refusal

        result = @payload.method == DISCOVER ? discover(session) : dispatch(session)
        shaped(result).with(session: session)
      end

      private

      # A gateway class that cannot be loaded is a server error, raised past this
      def authenticate
        gateway_class = ActionMCP.configuration.gateway_class
        return [ nil, nil ] unless gateway_class

        authenticate_with(gateway_class)
      end

      def authenticate_with(gateway_class)
        gateway = gateway_class.new(@request)
        gateway.call
        [ gateway, nil ]
      rescue ActionMCP::UnauthorizedError => e
        [ nil, unauthorized(e.message) ]
      rescue StandardError => e
        Rails.error.report(e, handled: true, severity: :error)
        [ nil, unauthorized("Authentication system error") ]
      end

      def configure(gateway, session)
        gateway&.configure_session(session)
        nil
      rescue ActionMCP::UnauthorizedError => e
        unauthorized(e.message)
      rescue StandardError => e
        Rails.error.report(e, handled: true, severity: :error)
        unauthorized("Authentication system error")
      end

      def unauthorized(message)
        challenge = "Bearer"
        challenge += ' error="invalid_token"' if @request.headers["Authorization"].present?
        id = @payload.id if @payload.respond_to?(:id)
        body = { jsonrpc: "2.0", id: id, error: { code: -32_000, message: message } }
        Response.new(status: :unauthorized, body: body, headers: { "WWW-Authenticate" => challenge },
                     session: nil)
      end

      # Validation order: required _meta, header mirrors, version, capabilities, method
      def validation_error
        meta = self.class.meta_of(@payload)
        version = meta[PROTOCOL_VERSION_META]
        id = @payload.id

        unless version.is_a?(String)
          return error(:bad_request, :invalid_params, "_meta #{PROTOCOL_VERSION_META} is required", id)
        end
        if @mirrored_headers && (mismatch = header_mismatch(version))
          return error(:bad_request, :header_mismatch, mismatch, id)
        end
        unless ActionMCP::STATELESS_VERSIONS.include?(version)
          return error(:bad_request, :unsupported_protocol_version, nil, id,
                       supported: ActionMCP::SERVED_VERSIONS, requested: version)
        end
        unless meta[CLIENT_CAPABILITIES_META].is_a?(Hash)
          return error(:bad_request, :invalid_params, "_meta #{CLIENT_CAPABILITIES_META} is required", id)
        end
        return if METHODS.include?(@payload.method)

        error(:not_found, :method_not_found, "Method not found: #{@payload.method}", id)
      end

      def header_mismatch(version)
        unless @request.headers["MCP-Protocol-Version"] == version
          return "MCP-Protocol-Version header must match _meta #{PROTOCOL_VERSION_META}"
        end
        unless @request.headers["Mcp-Method"] == @payload.method
          return "Mcp-Method header must match the request method"
        end

        field = NAMED_METHODS[@payload.method]
        return unless field

        name = decoded_header(@request.headers["Mcp-Name"])
        return if name && name == self.class.params_of(@payload)[field]

        "Mcp-Name header must match params.#{field}"
      end

      def dispatch(session)
        transport = TransportHandler.new(session, messaging_mode: :return)
        JsonRpcHandler.new(transport).call(@payload)
      end

      def discover(session)
        result = { supportedVersions: ActionMCP::SERVED_VERSIONS, capabilities: session.server_capabilities }
        instructions = ActionMCP.configuration.instructions
        result[:instructions] = instructions if instructions
        JSON_RPC::Response.new(id: @payload.id, result: result)
      end

      # Every result names its type and the server; lists and reads add a cache hint
      def shaped(response)
        method = @payload.method
        body = response.to_h.with_indifferent_access
        if body[:result].is_a?(Hash)
          result = body[:result]
          result[:resultType] ||= "complete"
          result[:_meta] = (result[:_meta] || {}).merge(SERVER_INFO_META => ActionMCP.configuration.server_info)
          if CACHEABLE_METHODS.include?(method)
            result[:ttlMs] = ActionMCP.configuration.cache_ttl_ms
            result[:cacheScope] = ActionMCP.configuration.cache_scope
          end
        elsif body.dig(:error, :code) == RESOURCE_NOT_FOUND_CODE && method == "resources/read"
          body[:error][:code] = JSON_RPC::JsonRpcError[:invalid_params][:code]
        end

        status = body.dig(:error, :code) == BAD_REQUEST_CODE ? :bad_request : :ok
        Response.new(status: status, body: body, headers: {}, session: nil)
      end

      def error(status, symbol, message, id, data = nil)
        json_error = JSON_RPC::JsonRpcError.new(symbol, message: message, data: data)
        body = { jsonrpc: "2.0", id: id, error: json_error.to_h }
        Response.new(status: status, body: body, headers: {}, session: nil)
      end

      def decoded_header(value)
        return unless value.is_a?(String)

        encoded = value[BASE64_HEADER_VALUE, 1]
        return (value if value.match?(PLAIN_HEADER_VALUE)) unless encoded

        decoded = Base64.strict_decode64(encoded).force_encoding(Encoding::UTF_8)
        decoded if decoded.valid_encoding?
      rescue ArgumentError
        nil
      end
    end
  end
end
