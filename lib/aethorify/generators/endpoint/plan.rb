# frozen_string_literal: true

require_relative "actions"
require_relative "api_version"
require_relative "app"
require_relative "class_comments"
require_relative "controller"
require_relative "fields"
require_relative "model_actions"
require_relative "operation_actions"
require_relative "layout"
require_relative "names"
require_relative "route"
require_relative "request_spec_change"
require_relative "request_spec_operations"
require_relative "request_spec_schemas"
require_relative "request_spec_writer"

module Aethorify
  module Generators
    module Endpoint
      # What `aethor:endpoint` has to do for one resource: its names, attributes, files and the actions asked for.
      # Each answer is nil, or empty, when there is nothing to do.
      Plan = Data.define(:names, :fields, :layout, :app, :actions, :operations, :replace_controller) do
        # @return [String, nil] why the generator cannot run, or nil when it can
        def problem
          Actions.unknown_message(actions) ||
            ApiVersion.problem(layout.api_version) ||
            missing_model ||
            missing_base_operation
        end

        # @return [Array<Array(String, String)>] each action that has a contract, and the path of the contract
        def contract_files
          (actions & Actions::WITH_CONTRACT).map { |action| [action, layout.contract(action)] }
        end

        # @return [Array<Array(String, String, String)>] each action, and the paths of its operation and its spec
        def operation_files
          return [] unless operations

          actions.map { |action| [action, layout.operation(action), layout.operation_spec(action)] }
        end

        # @return [String, nil] the path of the named schemas to write
        def openapi_schemas_path
          layout.openapi_schemas if app.components? && actions.any?
        end

        # @return [String, nil] why the schemas stay in the request spec
        def openapi_notice
          app.inline_notice if !app.components? && actions.any?
        end

        # @return [RequestSpecChange, nil] the request spec with the actions documented
        def request_spec_change
          return if actions.empty?

          path = layout.request_spec
          current = app.read(path)
          RequestSpecChange.new(path, current, request_spec_writer.call(current, actions))
        end

        # @return [String, nil] the controller, when it is to be written from scratch
        def controller_source
          controller.source if actions.any? && (replace_controller || !app.exist?(layout.controller))
        end

        # @return [String, nil] the actions the existing controller lacks
        def controller_addition
          current = app.read(layout.controller)
          controller.addition(current) if actions.any? && current && !replace_controller
        end

        def route
          Route.new(layout.plural_file_name, actions, layout.namespaces)
        end

        # @return [Array<String>] the `namespace` blocks of config/routes.rb the resource goes in: its API
        #   version, then its own namespaces
        def route_namespaces
          layout.namespaces
        end

        # @return [Array(String, String)] the `resources` line to add to config/routes.rb, and routes.rb with
        #   the one it has extended (Route#added, Route#extension); each nil when there is nothing to do. Only
        #   one of them is ever set: a line is added only when the namespace has none to extend.
        def route_changes
          source = routes_source
          [route.added(source), route.extension(source)]
        end

        # @return [Array<Array(Symbol, String)>] what swagger_helper.rb lacks, as a status and a message: the
        #   named schemas (`:inline`) and the document of a version other than the first one (`:warn`)
        def swagger_helper_notices
          [[:inline, openapi_notice], [:warn, api_document_notice]].select(&:last)
        end

        # @return [String, nil] why the request spec cannot document a version other than the first: nil when
        #   swagger_helper.rb derives a document per version from spec/requests/v*/ (App#versioned_documents?)
        def api_document_notice
          version = layout.api_version
          document = ApiVersion.document(version)
          return if actions.empty? || !document_metadata || app.documents?(document)

          "#{App::SWAGGER_HELPER} has no #{document}: add it to config.openapi_specs, or #{version} requests fail"
        end

        # @return [String, nil] the rswag metadata that sends the request spec to the document of its version, as
        #   Ruby source; nil for the first version, and when swagger_helper.rb sends each spec by its folder
        def document_metadata
          ApiVersion.metadata(layout.api_version) unless app.versioned_documents?
        end

        # @return [Array<Array(String, String)>] the model and the controller, when they lack their comment,
        #   with their body commented
        def class_comments
          ClassComments.new(names, layout, app).changes
        end

        def routes_source
          app.read(App::ROUTES).to_s
        end

        private

        def controller
          Controller.new(names, actions, actions_style)
        end

        def actions_style
          operations ? OperationActions.new(names) : ModelActions.new(names)
        end

        def request_spec_writer
          factory = names.factory_name
          RequestSpecWriter.new(
            route: layout.route_path,
            schemas: RequestSpecSchemas.new(
              names.resource_type,
              fields.property_lines,
              (names.schema_prefix if app.components?)
            ),
            operations: RequestSpecOperations.new(names.request_names, factory, fields.valid_attributes(factory)),
            document: document_metadata,
          )
        end

        def missing_model
          return if app.exist?(layout.model)

          name = names.class_name
          "#{name} not found: run `aethorify g entity #{name}` first"
        end

        def missing_base_operation
          return if !operations || app.exist?(App::BASE_OPERATION)

          "#{App::BASE_OPERATION} not found: run `aethorify init`"
        end
      end
    end
  end
end
