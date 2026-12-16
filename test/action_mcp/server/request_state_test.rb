# frozen_string_literal: true

require "test_helper"

module ActionMCP
  module Server
    class RequestStateTest < ActiveSupport::TestCase
      REQUEST = RequestState.request(method: "tools/call", name: "plan_trip",
                                     arguments: { "a" => 1, "b" => [ 2 ] }).freeze
      ANSWERS = [ { "action" => "accept", "content" => { "city" => "Kyoto" } } ].freeze
      Caller = Data.define(:id)
      Gatekeeper = Data.define(:identities)

      teardown { Current.reset }

      test "answers come back for the same caller and request" do
        token = RequestState.seal(ANSWERS, request: REQUEST)

        assert_equal ANSWERS, RequestState.unseal(token, request: REQUEST)
      end

      test "argument order does not change the binding" do
        token = RequestState.seal(ANSWERS, request: REQUEST)
        reordered = REQUEST.merge(arguments: { "b" => [ 2 ], "a" => 1 })

        assert_equal ANSWERS, RequestState.unseal(token, request: reordered)
      end

      test "state is bound to the request's arguments and name" do
        token = RequestState.seal(ANSWERS, request: REQUEST)

        assert_nil RequestState.unseal(token, request: REQUEST.merge(arguments: { "a" => 2 }))
        assert_nil RequestState.unseal(token, request: REQUEST.merge(name: "other_tool"))
      end

      test "state is bound to the caller" do
        Current.user = Caller.new(id: 1)
        token = RequestState.seal(ANSWERS, request: caller_request)
        Current.user = Caller.new(id: 2)

        assert_nil RequestState.unseal(token, request: caller_request)
      end

      test "state is bound to every identity the gateway authenticated" do
        Current.gateway = Gatekeeper.new(identities: { account: Caller.new(id: 1) })
        token = RequestState.seal(ANSWERS, request: caller_request)
        Current.gateway = Gatekeeper.new(identities: { account: Caller.new(id: 2) })

        assert_nil RequestState.unseal(token, request: caller_request)
      end

      test "identities keep their type" do
        Current.gateway = Gatekeeper.new(identities: { account: 1 })
        token = RequestState.seal(ANSWERS, request: caller_request)
        Current.gateway = Gatekeeper.new(identities: { account: "1" })

        assert_nil RequestState.unseal(token, request: caller_request)
      end

      test "an object identity never matches a string spelled like it" do
        Current.gateway = Gatekeeper.new(identities: { account: Caller.new(id: 7) })
        token = RequestState.seal(ANSWERS, request: caller_request)
        Current.gateway = Gatekeeper.new(identities: { account: "#{Caller.name}:7" })

        assert_nil RequestState.unseal(token, request: caller_request)
      end

      test "an answer to a tool question cannot become consent" do
        token = RequestState.seal(ANSWERS, request: REQUEST)

        assert_nil RequestState.unseal(token, request: REQUEST.merge(consent: true))
      end

      test "the caller is read when the request is built" do
        Current.user = Caller.new(id: 1)
        request = caller_request
        Current.reset
        token = RequestState.seal(ANSWERS, request: request)

        Current.user = Caller.new(id: 1)
        assert_equal ANSWERS, RequestState.unseal(token, request: caller_request)
      end

      test "state expires" do
        token = RequestState.seal(ANSWERS, request: REQUEST)

        travel ActionMCP.configuration.request_state_ttl + 1.second do
          assert_nil RequestState.unseal(token, request: REQUEST)
        end
      end

      test "garbage is not state" do
        assert_nil RequestState.unseal("not-a-token", request: REQUEST)
        assert_nil RequestState.unseal(nil, request: REQUEST)
      end

      private

      def caller_request
        RequestState.request(**REQUEST.slice(:method, :name, :arguments))
      end
    end
  end
end
