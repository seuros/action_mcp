# frozen_string_literal: true

module ActionMCP
  module Server
    module Tools
      include ResultResponse

      def send_tools_list(request_id, params = {})
        protocol_version = session.protocol_version
        progress_token = params.dig("_meta", "progressToken")

        if progress_token
          send_progress_notification(progressToken: progress_token, progress: 0,
                                     message: "Starting tools list retrieval")
        end

        page, next_cursor = paginate(callable_tools, cursor: params["cursor"])

        result = { tools: page.filter_map { |tool_class| listed_tool(tool_class, protocol_version) } }
        result[:nextCursor] = next_cursor if next_cursor

        if progress_token
          send_progress_notification(progressToken: progress_token, progress: 100,
                                     message: "Tools list retrieval complete")
        end

        send_jsonrpc_response(request_id, result: result)
      rescue Server::CursorError => e
        send_jsonrpc_error(request_id, :invalid_params, e.message)
      end

      # @param input [Hash] inputResponses and requestState of a stateless retry
      def send_tools_call(request_id, tool_name, arguments, _meta = {}, task_params = nil, input: {})
        # Find tool in session's registry
        tool_class = callable_tools.find { |t| t.tool_name == tool_name }

        unless tool_class
          Rails.logger.error "Tool not found: #{tool_name}. " \
                             "Registered tools: #{session.registered_tools.map(&:tool_name).join(', ')}"
          send_tool_not_found(request_id, tool_name)
          return
        end

        # Stateless requests ask for consent as their first input request
        if consent_missing?(tool_class, tool_name) && !session.stateless?
          send_consent_error(request_id, "Consent required for tool '#{tool_name}'")
          return
        end

        task_support = tool_task_support(tool_class)
        task_requested = !task_params.nil?

        if task_requested && !tasks_enabled?
          execute_tool_synchronously(request_id, tool_class, tool_name, arguments, _meta, input)
          return
        end

        if task_requested
          unless task_params.respond_to?(:to_h)
            send_jsonrpc_error(request_id, :invalid_params, "Task parameters must be an object")
            return
          end

          task_params = task_params.to_h

          if task_support == :forbidden
            send_jsonrpc_error(request_id, :method_not_found,
                               "Tool '#{tool_name}' does not support task-augmented execution")
            return
          end

          handle_task_augmented_tool_call(request_id, tool_name, arguments, _meta, task_params)
          return
        end

        if !task_requested && tasks_enabled? && task_support == :required
          send_jsonrpc_error(request_id, :method_not_found,
                             "Tool '#{tool_name}' requires task-augmented execution")
          return
        end

        # Standard synchronous execution
        execute_tool_synchronously(request_id, tool_class, tool_name, arguments, _meta, input)
      end

      private

      # Answers a stateless retry carries: those sealed in requestState, then the newest inputResponses entry.
      # Answers arrive only on a retry of a question this server asked, so a call without requestState starts over.
      def replayed_answers(request, input)
        return [] unless input.key?("requestState")

        answers = RequestState.unseal(input["requestState"], request: request)
        raise JSON_RPC::JsonRpcError.new(:invalid_params, message: "requestState is invalid or expired") unless answers

        responses = input["inputResponses"]
        answer = responses[input_key(answers.size)] if responses.is_a?(Hash)
        if answer && !elicit_result?(answer)
          raise JSON_RPC::JsonRpcError.new(:invalid_params,
                                           message: "inputResponses.#{input_key(answers.size)} is not an ElicitResult")
        end

        (answer ? answers + [ answer ] : answers).map(&:with_indifferent_access)
      end

      # Answers the paused request with the question it needs, and the answers so far sealed for the retry
      def send_input_required(request_id, pending, answers, request)
        require_client_elicitation_support!(:form)
        elicitation = ElicitationRequest.new(message: pending[:prompt], requested_schema: pending[:requested_schema])
        elicitation.assert_valid!

        send_jsonrpc_response(request_id, result: {
                                resultType: "input_required",
                                inputRequests: { input_key(answers.size) => { method: "elicitation/create",
                                                                              params: elicitation.to_params } },
                                requestState: RequestState.seal(answers, request: request)
                              })
      rescue UnsupportedElicitationError
        send_jsonrpc_response(request_id, error: JSON_RPC::JsonRpcError.new(
          :missing_required_client_capability, data: { requiredCapabilities: { elicitation: { form: {} } } }
        ))
      end

      def input_key(index) = "input_#{index}"

      def consent_missing?(tool_class, tool_name)
        tool_class.requires_consent? && !session.consent_granted_for?(tool_name)
      end

      def consent_request(tool_name)
        { prompt: "Allow the tool '#{tool_name}' to run?", requested_schema: { type: "object", properties: {} } }
      end

      def send_consent_error(request_id, message)
        send_jsonrpc_response(request_id, error: { code: -32_002, message: message })
      end

      # The user's refusal is the tool's outcome, not a protocol error
      def send_consent_declined(request_id, tool_name)
        send_jsonrpc_response(request_id, result: {
                                content: [ { type: "text", text: "Consent declined for tool '#{tool_name}'" } ],
                                isError: true
                              })
      end

      def elicit_result?(answer)
        answer.is_a?(Hash) && %w[accept decline cancel].include?(answer["action"]) &&
          (answer["content"].nil? || answer["content"].is_a?(Hash))
      end

      # Stateless requests reach no tasks, so tools that require one are left out
      def callable_tools
        return session.registered_tools unless session.stateless?

        session.registered_tools.reject { |tool_class| tool_task_support(tool_class) == :required }
      end

      # A tool whose schema procs fail is reported and left out of the listing.
      def listed_tool(tool_class, protocol_version)
        tool_class.to_h(protocol_version: protocol_version, session: session)
      rescue SchemaResolutionError => e
        Rails.error.report(e, handled: true, severity: :error, context: { tool: tool_class.tool_name })
        nil
      end

      def send_tool_not_found(request_id, tool_name)
        send_jsonrpc_error(request_id, :invalid_params,
                           "Tool '#{tool_name}' not found or not registered for this session")
      end

      def execute_tool_synchronously(request_id, tool_class, tool_name, arguments, _meta, input = {})
        begin
          # Create tool and set execution context with request info
          tool = tool_class.from_wire(arguments)
          tool.with_context({
                              session: session,
                              request: {
                                params: {
                                  name: tool_name,
                                  arguments: arguments,
                                  _meta: _meta
                                }
                              }
                            })

          if session.stateless?
            ask_consent = consent_missing?(tool_class, tool_name)
            request = RequestState.request(method: "tools/call", name: tool_name, arguments: arguments,
                                           consent: ask_consent)
            answers = replayed_answers(request, input)
          end
          tool_answers = answers
          if ask_consent
            consent, *tool_answers = answers
            return send_input_required(request_id, consent_request(tool_name), answers, request) unless consent
            return send_consent_declined(request_id, tool_name) unless consent[:action] == "accept"
          end
          tool.replayed_inputs = tool_answers

          result = DevReloader.wrap { tool.call }
          return send_input_required(request_id, tool.pending_input, answers, request) if tool.pending_input

          # Tool execution errors travel as results; only protocol errors become JSON-RPC errors
          send_result_response(request_id, ToolResult.normalize(result))
        rescue JSON_RPC::JsonRpcError => e
          send_jsonrpc_response(request_id, error: e)
        rescue ArgumentError => e
          send_jsonrpc_response(request_id, result: ToolResult.execution_error(e.message).to_h)
        rescue ActiveModel::UnknownAttributeError => e
          send_jsonrpc_response(request_id, result: ToolResult.execution_error(e.message).to_h)
        rescue SchemaResolutionError => e
          # Unlisted for this caller, so it answers like an unknown tool.
          Rails.error.report(e, handled: true, severity: :error, context: { tool: tool_name })
          send_tool_not_found(request_id, tool_name)
        rescue StandardError => e
          # Log the actual error for debugging
          Rails.logger.error "Tool execution error: #{e.class} - #{e.message}"
          Rails.logger.error e.backtrace.join("\n")
          send_jsonrpc_error(request_id, :internal_error, "An unexpected error occurred.")
        end
      end

      # Handle task-augmented tool calls per MCP 2025-11-25 specification
      # Creates a Task record and executes the tool asynchronously
      def handle_task_augmented_tool_call(request_id, tool_name, arguments, _meta, task_params)
        # Extract task configuration
        ttl = task_params["ttl"] || task_params[:ttl] || 60_000

        # Create task record
        task = session.tasks.create!(
          request_method: "tools/call",
          request_name: tool_name,
          request_params: {
            name: tool_name,
            arguments: arguments,
            task: task_params,
            _meta: _meta
          },
          ttl: ttl
        )
        request_meta = task.request_meta_with_related_task(_meta)
        task.update!(
          request_params: {
            name: tool_name,
            arguments: arguments,
            task: task_params,
            _meta: request_meta
          }
        )

        # Return CreateTaskResult immediately
        send_jsonrpc_response(request_id, result: task.to_create_task_result)

        # Execute tool asynchronously via ActiveJob
        ToolExecutionJob.perform_later(task.id, tool_name, arguments, request_meta)
      rescue StandardError => e
        Rails.logger.error "Failed to create task: #{e.class} - #{e.message}"
        send_jsonrpc_error(request_id, :internal_error, "Failed to create task")
      end

      def tasks_enabled?
        return false unless session.protocol_version == "2025-11-25"

        capabilities = (session.server_capabilities || {}).with_indifferent_access
        capabilities.dig(:tasks, :requests, :tools, :call).is_a?(Hash)
      end

      def tool_task_support(tool_class)
        return :forbidden unless tool_class.respond_to?(:task_support)

        (tool_class.task_support || :forbidden).to_sym
      end
    end
  end
end
