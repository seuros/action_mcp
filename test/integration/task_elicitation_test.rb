# frozen_string_literal: true

require "test_helper"

class TaskElicitationTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  fixtures :action_mcp_sessions

  setup do
    @original_session_store_type = ActionMCP.configuration.server_session_store_type
    @original_tasks_enabled = ActionMCP.configuration.tasks_enabled
    ActionMCP.configuration.server_session_store_type = :active_record
    ActionMCP.configuration.tasks_enabled = true
    ActionMCP::Server.instance_variable_set(:@session_store, nil)

    @session = action_mcp_sessions(:task_master_session)
    @session.update!(client_capabilities: { elicitation: { form: {} } })
    @session.register_tool(PlanTripTool)
    @session.save!
  end

  teardown do
    ActionMCP.configuration.server_session_store_type = @original_session_store_type
    ActionMCP.configuration.tasks_enabled = @original_tasks_enabled
    ActionMCP::Server.instance_variable_set(:@session_store, nil)
  end

  test "accepted answers resume the task until it completes" do
    task = start_trip

    elicitation = last_elicitation
    assert_equal "input_required", task.reload.status
    assert_equal "Where to?", elicitation.dig("params", "message")
    assert_equal task.id, elicitation.dig("params", "_meta", "io.modelcontextprotocol/related-task", "taskId")

    answer(elicitation, action: "accept", content: { city: "Kyoto" })
    assert_equal "working", task.reload.status
    perform_enqueued_jobs

    second = last_elicitation
    assert_equal "input_required", task.reload.status
    assert_equal "How many travelers?", second.dig("params", "message")
    refute_equal elicitation["id"], second["id"]

    answer(second, action: "accept", content: { travelers: 2 })
    perform_enqueued_jobs

    assert_equal "completed", task.reload.status
    assert_equal "Trip to Kyoto for 2", task.result_payload.dig("content", 0, "text")
  end

  test "a declined answer reaches the tool" do
    task = start_trip

    answer(last_elicitation, action: "decline")
    perform_enqueued_jobs

    assert_equal "completed", task.reload.status
    assert_equal "Trip cancelled", task.result_payload.dig("content", 0, "text")
  end

  test "an error response fails the task" do
    task = start_trip

    mcp_send({ jsonrpc: "2.0", id: last_elicitation["id"], error: { code: -32_603, message: "user went away" } },
             session_id: @session.id, protocol_version: "2025-11-25")

    assert_response :accepted
    assert_equal "failed", task.reload.status
    assert_equal "Elicitation failed: user went away", task.status_message
    assert_no_enqueued_jobs
  end

  test "a response to an unknown request leaves the task waiting" do
    task = start_trip

    mcp_send({ jsonrpc: "2.0", id: "not-an-elicitation", result: { action: "accept", content: { city: "Oslo" } } },
             session_id: @session.id, protocol_version: "2025-11-25")

    assert_equal "input_required", task.reload.status
    assert_no_enqueued_jobs
  end

  test "request_input! outside a task reports a tool error" do
    mcp_post("tools/call", { name: "plan_trip", arguments: {} },
             id: "sync-trip", session_id: @session.id, protocol_version: "2025-11-25")

    result = response.parsed_body["result"]
    assert result["isError"]
    assert_equal "request_input! requires a task or a stateless request", result.dig("content", 0, "text")
  end

  private

  def start_trip
    mcp_post("tools/call", { name: "plan_trip", arguments: {}, task: { ttl: 60_000 } },
             id: "trip-#{SecureRandom.hex(4)}", session_id: @session.id, protocol_version: "2025-11-25")
    task_id = response.parsed_body.dig("result", "task", "taskId")
    assert task_id, "Expected CreateTaskResult, got: #{response.parsed_body.inspect}"

    perform_enqueued_jobs
    @session.tasks.find(task_id)
  end

  def last_elicitation
    @session.messages.order(:created_at).map(&:data).select { it["method"] == "elicitation/create" }.last
  end

  def answer(elicitation, **result)
    mcp_send({ jsonrpc: "2.0", id: elicitation["id"], result: result },
             session_id: @session.id, protocol_version: "2025-11-25")
    assert_response :accepted
  end
end
