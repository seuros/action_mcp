# frozen_string_literal: true

require "test_helper"

class StatelessProtocolTest < ActionDispatch::IntegrationTest
  SERVER_INFO = "io.modelcontextprotocol/serverInfo"

  test "server/discover advertises stateless versions and what a stateless server serves" do
    stateless_post("server/discover")

    assert_response :ok
    result = response.parsed_body["result"]
    assert_equal %w[2026-07-28 2025-11-25], result["supportedVersions"]
    assert_equal "complete", result["resultType"]
    assert_equal "ActionMCP Dummy", result.dig("_meta", SERVER_INFO, "name")
    assert_equal 0, result["ttlMs"]
    assert_equal "private", result["cacheScope"]
    assert_equal({}, result.dig("capabilities", "tools"))
    assert_not result["capabilities"].key?("logging")
    assert_not result["capabilities"].key?("tasks")
  end

  test "a stateless request opens no session" do
    assert_no_difference -> { ActionMCP::Session.count } do
      stateless_post("tools/call", { name: "add", arguments: { x: 2, y: 3 } })
    end

    assert_response :ok
    assert_nil response.headers["Mcp-Session-Id"]
    result = response.parsed_body["result"]
    assert_equal "complete", result["resultType"]
    assert_equal "5.0", result.dig("content", 0, "text")
    assert_equal "ActionMCP Dummy", result.dig("_meta", SERVER_INFO, "name")
  end

  test "tools/list leaves out tools that need a task and carries a cache hint" do
    stateless_post("tools/list")

    result = response.parsed_body["result"]
    tools = result["tools"].index_by { it["name"] }
    assert_not tools.key?("required_task_demo")
    assert_not tools["async_calculator"].key?("execution")
    assert_equal "complete", result["resultType"]
    assert_equal 0, result["ttlMs"]
  end

  test "a tool that needs a task cannot be called" do
    stateless_post("tools/call", { name: "required_task_demo", arguments: {} })

    assert_response :ok
    assert response.parsed_body["error"], "Expected tool not found, got: #{response.parsed_body.inspect}"
  end

  test "an MCP-Protocol-Version header that disagrees with _meta is a header mismatch" do
    stateless_post("tools/list", headers: { "MCP-Protocol-Version" => "2025-11-25" })

    assert_error :bad_request, -32_020
  end

  test "a missing MCP-Protocol-Version header is a header mismatch" do
    stateless_post("tools/list", headers: { "MCP-Protocol-Version" => nil })

    assert_error :bad_request, -32_020
  end

  test "Mcp-Method must name the request method" do
    stateless_post("tools/list", headers: { "Mcp-Method" => "prompts/list" })

    assert_error :bad_request, -32_020
  end

  test "Mcp-Name must name the tool" do
    stateless_post("tools/call", { name: "add", arguments: { x: 1, y: 1 } }, headers: { "Mcp-Name" => "subtract" })

    assert_error :bad_request, -32_020
  end

  test "a base64 Mcp-Name is decoded before it is compared" do
    stateless_post("tools/call", { name: "add", arguments: { x: 1, y: 1 } },
                   headers: { "Mcp-Name" => "=?base64?#{Base64.strict_encode64('add')}?=" })

    assert_response :ok
    assert_equal "2.0", response.parsed_body.dig("result", "content", 0, "text")
  end

  test "an unsupported version lists the supported ones" do
    stateless_post("tools/list", meta: stateless_meta(version: "2099-01-01"))

    error = assert_error :bad_request, -32_022
    assert_equal({ "supported" => %w[2026-07-28 2025-11-25], "requested" => "2099-01-01" }, error["data"])
  end

  test "client capabilities are required" do
    stateless_post("tools/list", meta: stateless_meta(capabilities: nil))

    assert_error :bad_request, -32_602
  end

  test "methods stateless MCP removed are not found" do
    %w[ping logging/setLevel resources/subscribe tasks/list].each do |method|
      stateless_post(method)

      assert_error :not_found, -32_601
    end
  end

  test "a missing resource is invalid params" do
    stateless_post("resources/read", { uri: "nothing://missing" })

    assert_error :ok, -32_602
  end

  test "notifications are accepted" do
    mcp_send({ jsonrpc: "2.0", method: "notifications/cancelled",
               params: { requestId: "r-1", _meta: stateless_meta } },
             headers: { "MCP-Protocol-Version" => STATELESS_VERSION, "Mcp-Method" => "notifications/cancelled" })

    assert_response :accepted
  end

  test "per-request _meta is served statelessly even beside a session header" do
    stateless_post("tools/list", headers: { "Mcp-Session-Id" => "no-such-session" })

    assert_response :ok
    assert_equal "complete", response.parsed_body.dig("result", "resultType")
  end

  test "a stateless version header beside a session header stays stateful" do
    mcp_send({ jsonrpc: "2.0", id: 1, method: "tools/list" },
             headers: { "MCP-Protocol-Version" => STATELESS_VERSION, "Mcp-Session-Id" => "no-such-session" })

    assert_response :not_found
  end

  test "a missing Mcp-Name is a header mismatch even when the body names nothing" do
    stateless_post("tools/call", { arguments: {} }, headers: { "Mcp-Name" => nil })

    assert_error :bad_request, -32_020
  end

  test "a non-ASCII Mcp-Name must be base64 encoded" do
    stateless_post("tools/call", { name: "café", arguments: {} }, headers: { "Mcp-Name" => "café" })

    assert_error :bad_request, -32_020
  end

  test "a plain Mcp-Name with edge whitespace must be base64 encoded" do
    stateless_post("tools/call", { name: " add", arguments: {} }, headers: { "Mcp-Name" => " add" })

    assert_error :bad_request, -32_020
  end

  test "malformed base64 in Mcp-Name is a header mismatch" do
    stateless_post("tools/call", { name: "add", arguments: {} }, headers: { "Mcp-Name" => "=?base64?not base64!?=" })

    assert_error :bad_request, -32_020
  end

  test "base64 that is not UTF-8 is a header mismatch" do
    stateless_post("tools/call", { name: "add", arguments: {} },
                   headers: { "Mcp-Name" => "=?base64?#{Base64.strict_encode64("\xFF\xFE".b)}?=" })

    assert_error :bad_request, -32_020
  end

  test "a base64 Mcp-Name carries UTF-8" do
    stateless_post("tools/call", { name: "café", arguments: {} },
                   headers: { "Mcp-Name" => "=?base64?#{Base64.strict_encode64('café')}?=" })

    assert_response :ok
    assert_not_equal(-32_020, response.parsed_body.dig("error", "code"))
  end

  test "a response posted without a session is rejected, not a server error" do
    mcp_send({ jsonrpc: "2.0", id: 1, result: {} })

    assert_includes 400..499, response.status
  end

  private

  def assert_error(status, code)
    assert_response status
    error = response.parsed_body["error"]
    assert error, "Expected error #{code}, got: #{response.parsed_body.inspect}"
    assert_equal code, error["code"]
    error
  end
end
