# frozen_string_literal: true

require "test_helper"
require "rails/generators"
require "generators/action_mcp/install/install_generator"

class InstallGeneratorTest < Rails::Generators::TestCase
  tests ActionMCP::Generators::InstallGenerator
  include GeneratorTestDestination

  test "generator creates application prompt file" do
    run_generator
    assert_file "app/mcp/prompts/application_mcp_prompt.rb" do |content|
      assert_match(/class ApplicationMCPPrompt < ActionMCP::Prompt/, content)
    end
  end

  test "generator creates application tool file" do
    run_generator
    assert_file "app/mcp/tools/application_mcp_tool.rb" do |content|
      assert_match(/class ApplicationMCPTool < ActionMCP::Tool/, content)
    end
  end

  test "generator creates application resource template file" do
    run_generator
    assert_file "app/mcp/resource_templates/application_mcp_res_template.rb" do |content|
      assert_match(/class ApplicationMCPResTemplate < ActionMCP::ResourceTemplate/, content)
    end
  end

  test "generator creates mcp configuration file" do
    run_generator
    assert_file "config/mcp.yml" do |content|
      assert_match(/shared:/, content)
      assert_match(/authentication:/, content)
      assert_match(/mcp_apps_enabled:/, content)
      assert_match(/profiles:/, content)
      assert_match(/development:/, content)
      assert_match(/test:/, content)
      assert_match(/production:/, content)
    end
  end

  test "generator creates application gateway file" do
    run_generator
    assert_file "app/mcp/application_gateway.rb" do |content|
      assert_match(/class ApplicationGateway < ActionMCP::Gateway/, content)
    end
  end

  test "generated gateway admits anonymous callers in test and asks for an API key in production" do
    run_generator
    sandbox = Module.new
    sandbox.module_eval(File.read(File.join(destination_root, "app/mcp/application_gateway.rb")))
    gateway_class = sandbox::ApplicationGateway
    config = YAML.safe_load_file(File.join(destination_root, "config/mcp.yml"))
    request = ActionDispatch::Request.new(Rack::MockRequest.env_for("/"))

    with_authentication(config["shared"].merge(config["test"])["authentication"]) do
      gateway = gateway_class.new(request).call
      assert_equal "anonymous", gateway.user.id
    end

    with_authentication(config["shared"].merge(config["production"])["authentication"]) do
      error = assert_raises(ActionMCP::UnauthorizedError) { gateway_class.new(request).call }
      assert_equal "Missing API key", error.message
    end

    # An older generated mcp.yml listed none everywhere; staging still gets no anonymous access
    Rails.stub(:env, ActiveSupport::EnvironmentInquirer.new("staging")) do
      with_authentication([ "none" ]) do
        assert_raises(ActionMCP::UnauthorizedError) { gateway_class.new(request).call }
      end
    end
  end

  test "generator creates mcp/config.ru rackup file" do
    run_generator
    assert_file "mcp/config.ru" do |content|
      assert_match(/run ActionMCP\.server/, content)
      assert_match(/Do NOT mount ActionMCP::Engine/, content)
      assert_match(/eager_load!/, content)
    end
  end

  test "generator creates bin/mcp binstub" do
    run_generator
    assert_file "bin/mcp" do |content|
      assert_match(%r{mcp/config\.ru}, content)
      assert_match(/falcon/, content)
      # Subcommand-aware: dev loop delegates to the Runner.
      assert_match(/ARGV\.first == "dev"/, content)
      assert_match(/ActionMCP::Dev::Runner/, content)
    end
  end

  test "generator creates all expected directories" do
    run_generator
    assert_directory "app/mcp"
    assert_directory "app/mcp/prompts"
    assert_directory "app/mcp/tools"
    assert_directory "app/mcp/resource_templates"
    assert_directory "config"
  end

  test "generator shows installation instructions" do
    output = run_generator
    assert_match(/ActionMCP has been installed successfully!/, output)
    assert_match(/Files created:/, output)
    assert_match(/Configuration:/, output)
    assert_match(/Next steps:/, output)
  end

  test "generator shows do not mount warning" do
    output = run_generator
    assert_match(/Do NOT mount ActionMCP::Engine in your routes\.rb/, output)
  end

  private

  def with_authentication(methods)
    original = ActionMCP.configuration.authentication_methods
    ActionMCP.configuration.authentication_methods = methods
    yield
  ensure
    ActionMCP.configuration.authentication_methods = original
  end
end
