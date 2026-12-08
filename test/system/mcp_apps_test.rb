# frozen_string_literal: true

require "application_system_test_case"

class MCPAppsTest < ApplicationSystemTestCase
  test "index lists every tool with a UI view" do
    visit mcp_apps_path

    %w[color_palette widget_lab weather renders_ui_demo].each { |tool| assert_link tool }
  end

  test "color_palette view connects and renders swatches" do
    visit mcp_app_path("color_palette")

    assert_host_connected
    within_frame("view") do
      assert_selector "#theme", text: /calm ocean/i
      assert_selector ".swatch", count: 5
    end
  end

  test "widget_lab view renders the tool result" do
    visit mcp_app_path("widget_lab", arguments: { message: "bridge is alive" })

    assert_host_connected
    within_frame("view") do
      assert_selector "#status", text: "ok"
      assert_selector "#message", text: "bridge is alive"
    end
  end

  test "weather view renders current conditions" do
    visit mcp_app_path("weather")

    assert_host_connected
    within_frame("view") { assert_no_selector "#temp", text: "--" }
  end

  test "renders_ui_demo panel reports connected" do
    visit mcp_app_path("renders_ui_demo")

    assert_host_connected
    within_frame("view") do
      assert_selector "#status", text: "connected"
      assert_selector "#echo", text: "renders_ui_demo panel is live"
    end
  end

  private

  def assert_host_connected
    assert_selector "#host-status", text: "connected"
  end
end
