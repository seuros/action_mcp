# frozen_string_literal: true

require "test_helper"

module ActionMCP
  module Server
    class StatelessRequestTest < ActiveSupport::TestCase
      META = {
        "io.modelcontextprotocol/protocolVersion" => "2026-07-28",
        "io.modelcontextprotocol/clientCapabilities" => {}
      }.freeze

      test "an edge that checked the mirrored headers is served without them" do
        answer = serve(call_add, mirrored_headers: false)

        assert_equal :ok, answer.status
        assert_equal "complete", answer.body.dig(:result, :resultType)
        assert_equal "5.0", answer.body.dig(:result, :content, 0, :text)
      end

      test "the HTTP path still checks them" do
        answer = serve(call_add)

        assert_equal :bad_request, answer.status
        assert_equal(-32_020, answer.body.dig(:error, :code))
      end

      test "a notification is accepted with no body" do
        notification = JSON_RPC::Notification.new(method: "notifications/cancelled", params: { "_meta" => META })

        answer = serve(notification, mirrored_headers: false)

        assert_equal :accepted, answer.status
        assert_nil answer.body
      end

      test "a refused caller is refused before a notification is accepted" do
        notification = JSON_RPC::Notification.new(method: "notifications/cancelled", params: { "_meta" => META })

        answer = with_gateway(RefusingGateway) { serve(notification, mirrored_headers: false) }

        assert_equal :unauthorized, answer.status
        assert_equal "Bearer", answer.headers["WWW-Authenticate"]
      end

      test "a refusal from configure_session stops the call" do
        answer = with_gateway(RefusingSessionGateway) { serve(call_add, mirrored_headers: false) }

        assert_equal :unauthorized, answer.status
        assert_nil answer.body[:result]
        assert answer.session.stateless?, "the refused session stays observable"
      end

      test "a gateway class that cannot load is a server error, not a refusal" do
        broken = -> { raise NameError, "uninitialized constant MissingGateway" }

        ActionMCP.configuration.stub(:gateway_class, broken) do
          assert_raises(NameError) { serve(call_add, mirrored_headers: false) }
        end
      end

      test "an edge skips only the header mirrors" do
        no_version = JSON_RPC::Request.new(id: 1, method: "tools/list", params: { "_meta" => {} })
        removed = JSON_RPC::Request.new(id: 2, method: "ping", params: { "_meta" => META })

        assert_equal(-32_602, serve(no_version, mirrored_headers: false).body.dig(:error, :code))
        assert_equal :not_found, serve(removed, mirrored_headers: false).status
      end

      test "the dispatched session comes back with the answer" do
        answer = serve(call_add, mirrored_headers: false)

        assert answer.session.stateless?
      end

      class RefusingGateway
        def initialize(_request); end
        def call = raise(ActionMCP::UnauthorizedError, "no")
      end

      class RefusingSessionGateway
        def initialize(_request); end
        def call = self
        def configure_session(_session) = raise(ActionMCP::UnauthorizedError, "not this session")
      end

      private

      def with_gateway(gateway_class, &)
        ActionMCP.configuration.stub(:gateway_class, gateway_class, &)
      end

      def call_add
        JSON_RPC::Request.new(id: 1, method: "tools/call",
                              params: { "name" => "add", "arguments" => { "x" => 2, "y" => 3 }, "_meta" => META })
      end

      def serve(payload, mirrored_headers: true)
        request = ActionDispatch::Request.new(Rack::MockRequest.env_for("/", method: "POST"))
        StatelessRequest.new(payload, request: request, mirrored_headers: mirrored_headers).call
      end
    end
  end
end
