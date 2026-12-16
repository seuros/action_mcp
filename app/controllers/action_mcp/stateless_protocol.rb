# frozen_string_literal: true

module ActionMCP
  # Serves stateless MCP (2026-07-28): each POST carries its protocol version,
  # client identity and capabilities in _meta, and opens no session.
  module StatelessProtocol
    extend ActiveSupport::Concern

    PROTOCOL_VERSION_META = Server::StatelessSession::PROTOCOL_VERSION_META
    CLIENT_CAPABILITIES_META = Server::StatelessSession::CLIENT_CAPABILITIES_META
    SERVER_INFO_META = Server::StatelessSession::SERVER_INFO_META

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

    private

    # Per-request _meta selects stateless service whatever else the request carries;
    # without it, a stateless version header does unless a session is named
    def stateless_request?(payload)
      return false if initialize_request?(payload)
      return true if stateless_meta(payload).key?(PROTOCOL_VERSION_META)

      !extract_session_id && ActionMCP::STATELESS_VERSIONS.include?(protocol_version_header)
    end

    def serve_stateless(payload)
      return unless authenticate_gateway!
      return head(:accepted) if payload.is_a?(JSON_RPC::Notification)
      unless payload.is_a?(JSON_RPC::Request)
        return render_stateless_error(:bad_request, :invalid_request, "Stateless clients send no responses", nil)
      end
      return unless stateless_request_valid?(payload)
      if (invalid = ProtocolValidator.client_message_validation_error(payload))
        return render_stateless_error(:ok, invalid.code, invalid.message, payload.id)
      end

      session = Server::StatelessSession.build(stateless_meta(payload))
      @mcp_session = session
      return unless configure_gateway_session!(session)

      result = if payload.method == DISCOVER
                 discover_response(payload.id, session)
      else
                 dispatch_stateless(payload, session)
      end
      render_stateless_result(payload.method, result)
    end

    # Validation order: required _meta, header mirrors, version, capabilities, method
    def stateless_request_valid?(payload)
      meta = stateless_meta(payload)
      version = meta[PROTOCOL_VERSION_META]
      id = payload.id

      unless version.is_a?(String)
        return render_stateless_error(:bad_request, :invalid_params, "_meta #{PROTOCOL_VERSION_META} is required", id)
      end
      if (mismatch = header_mismatch(payload, version))
        return render_stateless_error(:bad_request, :header_mismatch, mismatch, id)
      end
      unless ActionMCP::STATELESS_VERSIONS.include?(version)
        return render_stateless_error(:bad_request, :unsupported_protocol_version, nil, id,
                                      supported: ActionMCP::SERVED_VERSIONS, requested: version)
      end
      unless meta[CLIENT_CAPABILITIES_META].is_a?(Hash)
        return render_stateless_error(:bad_request, :invalid_params,
                                      "_meta #{CLIENT_CAPABILITIES_META} is required", id)
      end
      unless METHODS.include?(payload.method)
        return render_stateless_error(:not_found, :method_not_found, "Method not found: #{payload.method}", id)
      end

      true
    end

    def header_mismatch(payload, version)
      unless protocol_version_header == version
        return "MCP-Protocol-Version header must match _meta #{PROTOCOL_VERSION_META}"
      end
      return "Mcp-Method header must match the request method" unless request.headers["Mcp-Method"] == payload.method

      field = NAMED_METHODS[payload.method]
      return unless field

      name = decoded_header(request.headers["Mcp-Name"])
      return if name && name == stateless_params(payload)[field]

      "Mcp-Name header must match params.#{field}"
    end

    def dispatch_stateless(payload, session)
      transport = Server::TransportHandler.new(session, messaging_mode: :return)
      Server::JsonRpcHandler.new(transport).call(payload)
    end

    def discover_response(id, session)
      result = {
        supportedVersions: ActionMCP::SERVED_VERSIONS,
        capabilities: session.server_capabilities
      }
      instructions = ActionMCP.configuration.instructions
      result[:instructions] = instructions if instructions
      JSON_RPC::Response.new(id: id, result: result)
    end

    # Every result names its type and the server; lists and reads add a cache hint
    def render_stateless_result(method, response)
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
      render json: body, status: status
    end

    def render_stateless_error(status, symbol, message, id, data = nil)
      error = JSON_RPC::JsonRpcError.new(symbol, message: message, data: data)
      render json: { jsonrpc: "2.0", id: id, error: error.to_h }, status: status
      false
    end

    def stateless_params(payload)
      params = payload.params if payload.respond_to?(:params)
      params.is_a?(Hash) ? params : {}
    end

    def stateless_meta(payload)
      meta = stateless_params(payload)["_meta"]
      meta.is_a?(Hash) ? meta : {}
    end

    def protocol_version_header
      request.headers["MCP-Protocol-Version"]
    end

    # @return [String, nil] the header's value, or nil when it is absent or malformed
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
