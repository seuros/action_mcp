# frozen_string_literal: true

module ActionMCP
  # Serves stateless MCP (2026-07-28) over HTTP through Server::StatelessRequest.
  module StatelessProtocol
    extend ActiveSupport::Concern

    private

    # Per-request _meta selects stateless service whatever else the request carries;
    # without it, a stateless version header does unless a session is named
    def stateless_request?(payload)
      return false if initialize_request?(payload)
      return true if Server::StatelessRequest.meta?(payload)

      !extract_session_id && ActionMCP::STATELESS_VERSIONS.include?(request.headers["MCP-Protocol-Version"])
    end

    def serve_stateless(payload)
      answer = Server::StatelessRequest.new(payload, request: request).call
      @mcp_session = answer.session if answer.session
      answer.headers.each { |name, value| response.headers[name] = value }
      return head(answer.status) if answer.body.nil?

      render json: answer.body, status: answer.status
    end
  end
end
