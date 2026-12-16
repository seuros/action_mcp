# frozen_string_literal: true

module ActionMCP
  module Server
    # requestState of a stateless multi round-trip request: the answers gathered so far,
    # encrypted and bound to the caller, the request it was issued for, and an expiry.
    module RequestState
      KEY_PURPOSE = "action_mcp/request_state/v1"

      module_function

      # The request a state is bound to; the caller is read now, while the gateway's identity is current.
      # consent: whether the first question is the consent prompt, so an answer cannot change meaning between rounds
      def request(method:, name:, arguments:, consent: false)
        { principal: principal, method: method, name: name, arguments: arguments, consent: consent }
      end

      # @param answers [Array<Hash>] client answers, in request order
      # @param request [Hash] built by .request
      # @return [String]
      def seal(answers, request:)
        encryptor.encrypt_and_sign({ "answers" => answers }, purpose: binding_for(request),
                                                             expires_in: ActionMCP.configuration.request_state_ttl)
      end

      # @return [Array<Hash>, nil] the answers, or nil for state that is forged, expired or issued elsewhere
      def unseal(token, request:)
        return unless token.is_a?(String)

        payload = encryptor.decrypt_and_verify(token, purpose: binding_for(request))
        payload["answers"] if payload.is_a?(Hash) && payload["answers"].is_a?(Array)
      rescue ActiveSupport::MessageEncryptor::InvalidMessage
        nil
      end

      # Every identity the gateway authenticated, as sorted name/value pairs
      def principal
        identities = ActionMCP::Current.gateway&.identities || { user: ActionMCP::Current.user }
        identities.compact.map { |name, value| [ name.to_s, identity(value) ] }.sort
      end

      # JSON scalars bind as themselves (1 and "1" differ) and objects as tagged arrays, which no scalar matches.
      # An identity with no stable form fails closed.
      def identity(value)
        case value
        when String, Integer, Float, true, false then value
        else
          return [ "gid", value.to_global_id.to_s ] if value.respond_to?(:to_global_id)
          return [ "record", value.class.name, identity(value.id) ] if value.respond_to?(:id)

          [ "object", value.class.name, value.to_s ]
        end
      end

      def binding_for(request)
        Digest::SHA256.hexdigest(JSON.generate([ request[:principal], request[:method], request[:name],
                                                 canonical(request[:arguments] || {}), request[:consent] ]))
      end

      def canonical(value)
        case value
        when Hash then value.to_h { |key, item| [ key.to_s, canonical(item) ] }.sort.to_h
        when Array then value.map { canonical(it) }
        else value
        end
      end

      def encryptor
        key = Rails.application.key_generator.generate_key(KEY_PURPOSE, ActiveSupport::MessageEncryptor.key_len)
        ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm", serializer: JSON)
      end
    end
  end
end
