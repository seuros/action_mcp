# frozen_string_literal: true

require "monitor"
require "active_support/core_ext/numeric/time"
require_relative "gateway"
require_relative "custom_methods"

module ActionMCP
  # Configuration class to hold settings for the ActionMCP server.
  class Configuration
    # @!attribute name
    #   @return [String] The name of the MCP Server.
    # @!attribute version
    #   @return [String] The version of the MCP Server.
    # @!attribute logging_enabled
    #   @return [Boolean] Whether logging is enabled.
    # @!attribute list_changed
    #   @return [Boolean] Whether to send a listChanged notification for tools, prompts, and resources.
    # @!attribute resources_subscribe
    #   @return [Boolean] Whether to subscribe to resources.
    # @!attribute logging_level
    #   @return [Symbol] The logging level.
    attr_writer :name, :version
    attr_accessor :logging_enabled,
                  :list_changed,
                  :resources_subscribe,
                  :logging_level,
                  :active_profile,
                  :profiles,
                  :verbose_logging,
                  # --- Authentication Options ---
                  :authentication_methods,
                  # --- Transport Options ---
                  :protocol_version,
                  # --- Gateway Options ---
                  :gateway_class,
                  # --- Session Store Options ---
                  :session_store_type,
                  :client_session_store_type,
                  :server_session_store_type,
                  # --- Thread Pool Options ---
                  :min_threads,
                  :max_threads,
                  :max_queue,
                  :connects_to,
                  # --- Tasks Options (MCP 2025-11-25) ---
                  :tasks_enabled,
                  :tasks_list_enabled,
                  :tasks_cancel_enabled,
                  :tasks_result_poll_interval,
                  # --- Stateless results cache hint (MCP 2026-07-28) ---
                  :cache_ttl_ms,
                  :cache_scope,
                  # How long a stateless requestState stays valid
                  :request_state_ttl,
                  # --- MCP Apps Extension Options ---
                  :mcp_apps_enabled,
                  :mcp_apps_views_path,
                  # --- Allowed identity keys for gateway ---
                  :allowed_identity_keys,
                  # --- JSON-RPC Path ---
                  :base_path,
                  # --- Origin validation (DNS rebinding protection) ---
                  :allowed_origins

    def initialize
      @logging_enabled = false
      @list_changed = true
      @logging_level = :warning
      @resources_subscribe = false
      @verbose_logging = false
      @active_profile = :primary
      @profiles = default_profiles

      # Authentication defaults - empty means all configured identifiers will be tried
      @authentication_methods = []

      @protocol_version = "2025-11-25"

      # Tasks defaults (MCP 2025-11-25)
      @tasks_enabled = false
      @tasks_list_enabled = true
      @tasks_cancel_enabled = true
      @tasks_result_poll_interval = 0.25

      # Stateless lists and reads are stale at once and private unless configured
      @cache_ttl_ms = 0
      @cache_scope = "private"
      @request_state_ttl = 10.minutes

      # MCP Apps extension defaults to explicit opt-in.
      @mcp_apps_enabled = false
      # Directory holding compiled view bundles + manifest.json, relative to
      # Rails.root unless absolute.
      @mcp_apps_views_path = ".action_mcp/views"

      # Pagination - nil means off. Set a number to enable with that page size.
      # Most MCP clients (including Claude Code) don't follow nextCursor yet.
      @pagination_page_size = nil

      # Server instructions - empty by default
      @server_instructions = []

      # Gateway - resolved lazily to account for Zeitwerk autoloading
      @gateway_class_name = nil

      # Session Store
      @session_store_type = Rails.env.production? ? :active_record : :volatile
      @client_session_store_type = nil # defaults to session_store_type
      @server_session_store_type = nil # defaults to session_store_type

      # Whitelist of allowed identity attribute names to prevent method shadowing
      # and unauthorized attribute assignment. Extend this list if you use custom
      # identifier names in your GatewayIdentifier implementations.
      @allowed_identity_keys = %w[user api_key jwt bearer token account session].freeze

      # Path for JSON-RPC endpoint
      @base_path = "/"

      # Browser origins allowed to reach a local server. Remote deployments must
      # explicitly add their trusted origin hosts.
      @allowed_origins = %w[localhost 127.0.0.1 ::1].freeze

      @custom_methods = CustomMethods.new

      @mcp_components_monitor = Monitor.new
    end

    # Vendor JSON-RPC methods registered with #register_method.
    # @return [ActionMCP::CustomMethods]
    attr_reader :custom_methods

    # Serves a vendor JSON-RPC method ("vendor/method") next to the MCP core methods.
    # The handler is called with (params, session) and its return value is the result.
    def register_method(name, callable = nil, &block)
      custom_methods.register(name, callable, &block)
    end

    def name
      @name || Rails.application.name
    end

    def version
      @version || (has_rails_version ? Rails.application.version.to_s : "0.0.1")
    end

    # Server information (name and version only)
    def server_info
      {
        name: name,
        version: version
      }
    end

    # Instructions for LLMs about the server's purpose (joined as string for MCP payload)
    def instructions
      return nil if server_instructions.nil? || server_instructions.empty?

      server_instructions.join("\n")
    end

    # Custom getter/setter to ensure array elements are strings
    def server_instructions
      @server_instructions
    end

    def server_instructions=(value)
      @server_instructions = parse_instructions(value)
    end

    def allowed_identity_keys=(value)
      @allowed_identity_keys = Array(value).map(&:to_s).freeze
    end

    # Pagination page size. nil = pagination disabled, positive integer = enabled.
    attr_reader :pagination_page_size

    def pagination_page_size=(value)
      if value.nil?
        @pagination_page_size = nil
      else
        size = value.to_i
        raise ArgumentError, "pagination_page_size must be a positive integer, got: #{value.inspect}" unless size > 0
        @pagination_page_size = size
      end
    end

    def tasks_result_poll_interval=(value)
      @tasks_result_poll_interval = normalize_positive_duration(value, "tasks_result_poll_interval")
    end

    def gateway_class
      # Resolve gateway class lazily to account for Zeitwerk autoloading
      # This allows ApplicationGateway to be loaded from app/mcp even if the
      # configuration is initialized before Zeitwerk runs
      if instance_variable_defined?(:@gateway_class)
        @gateway_class
      elsif @gateway_class_name
        @gateway_class_name.constantize
      elsif defined?(::ApplicationGateway)
        ::ApplicationGateway
      else
        nil
      end
    end

    # Get active profile (considering thread-local override)
    def active_profile
      ActionMCP.thread_profiles.value || @active_profile
    end

    # Load custom configuration from Rails configuration
    def load_profiles
      # First load defaults from the gem
      @profiles = default_profiles

      # Preserve any settings that were already set via Rails config
      preserved_name = @name

      # Try to load from config/mcp.yml in the Rails app using Rails.config_for
      begin
        app_config = Rails.application.config_for(:mcp)

        raise "Invalid MCP config file" unless app_config.is_a?(Hash)

        # Extract authentication configuration if present
        # Handle both symbol and string keys
        authentication = app_config[:authentication] || app_config["authentication"]
        @authentication_methods = Array(authentication) if authentication

        # Extract other top-level configuration settings
        extract_top_level_settings(app_config)

        # Extract profiles configuration - merge with defaults instead of replacing
        # Rails.config_for returns OrderedOptions which uses symbol keys
        if app_config[:profiles] || app_config["profiles"]
          # Get profiles with either symbol or string key
          app_profiles = app_config[:profiles] || app_config["profiles"]

          # Convert to regular hash and deep symbolize keys
          if app_profiles.is_a?(ActiveSupport::OrderedOptions)
            app_profiles = app_profiles.to_h.deep_symbolize_keys
          elsif app_profiles.respond_to?(:deep_symbolize_keys)
            app_profiles = app_profiles.deep_symbolize_keys
          end

          Rails.logger.debug "[Configuration] Merging profiles: #{app_profiles.inspect}" if @verbose_logging
          @profiles = @profiles.deep_merge(app_profiles)
        end
      rescue StandardError => e
        # If the config file doesn't exist in the Rails app, just use the defaults
        Rails.logger.warn "[Configuration] Failed to load MCP config: #{e.class} - #{e.message}"
        # No MCP config found in Rails app, using defaults from gem
      end

      # Apply the active profile
      Rails.logger.info "[ActionMCP] Loaded profiles: #{@profiles.keys.join(', ')}" if @verbose_logging
      Rails.logger.info "[ActionMCP] Using profile: #{@active_profile}" if @verbose_logging
      use_profile(@active_profile)

      # Restore preserved settings
      @name = preserved_name if preserved_name

      self
    end

    # Switch to a specific profile
    def use_profile(profile_name)
      profile_name = profile_name.to_sym
      unless @profiles.key?(profile_name)
        Rails.logger.warn "Profile '#{profile_name}' not found, using primary"
        profile_name = :primary
      end

      @active_profile = profile_name
      apply_profile_options

      self
    end

    # Filter tools based on active profile
    def filtered_tools
      filter_by_profile(ToolsRegistry, :tools) { |name| name.to_s.underscore }
    end

    # Filter prompts based on active profile
    def filtered_prompts
      filter_by_profile(PromptsRegistry, :prompts)
    end

    # Filter resources based on active profile
    def filtered_resources
      filter_by_profile(ResourceTemplatesRegistry, :resources)
    end

    # Returns capabilities based on active profile
    def capabilities
      capabilities = {}
      profile = @profiles[active_profile]

      # Check profile configuration instead of registry contents
      # If profile includes tools (either "all" or specific tools), advertise tools capability
      capabilities[:tools] = { listChanged: @list_changed } if profile && profile[:tools]&.any?

      # If profile includes prompts, advertise prompts capability
      capabilities[:prompts] = { listChanged: @list_changed } if profile && profile[:prompts]&.any?

      capabilities[:logging] = {} if @logging_enabled
      capabilities[:completions] = {}

      # If profile includes resources, advertise resources capability
      if profile && profile[:resources]&.any?
        capabilities[:resources] = { subscribe: @resources_subscribe, listChanged: @list_changed }
      end


      # Tasks capability (MCP 2025-11-25)
      if @tasks_enabled
        tasks_cap = {
          requests: {
            tools: { call: {} }
          }
        }
        tasks_cap[:list] = {} if @tasks_list_enabled
        tasks_cap[:cancel] = {} if @tasks_cancel_enabled
        capabilities[:tasks] = tasks_cap
      end

      if @mcp_apps_enabled
        capabilities[:extensions] ||= {}
        capabilities[:extensions][Apps::EXTENSION_KEY] = Apps.extension_settings
      end

      capabilities
    end

    # Get effective client session store type (falls back to global session_store_type)
    def client_session_store_type
      @client_session_store_type || @session_store_type
    end

    # Get effective server session store type (falls back to global session_store_type)
    def server_session_store_type
      @server_session_store_type || @session_store_type
    end

    def apply_profile_options
      profile = @profiles[active_profile]
      return unless profile && profile[:options]

      options = profile[:options]
      @list_changed = options[:list_changed] unless options[:list_changed].nil?
      @logging_enabled = options[:logging_enabled] unless options[:logging_enabled].nil?
      @logging_level = options[:logging_level] unless options[:logging_level].nil?
      @resources_subscribe = options[:resources_subscribe] unless options[:resources_subscribe].nil?

      @mcp_apps_enabled = boolean_config_value(options[:mcp_apps_enabled]) unless options[:mcp_apps_enabled].nil?
    end

    def eager_load_if_needed
      ensure_mcp_components_loaded if mcp_components_load_needed?
    end

    # Loading app/mcp or the views inside initialize! drags ActiveModel and every
    # model the tools reference into boot.
    def prepare_mcp_components
      if defer_mcp_components_load?
        # Decided at boot: the profile active at the first registry read may be narrower
        @deferred_mcp_dir = mcp_components_load_needed?
        @mcp_components_state = (:deferred if @deferred_mcp_dir || mcp_apps_enabled)
      else
        @mcp_components_state = nil
        load_mcp_components
      end
    end

    def mcp_components_deferred?
      @mcp_components_state == :deferred
    end

    # Reentrant Monitor: the load registers (and may read) through the registries on this thread.
    def load_deferred_mcp_components
      return unless @mcp_components_state

      @mcp_components_monitor.synchronize do
        next unless @mcp_components_state == :deferred

        @mcp_components_state = :loading
        begin
          load_mcp_components(mcp_dir: @deferred_mcp_dir)
          @mcp_components_state = nil
        ensure
          @mcp_components_state = :deferred if @mcp_components_state == :loading
        end
      end
    end

    private

    # Views register after app/mcp so rebuilt manifests replace stale templates on dev reloads.
    def load_mcp_components(mcp_dir: mcp_components_load_needed?)
      ensure_mcp_components_loaded if mcp_dir
      Apps::ViewManifest.load! if mcp_apps_enabled
    end

    def defer_mcp_components_load?
      !Rails.configuration.eager_load && !Rails.application.initialized?
    end

    def mcp_components_load_needed?
      profile = @profiles[active_profile]
      return false unless profile

      profile[:tools]&.include?("all") ||
        profile[:prompts]&.include?("all") ||
        profile[:resources]&.include?("all")
    end

    def default_profiles
      {
        primary: {
          tools: [ "all" ],
          prompts: [ "all" ],
          resources: [ "all" ],
          options: {
            list_changed: false,
            logging_enabled: false,
            logging_level: :warning,
            resources_subscribe: false
          }
        },
        minimal: {
          tools: [],
          prompts: [],
          resources: [],
          options: {
            list_changed: false,
            logging_enabled: false,
            logging_level: :warn,
            resources_subscribe: false
          }
        }
      }
    end

    def extract_top_level_settings(app_config)
      # Create a wrapper that handles both symbol and string keys
      config = HashWithIndifferentAccess.new(app_config)

      # Extract thread pool settings
      @min_threads = config["min_threads"] if config["min_threads"]

      @max_threads = config["max_threads"] if config["max_threads"]

      @max_queue = config["max_queue"] if config["max_queue"]

      # Extract connects_to setting
      @connects_to = config["connects_to"] if config["connects_to"]

      # Extract verbose logging setting
      @verbose_logging = config["verbose_logging"] if app_config.key?("verbose_logging")

      # Extract gateway class configuration
      @gateway_class_name = config["gateway_class"] if config["gateway_class"]

      # Extract active profile setting
      @active_profile = config["profile"].to_sym if config["profile"]

      # Extract session store configuration
      @session_store_type = config["session_store_type"].to_sym if config["session_store_type"]

      # Extract client and server session store types
      if config["client_session_store_type"]
        @client_session_store_type = config["client_session_store_type"].to_sym
      end

      if config["server_session_store_type"]
        @server_session_store_type = config["server_session_store_type"].to_sym
      end

      # Extract server instructions
      if config["server_instructions"]
        @server_instructions = parse_instructions(config["server_instructions"])
      end

      # Extract pagination page size (nil = off, positive integer = on)
      if config.key?("pagination_page_size")
        self.pagination_page_size = config["pagination_page_size"]
      end

      if config.key?("tasks_result_poll_interval")
        self.tasks_result_poll_interval = config["tasks_result_poll_interval"]
      end

      @cache_ttl_ms = Integer(config["cache_ttl_ms"]) if config.key?("cache_ttl_ms")
      @cache_scope = config["cache_scope"].to_s if config.key?("cache_scope")

      @mcp_apps_enabled = boolean_config_value(config["mcp_apps_enabled"]) if config.key?("mcp_apps_enabled")
      @mcp_apps_views_path = config["mcp_apps_views_path"].to_s if config.key?("mcp_apps_views_path")

      # Extract allowed origins for DNS rebinding protection
      if config["allowed_origins"]
        @allowed_origins = Array(config["allowed_origins"])
      end
    end

    # Non-abstract entries of +registry+ listed under +key+ in the active profile.
    # The block normalizes names on both sides before comparing.
    def filter_by_profile(registry, key, &normalize)
      return registry.non_abstract if should_include_all?(key)

      normalize ||= :itself.to_proc
      names = (@profiles[active_profile][key] || []).map(&normalize)
      registry.non_abstract.select { |item| names.include?(normalize.call(item.name)) }
    end

    def should_include_all?(type)
      return false unless @profiles[active_profile]

      items = @profiles[active_profile][type]
      # Return true ONLY if items contains "all"
      items&.include?("all")
    end

    def has_rails_version
      gem "rails_app_version"
      require "rails_app_version/railtie"
      true
    rescue LoadError
      false
    end

    def parse_instructions(instructions)
      Array(instructions).map(&:to_s)
    end

    def normalize_positive_duration(value, setting_name)
      duration = value.respond_to?(:to_f) ? value.to_f : value.to_s.to_f
      raise ArgumentError, "#{setting_name} must be positive, got: #{value.inspect}" unless duration.positive?

      duration
    end

    def boolean_config_value(value)
      case value
      when true, false
        value
      when String
        !%w[false 0 no off].include?(value.strip.downcase)
      else
        !!value
      end
    end

    def ensure_mcp_components_loaded
      # Only load if we haven't loaded yet - but in development, always reload
      return if @mcp_components_loaded && !Rails.env.development?

      mcp_path = Rails.root.join("app/mcp")
      Rails.autoloaders.main.eager_load_dir(mcp_path) if mcp_path.exist?
      @mcp_components_loaded = true unless Rails.env.development?
    end
  end

  class << self
    attr_accessor :logger

    # Thread-local storage for active profiles
    def thread_profiles
      @thread_profiles ||= Concurrent::ThreadLocalVar.new(nil)
    end

    # Returns the configuration instance.
    def configuration
      @configuration ||= Configuration.new
    end

    # Configures the ActionMCP module.
    def configure
      yield(configuration)
    end

    def with_profile(profile_name)
      previous_profile = thread_profiles.value
      thread_profiles.value = profile_name

      # Apply the profile options when switching profiles
      configuration&.apply_profile_options

      yield if block_given?
    ensure
      thread_profiles.value = previous_profile if block_given?

      # Reapply the previous profile's options when switching back
      configuration.apply_profile_options if block_given? && configuration
    end
  end
end
