# frozen_string_literal: true

require "test_helper"
require "open3"

class ActionMCP::BootTest < ActiveSupport::TestCase
  test "the gem loads in a fresh process" do
    script = 'require "action_mcp"; print ActionMCP.configuration.request_state_ttl.to_i'
    output, status = Open3.capture2e(RbConfig.ruby, "-rbundler/setup", "-Ilib", "-e", script,
                                     chdir: File.expand_path("../..", __dir__))

    assert status.success?, output
    assert_equal "600", output.lines.last
  end

  test "the replaced version constants remain as deprecated stateful aliases" do
    previous = Warning[:deprecated]
    Warning[:deprecated] = true
    assert_output(nil, /deprecated/) do
      assert_equal ActionMCP::STATEFUL_VERSIONS, ActionMCP::SUPPORTED_VERSIONS
      assert_equal ActionMCP::DEFAULT_PROTOCOL_VERSION, ActionMCP::LATEST_VERSION
    end
  ensure
    Warning[:deprecated] = previous
  end
end
