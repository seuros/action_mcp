# frozen_string_literal: true

require "test_helper"

class StatelessInputTest < ActionDispatch::IntegrationTest
  ELICITING = { "elicitation" => { "form" => {} } }.freeze

  test "a stateless tool asks for input and finishes on the retries" do
    first = call_trip
    assert_equal "input_required", first["resultType"]
    assert_equal "Where to?", first.dig("inputRequests", "input_0", "params", "message")
    assert_equal "elicitation/create", first.dig("inputRequests", "input_0", "method")
    assert_equal "form", first.dig("inputRequests", "input_0", "params", "mode")

    second = call_trip(state: first["requestState"], answers: { input_0: accept(city: "Kyoto") })
    assert_equal "input_required", second["resultType"]
    assert_equal "How many travelers?", second.dig("inputRequests", "input_1", "params", "message")

    done = call_trip(state: second["requestState"], answers: { input_1: accept(travelers: 2) })
    assert_equal "complete", done["resultType"]
    assert_equal "Trip to Kyoto for 2", done.dig("content", 0, "text")
  end

  test "a declined answer reaches the tool" do
    first = call_trip

    done = call_trip(state: first["requestState"], answers: { input_0: { action: "decline" } })

    assert_equal "Trip cancelled", done.dig("content", 0, "text")
  end

  test "a retry without the answer asks again" do
    first = call_trip

    again = call_trip(state: first["requestState"])

    assert_equal "input_required", again["resultType"]
    assert_equal "Where to?", again.dig("inputRequests", "input_0", "params", "message")
  end

  test "a client that cannot answer elicitations is told which capability is missing" do
    call_trip(capabilities: {})

    assert_response :bad_request
    error = response.parsed_body["error"]
    assert_equal(-32_021, error["code"])
    assert_equal({ "elicitation" => { "form" => {} } }, error.dig("data", "requiredCapabilities"))
  end

  test "tampered requestState is rejected" do
    first = call_trip

    call_trip(state: "#{first['requestState']}x", answers: { input_0: accept(city: "Oslo") })

    assert_equal(-32_602, response.parsed_body.dig("error", "code"))
  end

  test "expired requestState is rejected" do
    first = call_trip

    travel ActionMCP.configuration.request_state_ttl + 1.second do
      call_trip(state: first["requestState"], answers: { input_0: accept(city: "Oslo") })
    end

    assert_equal(-32_602, response.parsed_body.dig("error", "code"))
  end

  test "an answer that is not an ElicitResult is rejected" do
    first = call_trip

    call_trip(state: first["requestState"], answers: { input_0: { action: "maybe" } })

    assert_equal(-32_602, response.parsed_body.dig("error", "code"))
  end

  test "a tool that needs consent asks for it first" do
    first = call_tool("consent_required", { input: "hi" })
    assert_equal "input_required", first["resultType"]
    assert_equal "Allow the tool 'consent_required' to run?", first.dig("inputRequests", "input_0", "params", "message")

    done = call_tool("consent_required", { input: "hi" }, state: first["requestState"], answers: { input_0: accept })
    assert_equal "Processed input: hi", done.dig("content", 0, "text")
  end

  test "declined consent does not run the tool" do
    first = call_tool("consent_required", { input: "hi" })

    declined = call_tool("consent_required", { input: "hi" },
                         state: first["requestState"], answers: { input_0: { action: "decline" } })

    assert declined["isError"]
    assert_equal "Consent declined for tool 'consent_required'", declined.dig("content", 0, "text")
  end

  test "an answer without requestState is not taken as consent" do
    again = call_tool("consent_required", { input: "hi" }, answers: { input_0: accept })

    assert_equal "input_required", again["resultType"]
    assert_equal "Allow the tool 'consent_required' to run?", again.dig("inputRequests", "input_0", "params", "message")
  end

  test "an accepted answer must match the requested schema" do
    consent = call_tool("book_flight")
    seat = call_tool("book_flight", state: consent["requestState"], answers: { input_0: accept })

    done = call_tool("book_flight", state: seat["requestState"], answers: { input_1: accept })

    assert done["isError"]
    assert_equal "The answer does not match the requested schema", done.dig("content", 0, "text")
  end

  test "the tool's own questions follow consent and see only their answers" do
    consent = call_tool("book_flight")
    seat = call_tool("book_flight", state: consent["requestState"], answers: { input_0: accept })
    assert_equal "Which seat?", seat.dig("inputRequests", "input_1", "params", "message")

    done = call_tool("book_flight", state: seat["requestState"], answers: { input_1: accept(seat: "12A") })
    assert_equal "Booked seat 12A", done.dig("content", 0, "text")
  end

  test "consent is not carried to other arguments" do
    first = call_tool("consent_required", { input: "hi" })
    granted = call_tool("consent_required", { input: "hi" }, state: first["requestState"], answers: { input_0: accept })
    assert_equal "complete", granted["resultType"]

    call_tool("consent_required", { input: "rm -rf" }, state: first["requestState"], answers: { input_0: accept })

    assert_equal(-32_602, response.parsed_body.dig("error", "code"))
  end

  private

  def call_trip(...) = call_tool("plan_trip", ...)

  def call_tool(name, arguments = {}, state: nil, answers: nil, capabilities: ELICITING)
    params = { name: name, arguments: arguments, requestState: state, inputResponses: answers }.compact
    stateless_post("tools/call", params, meta: stateless_meta(capabilities: capabilities))
    response.parsed_body["result"]
  end

  def accept(**content) = { action: "accept", content: content }
end
