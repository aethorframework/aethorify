# frozen_string_literal: true

require_relative "../../../aethorify/capabilities"
require_relative "../../../aethorify/generators/endpoint/plan"

module Aethor
  module Generators
    # Adds the Aethor layer to a resource: a Blueprinter blueprint, Dry::Validation contracts, an rswag
    # request spec and a controller that renders JSON:API, for the actions you ask for. The controller, the
    # routes and the request spec belong to an API version (`/v1/orders`, `V1::OrdersController`); the
    # blueprint, the contracts and the operations are shared by every version.
    #
    # Rails finds it from the aethorify gem. `aethorify g resource`, `entity` and `endpoint` run it after
    # Rails' own generator; it also runs on its own.
    class EndpointGenerator < Rails::Generators::NamedBase
      # What the generator works out (names, fields, files, routes), in lib/aethorify/generators/endpoint/.
      Endpoint = Aethorify::Generators::Endpoint
      source_root File.expand_path("templates", __dir__)

      argument :attributes, type: :array, default: [], banner: "field:type field:type"

      class_option :actions,
        type: :array,
        default: [],
        desc: "Actions to expose (#{Endpoint::Actions::ALL.join(" ")})"
      class_option :collection, type: :boolean, default: false, desc: "NAME is the plural resource name (orders)"
      class_option :operations,
        type: :boolean,
        default: false,
        aliases: "-o",
        desc: "Write one operation per action in app/operations, and make the controller call them"
      class_option :api_version,
        type: :string,
        default: Endpoint::ApiVersion::DEFAULT,
        desc: "API version of the endpoints: the first segment of their paths (v1, v2...)"
      class_option :replace_controller,
        type: :boolean,
        default: false,
        desc: "Write the controller from scratch, replacing the one Rails generated"

      def initialize(args, *)
        super
        assign_names!(name.singularize) if options[:collection]
      end

      def check_arguments
        problem = plan.problem unless options[:pretend]
        raise Thor::Error, problem if problem
      end

      def warn_without_attributes
        return unless plan.fields.empty?

        say_status(:warn, "no attributes for #{class_name}: pass field:type arguments, or run db:migrate", :yellow)
      end

      def create_blueprint
        return unless part?(:blueprint)

        template("blueprint.rb", plan.layout.blueprint, skip: true)
      end

      def create_contracts
        return unless part?(:contracts)

        plan.contract_files.each do |action, path|
          @contract_action = action
          template("contract.rb", path, skip: true)
        end
      end

      def create_operations
        return unless part?(:operations)

        plan.operation_files.each do |action, operation, spec|
          @operation_action = action
          template("operation.rb", operation, skip: true)
          template("operation_spec.rb", spec, skip: true)
        end
      end

      # Names the schemas of the resource in the OpenAPI document (spec/openapi/<plural>.rb), so SDKs get
      # named types. An app whose swagger_helper.rb does not load OpenapiComponents keeps them inline.
      def create_openapi_schemas
        return unless part?(:openapi_schemas)

        path = plan.openapi_schemas_path
        template("openapi_schemas.rb", path, skip: true) if path
        plan.swagger_helper_notices.each { |status, text| say_status(status, text, :yellow) }
      end

      # Documents the actions in the request spec: a new spec, or the missing operations of the one there is.
      def write_request_spec
        change = part?(:request_spec) && plan.request_spec_change
        return unless change
        return create_file(*change.file) if change.new_file?

        say_status(*change.report)
        change.write_to(plan.app) if change.update? && !options[:pretend]
      end

      def use_factory_associations
        path = plan.layout.factory
        return if options[:pretend] || !plan.app.exist?(path)

        plan.fields.parents.each { |parent| gsub_file(path, parent.nil_pattern, parent.association) }
      end

      def create_controller
        return unless part?(:controller)

        source = plan.controller_source
        create_file(plan.layout.controller, source, force: true) if source
      end

      def add_controller_actions
        return unless part?(:controller)

        addition = plan.controller_addition
        inject_into_file(plan.layout.controller, addition, before: /^end\s*\z/) if addition
      end

      # Routes the actions inside the `namespace` of the API version: a new `resources` line, or the actions
      # the existing one lacks.
      def route_resource
        return unless part?(:routes)

        line, source = plan.route_changes
        route(line, namespace: plan.route_namespaces) if line
        create_file(Endpoint::App::ROUTES, source, force: true) if source
      end

      # Comments the model and the controller when they have none (Rails writes both without one), last,
      # once the controller is written.
      def describe_classes
        return unless part?(:class_comments)

        plan.class_comments.each { |path, body| create_file(path, body, force: true) }
      end

      private

      # What it writes: the parts the adapters the app chose list (`:blueprint` for api/json_api,
      # `:request_spec` for api_docs/rswag_scalar...), from its `.aethorify.yml`.
      def part?(name)
        Aethorify::Capabilities.endpoint_parts(destination_root).include?(name)
      end

      def plan
        @plan ||= begin
          version = options[:api_version]
          names = Endpoint::Names.new(
            class_name: class_name,
            singular_name: singular_name,
            plural_name: plural_name,
            api_version: version,
          )
          Endpoint::Plan.new(
            names: names,
            fields: Endpoint::Fields.build(attributes, names.class_name),
            layout: Endpoint::Layout.new(
              class_path: class_path,
              file_name: file_name,
              plural_file_name: plural_file_name,
              api_version: version,
            ),
            app: Endpoint::App.new(destination_root),
            actions: options[:actions],
            operations: options[:operations],
            replace_controller: options[:replace_controller],
          )
        end
      end
    end
  end
end
