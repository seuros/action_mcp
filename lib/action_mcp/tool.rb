# frozen_string_literal: true

require "action_mcp/types/float_array_type"
require "action_mcp/types/hash_type"
require "action_mcp/schema_helpers"
require "action_mcp/schema_validator"

module ActionMCP
  # Base class for defining tools.
  #
  # Provides a DSL for specifying metadata, properties, and nested collection schemas.
  # Tools are registered automatically in the ToolsRegistry unless marked as abstract.
  class Tool < Capability
    include ActionMCP::Callbacks
    include ActionMCP::CurrentHelpers
    extend ActionMCP::SchemaHelpers

    # JSON Schema keywords the collection DSL places on the array itself;
    # the rest describe each item.
    COLLECTION_ARRAY_KEYWORDS = %i[minItems maxItems uniqueItems].freeze

    # JSON Schema types a property may declare; arrays go through collection.
    PROPERTY_TYPES = %w[string number integer boolean object null].freeze

    # --------------------------------------------------------------------------
    # Class Attributes for Tool Metadata and Schema
    # --------------------------------------------------------------------------
    # @!attribute _schema_properties
    #   @return [Hash] The schema properties of the tool.
    # @!attribute _required_properties
    #   @return [Array<String>] The required properties of the tool.
    class_attribute :_schema_properties, instance_accessor: false, default: {}
    class_attribute :_required_properties, instance_accessor: false, default: []
    class_attribute :_annotations, instance_accessor: false, default: {}
    class_attribute :_output_schema, instance_accessor: false, default: nil
    class_attribute :_requires_consent, instance_accessor: false, default: false
    class_attribute :_asks_for_input, instance_accessor: false, default: false
    class_attribute :_output_schema_builder, instance_accessor: false, default: nil
    class_attribute :_additional_properties, instance_accessor: false, default: false
    class_attribute :_cached_schema_property_keys, instance_accessor: false, default: nil
    class_attribute :_input_schemer, instance_accessor: false, default: nil
    class_attribute :_dynamic_schema, instance_accessor: false, default: nil
    class_attribute :_output_schemer, instance_accessor: false, default: nil
    class_attribute :_property_aliases, instance_accessor: false, default: {}
    class_attribute :_task_support, instance_accessor: false, default: :forbidden

    validate :input_arguments_match_schema

    # --------------------------------------------------------------------------
    # Tool Name and Description DSL
    # --------------------------------------------------------------------------
    # Sets or retrieves the tool's name.
    #
    # @param name [String, nil] Optional. The name to set for the tool.
    # @return [String] The current tool name.
    def self.tool_name(name = nil)
      name ? assign_capability_name(name) : capability_name
    end

    class << self
      alias default_tool_name default_capability_name

      def type
        :tool
      end

      def registry
        ActionMCP::ToolsRegistry
      end

      # Hook called when a class inherits from Tool
      def inherited(subclass)
        super
        # Run the ActiveSupport load hook when a tool is defined
        subclass.class_eval do
          ActiveSupport.run_load_hooks(:action_mcp_tool, subclass)
        end
      end

      def annotate(key, value)
        self._annotations = _annotations.merge(key.to_s => value)
      end

      # Convenience methods for common annotations
      def title(value = nil)
        if value
          annotate(:title, value)
        else
          _annotations["title"]
        end
      end

      def destructive(enabled = true)
        annotate(:destructiveHint, enabled)
      end

      def read_only(enabled = true)
        annotate(:readOnlyHint, enabled)
      end

      def idempotent(enabled = true)
        annotate(:idempotentHint, enabled)
      end

      def open_world(enabled = true)
        annotate(:openWorldHint, enabled)
      end

      # Return annotations for the tool
      def annotations_for_protocol(_protocol_version = nil)
        # Always include annotations now that we only support 2025+
        _annotations
      end

      # Class method to call the tool with arguments
      def call(arguments = {})
        from_wire(arguments).call
      end

      # Builds a tool from decoded MCP arguments. The untouched input is kept
      # for JSON Schema validation before ActiveModel coercion.
      def from_wire(arguments)
        new(arguments).tap do |tool|
          tool.instance_variable_set(:@_wire_arguments, arguments)
        end
      end

      # Helper methods for checking annotations
      def read_only?
        _annotations["readOnlyHint"] == true
      end

      def idempotent?
        _annotations["idempotentHint"] == true
      end

      def destructive?
        _annotations["destructiveHint"] == true
      end

      def open_world?
        _annotations["openWorldHint"] == true
      end


      # Schema DSL for output structure
      # @param block [Proc] Block containing output schema definition
      # @return [Hash] The generated JSON Schema
      def output_schema(&block)
        return _output_schema unless block_given?

        builder = OutputSchemaBuilder.new
        builder.instance_eval(&block)
        schema = builder.to_json_schema
        schemer = SchemaValidator.compile(schema, context: "output schema for #{tool_name}")

        self._output_schema_builder = builder
        self._output_schema = schema
        self._output_schemer = schemer

        _output_schema
      end


      # Declares the UI resource this tool renders. Merges a `ui:` entry into
      # `_meta` so the tool listing advertises the dashboard.
      #
      # @param resource_uri [String] a `ui://` URI
      # @param visibility [Array<Symbol, String>, nil] subset of `[:model, :app]`
      def renders_ui(resource_uri, visibility: nil)
        unless resource_uri.is_a?(String) && Apps::URI_SCHEME.match?(resource_uri)
          raise ArgumentError, "renders_ui requires a ui:// URI, got: #{resource_uri.inspect}"
        end

        normalized_visibility =
          if visibility
            normalized = Array(visibility).map(&:to_s)
            invalid = normalized - Apps::VISIBILITY_VALUES
            if invalid.any?
              raise ArgumentError,
                    "renders_ui visibility must be #{Apps::VISIBILITY_VALUES.join('/')}, got: #{visibility.inspect}"
            end
            normalized
          end

        ui_meta = { resourceUri: resource_uri, visibility: normalized_visibility }.compact
        self._meta = _meta.deep_merge(ui: ui_meta)
      end

      # The `ui://` URI this tool renders, resolved through the view manifest.
      def ui_resource_uri
        ui_meta = _meta[:ui] || _meta["ui"]
        uri = ui_meta[:resourceUri] || ui_meta["resourceUri"] if ui_meta.is_a?(Hash)
        uri && Apps::ViewManifest.resolve_resource_uri(uri)
      end

      # Marks this tool as requiring consent before execution
      def requires_consent!
        self._requires_consent = true
      end

      # Returns whether this tool requires consent
      def requires_consent?
        _requires_consent
      end

      # Declares that this tool may call request_input!, so an edge serving it can turn away
      # a client that cannot answer before the tool runs
      def asks_for_input!
        self._asks_for_input = true
      end

      # Whether this tool may ask the client for input; consent is asked as input on stateless calls
      def asks_for_input?
        _asks_for_input || requires_consent?
      end

      # --------------------------------------------------------------------------
      # Task Support DSL (MCP 2025-11-25)
      # --------------------------------------------------------------------------
      # Sets or retrieves the task support mode for this tool
      # @param mode [Symbol, nil] :required, :optional, or :forbidden (default)
      # @return [Symbol] The current task support mode
      def task_support(mode = nil)
        if mode
          unless %i[required optional forbidden].include?(mode)
            raise ArgumentError, "task_support must be :required, :optional, or :forbidden"
          end

          self._task_support = mode
        else
          _task_support
        end
      end

      # Convenience methods for task support
      def task_required!
        self._task_support = :required
      end

      def task_optional!
        self._task_support = :optional
      end

      def task_forbidden!
        self._task_support = :forbidden
      end

      # Returns the execution metadata including task support
      def execution_metadata
        {
          taskSupport: _task_support.to_s
        }
      end

      # Sets or retrieves the additionalProperties setting for the input schema
      # @param enabled [Boolean, Hash] true to allow any additional properties,
      #   false to disallow them, or a Hash for typed additional properties
      def additional_properties(enabled = nil)
        if enabled.nil?
          _additional_properties
        else
          unless enabled == true || enabled == false || enabled.is_a?(Hash)
            raise ArgumentError, "additional_properties must be true, false, or a JSON Schema hash"
          end

          self._additional_properties = enabled
          invalidate_schema_cache
        end
      end

      # Returns whether this tool accepts additional properties
      def accepts_additional_properties?
        !_additional_properties.nil? && _additional_properties != false
      end

      # Returns cached string keys for schema properties to avoid repeated conversions
      def schema_property_keys
        return _cached_schema_property_keys if _cached_schema_property_keys

        self._cached_schema_property_keys = (_schema_properties.keys + _property_aliases.keys).map(&:to_s)
        _cached_schema_property_keys
      end

      # @param session [ActionMCP::Session, nil] Session handed to keyword procs.
      def input_schema(session: nil)
        properties = SchemaContext.new(session, tool_name).resolve(_schema_properties)
        _property_aliases.each do |alias_name, property_name|
          properties[alias_name] = properties.fetch(property_name).deep_dup
        end

        schema = {
          "$schema" => SchemaValidator::DEFAULT_DIALECT,
          type: "object",
          properties: properties
        }

        required = []
        alias_constraints = []
        _required_properties.each do |property_name|
          aliases = _property_aliases.select { |_alias_name, target| target == property_name }.keys
          if aliases.empty?
            required << property_name
          else
            alternatives = [ property_name, *aliases ].map { |name| { required: [ name ] } }
            alias_constraints << { anyOf: alternatives }
          end
        end

        schema[:required] = required if required.any?
        schema[:allOf] = alias_constraints if alias_constraints.any?
        add_additional_properties_to_schema(schema, _additional_properties)
        schema
      end

      # Compiled validator for the input schema. Cached per class, except when a
      # keyword is a proc: those resolve on every build, so the validator does too.
      def input_schemer(session: nil)
        return compile_input_schemer(input_schema(session: session)) if dynamic_schema?

        self._input_schemer ||= compile_input_schemer(input_schema)
      end

      # Whether any schema keyword is a proc resolved at build time.
      def dynamic_schema?
        self._dynamic_schema = SchemaContext.dynamic?(_schema_properties) if _dynamic_schema.nil?
        _dynamic_schema
      end

      def output_schemer
        return unless _output_schema

        self._output_schemer ||= SchemaValidator.compile(_output_schema, context: "output schema for #{tool_name}")
      end

      # Creates an alternate input name for an existing property.
      #
      # @example
      #   property :thread_id, type: "string", required: true
      #   alias_property :root_id, :thread_id
      #
      # Both `root_id` and `thread_id` are accepted when initializing the tool,
      # and both readers resolve to the same ActiveModel attribute.
      def alias_property(alias_name, property_name)
        alias_key = alias_name.to_s
        property_key = canonical_property_name(property_name)

        unless _schema_properties.key?(property_key)
          raise ArgumentError, "Cannot alias unknown property '#{property_name}'"
        end

        if alias_key == property_key
          raise ArgumentError, "Cannot alias property '#{property_key}' to itself"
        end

        if _schema_properties.key?(alias_key)
          raise ArgumentError, "Cannot alias '#{alias_key}' because it is already defined as a property"
        end

        existing_alias = _property_aliases[alias_key]
        if existing_alias && existing_alias != property_key
          raise ArgumentError, "Alias '#{alias_key}' already points to property '#{existing_alias}'"
        end

        self._property_aliases = _property_aliases.merge(alias_key => property_key)
        alias_attribute alias_key, property_key
        invalidate_schema_cache
      end

      def canonical_property_name(name)
        _property_aliases[name.to_s] || name.to_s
      end

      private

      # Invalidate cached schema property keys
      def invalidate_schema_cache
        self._cached_schema_property_keys = nil
        self._input_schemer = nil
        self._dynamic_schema = nil
      end

      def compile_input_schemer(schema)
        SchemaValidator.compile(schema, context: "input schema for #{tool_name}")
      end

      # DSL keywords arrive in Ruby style (max_items) and leave as JSON Schema (maxItems).
      def schema_keywords(opts)
        opts.transform_keys { |key| key.to_s.camelize(:lower).to_sym }
      end

      # One recognized type, or a non-empty union of distinct ones.
      def validate_property_type!(prop_name, type, allowed = PROPERTY_TYPES)
        types = Array(type).map(&:to_s)
        invalid = types - allowed
        return if types.any? && types.uniq.size == types.size && invalid.empty?

        found = invalid.first || type
        raise ArgumentError, "Invalid JSON Schema type #{found.inspect} for '#{prop_name}' in #{name}. " \
                             "Use one of #{allowed.join(', ')}, or a union of distinct ones; " \
                             "for arrays use `collection :#{prop_name}, type: \"string\"` with the item type."
      end
    end

    # --------------------------------------------------------------------------
    # Property DSL (Direct Declaration)
    # --------------------------------------------------------------------------
    # Defines a property for the tool.
    #
    # This method builds a JSON Schema definition for the property, registers it
    # in the tool's schema, and creates an ActiveModel attribute for it.
    #
    # @param prop_name [Symbol, String] The property name.
    # @param type [String] The JSON Schema type (default: "string").
    # @param description [String, nil] Optional description for the property.
    # @param required [Boolean] Whether the property is required (default: false).
    # @param default [Object, nil] The default value for the property.
    # @param opts [Hash] Additional JSON Schema keywords, in snake_case
    #   (min_length, multiple_of) or their JSON Schema spelling. A keyword given
    #   as a proc runs each time the schema is built (tools/list and argument
    #   validation) through ActionMCP::SchemaContext, which exposes session and
    #   current_user.
    # @return [void]
    #
    # @example
    #   property :tool, type: "string", enum: -> { current_user.allowed_tools }
    def self.property(prop_name, type: "string", description: nil, required: false, default: nil, **opts)
      validate_property_type!(prop_name, type)

      if _property_aliases.key?(prop_name.to_s)
        raise ArgumentError, "Cannot define property '#{prop_name}' because it is already defined as an alias"
      end

      invalidate_schema_cache

      # Build the JSON Schema definition.
      prop_definition = { type: type }
      prop_definition[:description] = description if description && !description.empty?
      prop_definition.merge!(schema_keywords(opts)) if opts.any?

      self._schema_properties = _schema_properties.merge(prop_name.to_s => prop_definition)
      new_required = _required_properties.dup
      new_required << prop_name.to_s if required
      self._required_properties = new_required

      # Map the JSON Schema type to an ActiveModel attribute type.
      attribute prop_name, map_json_type_to_active_model_type(type), default: default
    end

    # --------------------------------------------------------------------------
    # Collection DSL
    # --------------------------------------------------------------------------
    # Defines a collection property for the tool.
    #
    # @param prop_name [Symbol, String] The collection property name.
    # @param type [String] The type for collection items.
    # @param description [String, nil] Optional description for the collection.
    # @param required [Boolean] Whether the collection is required (default: false).
    # @param default [Array, nil] The default value for the collection.
    # @param opts [Hash] Additional JSON Schema keywords, in snake_case or their
    #   JSON Schema spelling. Array keywords (min_items, max_items, unique_items)
    #   apply to the array; every other keyword (enum, format, minimum, pattern,
    #   ...) applies to each item. Procs resolve as for #property.
    # @return [void]
    #
    # @example
    #   collection :labels, type: "string", enum: -> { current_user.labels }, min_items: 1, unique_items: true
    def self.collection(prop_name, type:, description: nil, required: false, default: [], **opts)
      raise ArgumentError, "Type is required for a collection" if type.nil?

      validate_property_type!(prop_name, type)

      if _property_aliases.key?(prop_name.to_s)
        raise ArgumentError, "Cannot define collection '#{prop_name}' because it is already defined as an alias"
      end

      invalidate_schema_cache

      opts = schema_keywords(opts)
      array_opts = opts.slice(*COLLECTION_ARRAY_KEYWORDS)
      item_opts = opts.except(*COLLECTION_ARRAY_KEYWORDS)

      collection_definition = { type: "array", items: { type: type, **item_opts } }
      collection_definition[:description] = description if description && !description.empty?
      collection_definition.merge!(array_opts)

      self._schema_properties = _schema_properties.merge(prop_name.to_s => collection_definition)
      new_required = _required_properties.dup
      new_required << prop_name.to_s if required
      self._required_properties = new_required

      # Map the type - for number arrays, use our custom type instance
      mapped_type = if type == "number"
                      Types::FloatArrayType.new
      else
                      map_json_type_to_active_model_type("array_#{type}")
      end

      attribute prop_name, mapped_type, default: default
    end

    # --------------------------------------------------------------------------
    # Tool Definition Serialization
    # --------------------------------------------------------------------------
    # Returns a hash representation of the tool definition including its JSON Schema.
    #
    # @return [Hash] The tool definition.
    def self.to_h(protocol_version: nil, session: nil)
      schema = input_schema(session: session)
      # Compiling surfaces an invalid schema here instead of on the first call.
      dynamic_schema? ? compile_input_schemer(schema) : input_schemer

      result = {
        name: tool_name,
        description: description.presence,
        inputSchema: schema
      }.compact

      # Add output schema if defined
      result[:outputSchema] = _output_schema if _output_schema.present?

      # Add annotations if protocol supports them
      annotations = annotations_for_protocol(protocol_version)
      result[:annotations] = annotations if annotations.any?

      # Add execution metadata (MCP 2025-11-25); stateless tasks live in an extension
      # Only include if not default (forbidden) to minimize payload
      if _task_support && _task_support != :forbidden && !ActionMCP::STATELESS_VERSIONS.include?(protocol_version)
        result[:execution] = execution_metadata
      end

      # Add _meta if present
      if _meta.any?
        resolved_meta = _meta.deep_dup
        if (resource_uri = ui_resource_uri)
          ui_meta = resolved_meta[:ui] || resolved_meta["ui"]
          ui_meta[ui_meta.key?(:resourceUri) ? :resourceUri : "resourceUri"] = resource_uri
        end
        result[:_meta] = resolved_meta
      end

      result
    end

    # --------------------------------------------------------------------------
    # Instance Methods
    # --------------------------------------------------------------------------

    def initialize(attributes = {})
      @_alias_conflicts = []

      defined_attributes = {}
      additional_attributes = {}

      if attributes.is_a?(Hash)
        sources = {}
        attributes.each do |key, value|
          key_string = key.to_s
          property_name = self.class.canonical_property_name(key_string)

          if self.class._schema_properties.key?(property_name)
            if defined_attributes.key?(property_name) && sources[property_name] != key_string &&
                defined_attributes[property_name] != value
              @_alias_conflicts <<
                "conflicting values for '#{property_name}' via '#{sources[property_name]}' and '#{key_string}'"
              next
            end

            defined_attributes[property_name] = value
            sources[property_name] = key_string
          else
            additional_attributes[key] = value
          end
        end
      end

      @_provided_additional_attributes = additional_attributes
      @_additional_params = self.class.accepts_additional_properties? ? additional_attributes : {}
      super(defined_attributes)
    end

    # Returns additional parameters that were passed but not defined in the schema
    def additional_params
      @_additional_params || {}
    end

    # The input request that paused the last #call, or nil when it ran to the end
    attr_reader :pending_input

    # Answers a stateless retry carries back, replayed into request_input! in order
    attr_writer :replayed_inputs

    # Public entry point for executing the tool
    # Returns an array of Content objects collected from render calls
    def call
      @response = ToolResponse.new
      @pending_input = nil
      @_input_index = 0
      performed = false            # ← track execution

      if valid?
        begin
          run_callbacks :perform do
            performed = true       # ← set if we reach the block
            catch(:halt_execution) { perform }
          end
        rescue StandardError => e
          Rails.error.report(e, handled: true, severity: :error)
          # Show generic error message for HTTP requests, detailed for direct calls
          error_message = if execution_context[:request].present?
                             "An unexpected error occurred."
          else
            e.message
          end
          @response.report_tool_error(error_message)
        end
      else
        @response.report_tool_error("Invalid input: #{errors.full_messages.join(', ')}")
      end

      # A paused run has no result yet; the task resumes it once input arrives.
      return @response if @pending_input

      # If callbacks halted execution (`performed` still false) and
      # nothing else marked an error, surface it as a tool execution error.
      if !performed && !@response.error?
        @response.report_tool_error("Tool execution was aborted")
      end

      if performed && !@response.error? && self.class._output_schema && @response.structured_content.nil?
        @response.report_tool_error("Tool declared an output schema but returned no structured content")
      end

      @response
    end

    # Describes the collected response for #inspect.
    def response_summary
      "#{@response.contents.size} content(s), isError: #{@response.is_error}"
    end
    private :response_summary

    # Override render to collect Content objects and support structured content
    def render(structured: nil, **args)
      unless structured.nil?
        validate_structured_content!(structured) if self.class._output_schema

        set_structured_content(structured)
        structured
      else
        # Normal content rendering
        content = super(**args) # Call Renderable's render method
        @response.add(content)  # Add to the response
        content # Return the content for potential use in perform
      end
    end

    # Override render_resource_link to collect ResourceLink objects
    def render_resource_link(**args)
      content = super(**args) # Call Renderable's render_resource_link method
      @response.add(content)  # Add to the response
      content # Return the content for potential use in perform
    end

    protected

    # Abstract method for subclasses to implement their logic
    # Expected to use render to produce Content objects
    def perform
      raise NotImplementedError, "Subclasses must implement the perform method"
    end

    # Ask the client for input through a form-mode elicitation, pausing the task
    # (or, on a stateless request, the request) until it answers. Each resumed run
    # starts perform over and replays earlier answers in call order, so the code
    # before a request_input! call must be deterministic and safe to repeat.
    # An accepted answer whose content does not match requested_schema ends the call as a tool error.
    # @param prompt [String] Message shown to the user
    # @param requested_schema [Hash] Flat JSON Schema for the expected input
    # @param context [Hash] Extra data stored with the pending request
    # @return [ActiveSupport::HashWithIndifferentAccess] The answer: action ("accept", "decline", "cancel") and content
    def request_input!(prompt:, requested_schema:, context: {})
      answers = @_task ? @_task.input_responses : @replayed_inputs
      unless answers
        report_error("request_input! requires a task or a stateless request")
        throw :halt_execution
      end

      answer = answers[@_input_index]
      @_input_index += 1
      return checked_answer(answer, requested_schema) if answer

      @pending_input = { prompt: prompt, requested_schema: requested_schema, context: context }
      throw :halt_execution
    end

    def checked_answer(answer, requested_schema)
      return answer unless answer[:action] == "accept"

      content = answer[:content].to_h.deep_stringify_keys
      return answer if JSONSchemer.schema(requested_schema.deep_stringify_keys).valid?(content)

      report_error("The answer does not match the requested schema")
      throw :halt_execution
    end
    private :checked_answer

    # Report progress for long-running tool operations
    # Only available when tool is running in task-augmented mode
    # @param percent [Integer] Progress percentage (0-100)
    # @param message [String] Optional progress message
    # @param cursor [Integer, String] Optional cursor for iteration state
    # @return [void]
    def report_progress!(percent:, message: nil, cursor: nil)
      return unless @_task # Only available in task-augmented mode

      @_task.update_progress!(percent: percent, message: message)
      @_task.record_step!(:in_progress, cursor: cursor) if cursor
    end

    private

    # Helper method for tools to manually report errors
    # Uses the MCP-compliant tool execution error format
    def report_error(message)
      @response.report_tool_error(message)
    end

    # Helper method to set structured content
    def set_structured_content(content)
      return unless @response

      @response.set_structured_content(content)
    end

    def input_arguments_match_schema
      validation_input = if defined?(@_wire_arguments)
                           @_wire_arguments
      else
                           attributes.compact.merge(@_provided_additional_attributes.deep_stringify_keys)
      end
      schema_errors = SchemaValidator.validate(self.class.input_schemer(session: session), validation_input)
      SchemaValidator.error_messages(schema_errors).each { |message| errors.add(:base, message) }
      @_alias_conflicts.each { |message| errors.add(:base, message) }
    end

    # Validates structured content against the declared output_schema.
    # @param content [Hash] The structured content to validate
    # @raise [StructuredContentValidationError] If content doesn't match schema
    def validate_structured_content!(content)
      schema_errors = SchemaValidator.validate(self.class.output_schemer, content)
      return if schema_errors.empty?

      raise ActionMCP::StructuredContentValidationError,
            "Structured content does not match output_schema: " \
            "#{SchemaValidator.error_messages(schema_errors).join(', ')}"
    end

    # Maps a JSON Schema type to an ActiveModel attribute type.
    #
    # @param type [String] The JSON Schema type.
    # @return [Symbol] The corresponding ActiveModel attribute type.
    def self.map_json_type_to_active_model_type(type)
      case type.to_s
      when "number"        then :float # JSON Schema "number" has no integer subtype
      when "integer"       then :integer
      when "boolean"       then :boolean
      when "object"        then Types::HashType.new
      when "array_number"  then :float_array
      when "array_integer" then :integer_array
      when "array_string"  then :string_array
      else :string
      end
    end

    private_class_method :map_json_type_to_active_model_type
  end
end
