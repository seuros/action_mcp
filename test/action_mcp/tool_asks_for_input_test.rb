# frozen_string_literal: true

require "test_helper"

class ToolAsksForInputTest < ActiveSupport::TestCase
  test "a tool that declares it asks for input says so" do
    assert PlanTripTool.asks_for_input?
  end

  test "consent is asked as input" do
    assert ConsentRequiredTool.asks_for_input?
  end

  test "other tools ask nothing" do
    assert_not AddTool.asks_for_input?
  end
end
