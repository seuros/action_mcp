# frozen_string_literal: true

# Minimal MCP Apps host: runs a tool and embeds its ui:// view in an iframe.
class MCPAppsController < ApplicationController
  SAMPLE_ARGUMENTS = {
    "color_palette" => { "theme" => "calm ocean" },
    "widget_lab" => { "message" => "Hello from the dummy host" },
    "weather" => { "location" => "Casablanca" }
  }.freeze

  def index
    @tools = ActionMCP::ToolsRegistry.items.values.select { |tool| ui_template_for(tool) }
  end

  def show
    @tool = ActionMCP::ToolsRegistry.find(params[:id])
    template = ui_template_for(@tool) or raise ActionController::RoutingError, "#{params[:id]} has no UI view"

    arguments = SAMPLE_ARGUMENTS.fetch(@tool.tool_name, {}).merge(params.fetch(:arguments, {}).to_unsafe_h)
    @tool_result = ActionMCP::ToolsRegistry.tool_call(@tool.tool_name, arguments).to_h
    @view_html = template.process(@tool.ui_resource_uri).call.contents.first.text.to_str
  rescue ActionMCP::RegistryBase::NotFound
    raise ActionController::RoutingError, "Unknown tool #{params[:id]}"
  end

  private

  def ui_template_for(tool)
    uri = tool.ui_resource_uri
    uri && ActionMCP::ResourceTemplatesRegistry.find_template_for_uri(uri)
  end
end
