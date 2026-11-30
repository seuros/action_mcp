# frozen_string_literal: true

require "test_helper"

class ToolAnnotationsTest < ActiveSupport::TestCase
  test "read_only annotation is mapped to readOnlyHint in tool schema" do
    tool_class = ExplosiveTool
    assert_equal true, tool_class._annotations["readOnlyHint"], "readOnlyHint should be set to true"

    tool_hash = tool_class.to_h
    assert_includes tool_hash[:annotations].keys, "readOnlyHint"
    assert_equal true, tool_hash[:annotations]["readOnlyHint"]
  end

  test "destructive annotation is mapped to destructiveHint in tool schema" do
    tool_class = AddSessionTool
    assert_equal true, tool_class._annotations["destructiveHint"], "destructiveHint should be set to true"

    tool_hash = tool_class.to_h
    assert_includes tool_hash[:annotations].keys, "destructiveHint"
    assert_equal true, tool_hash[:annotations]["destructiveHint"]
  end

  test "idempotent annotation is mapped to idempotentHint in tool schema" do
    tool_class = NumericArrayTool
    assert_equal true, tool_class._annotations["idempotentHint"], "idempotentHint should be set to true"

    tool_hash = tool_class.to_h
    assert_includes tool_hash[:annotations].keys, "idempotentHint"
    assert_equal true, tool_hash[:annotations]["idempotentHint"]
  end

  test "open_world annotation is mapped to openWorldHint in tool schema" do
    tool_class = ChecksumCheckerTool
    assert_equal true, tool_class._annotations["openWorldHint"], "openWorldHint should be set to true"

    tool_hash = tool_class.to_h
    assert_includes tool_hash[:annotations].keys, "openWorldHint"
    assert_equal true, tool_hash[:annotations]["openWorldHint"]
  end

  test "title annotation is included in tool schema" do
    tool_class = ExplosiveTool
    assert_equal "Explosive Tool", tool_class._annotations["title"], "title should be 'Explosive Tool'"

    tool_hash = tool_class.to_h
    assert_includes tool_hash[:annotations].keys, "title"
    assert_equal "Explosive Tool", tool_hash[:annotations]["title"]
  end

  test "tools can have multiple annotations" do
    tool_hash = ChecksumCheckerTool.to_h

    assert_includes tool_hash[:annotations].keys, "readOnlyHint"
    assert_includes tool_hash[:annotations].keys, "idempotentHint"
    assert_includes tool_hash[:annotations].keys, "openWorldHint"
    assert_includes tool_hash[:annotations].keys, "title"

    assert_equal true, tool_hash[:annotations]["readOnlyHint"]
    assert_equal true, tool_hash[:annotations]["idempotentHint"]
    assert_equal true, tool_hash[:annotations]["openWorldHint"]
    assert_equal "Checksum Checker", tool_hash[:annotations]["title"]
  end
end
