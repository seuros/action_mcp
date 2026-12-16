# frozen_string_literal: true

module ActionMCP
  module Server
    class JsonRpcHandler < JsonRpcHandlerBase
      include Handlers::ResourceHandler
      include Handlers::ToolHandler
      include Handlers::PromptHandler
      include Handlers::LoggingHandler
      include Handlers::TaskHandler
      include ErrorHandling
      include ErrorAware

      # Handle server-specific methods
      # @param request [JSON_RPC::Request, JSON_RPC::Notification, JSON_RPC::Response]
      def call(request)
        read(request.to_h)

        case request
        when JSON_RPC::Request
          handle_request(request)
        when JSON_RPC::Notification
          handle_notification(request)
        when JSON_RPC::Response
          handle_response(request)
        end
      end

      private

      def handle_request(request)
        id = request.id
        rpc_method = request.method
        params = request.params

        with_error_handling(id) do
          common_result = handle_common_methods(rpc_method, id, params)
          if common_result
            common_result
          else
            route_to_handler(rpc_method, id, params)
            # In return mode, get the last response that was collected
            transport.messaging_mode == :return ? transport.get_last_response : nil
          end
        end
      end

      def route_to_handler(rpc_method, id, params)
        case rpc_method
        when Methods::INITIALIZE
          handle_initialize(id, params)
        when %r{^prompts/}
          process_prompts(rpc_method, id, params)
        when %r{^resources/}
          process_resources(rpc_method, id, params)
        when %r{^tools/}
          process_tools(rpc_method, id, params)
        when %r{^tasks/}
          process_tasks(rpc_method, id, params)
        when Methods::COMPLETION_COMPLETE
          process_completion_complete(id, params)
        when Methods::LOGGING_SET_LEVEL
          handle_logging_set_level(id, params)
        else
          process_custom_method(rpc_method, id, params)
        end
      end

      def process_custom_method(rpc_method, id, params)
        handler = ActionMCP.configuration.custom_methods[rpc_method]
        raise JSON_RPC::JsonRpcError.new(:method_not_found, message: "Method not found: #{rpc_method}") unless handler

        result = begin
          handler.call(params || {}, transport.session)
        rescue JSON_RPC::JsonRpcError
          raise
        rescue StandardError => e
          Rails.error.report(e, handled: true, severity: :error, context: { rpc_method: rpc_method })
          raise JSON_RPC::JsonRpcError.new(:internal_error, message: "Error while handling #{rpc_method}")
        end

        transport.send_jsonrpc_response(id, result: result)
      end

      def handle_initialize(id, params)
        transport.send_capabilities(id, params)
      end

      def handle_notification(notification)
        method_name = notification.method.to_s
        params = notification.params || {}

        process_notifications(method_name, params)
        # Notifications don't expect a response
        nil
      end

      # Client responses answer server-issued requests; an elicitation answer
      # resumes the task waiting on it.
      def handle_response(response)
        Rails.logger.debug("Received response: #{response.inspect}")
        task = task_awaiting_response(response.id)
        return unless task

        if response.error
          task.reject_input!(response.id, response.error)
        else
          task.receive_input!(response.id, response.result)
        end
        nil
      end

      def task_awaiting_response(request_id)
        session = transport.session
        return unless request_id && session.respond_to?(:tasks)

        session.tasks.with_status(:input_required).find { it.pending_input_request_id == request_id.to_s }
      end

      def process_completion_complete(id, params)
        transport.send_completion_complete(id, params)
      end

      def process_notifications(rpc_method, params)
        case rpc_method
        when Methods::NOTIFICATIONS_INITIALIZED
          unless transport.initialize!
            raise JSON_RPC::JsonRpcError.new(:invalid_request, message: "Session is not awaiting initialization")
          end
        when Methods::NOTIFICATIONS_ROOTS_LIST_CHANGED
          transport.refresh_roots_list
        else
          super
        end
      end

      def build_response_payload(response)
        {
          jsonrpc: "2.0",
          id: response.id,
          result: response.result
        }
      end
    end
  end
end
