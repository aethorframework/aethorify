# frozen_string_literal: true

require_relative "actions"
require_relative "request_spec_operations"
require_relative "request_spec_schemas"
require_relative "request_spec_text"

module Aethorify
  module Generators
    module Endpoint
      # Writes the rswag request spec of a resource, one operation per action. Given the source of a spec
      # that already exists, it adds only what is missing: the schemas the new operations use, the
      # `path` block (when absent) and the operations. What is already there is never changed.
      #
      # Used by `aethor:endpoint`, so `aethorify g endpoint patch orders/:id` documents the new action
      # in the spec that `aethorify g resource Order` wrote.
      class RequestSpecWriter
        COLLECTION = %w[index create].freeze
        MEMBER = %w[show update destroy].freeze
        VERBS = {
          "index" => "get",
          "create" => "post",
          "show" => "get",
          "update" => "patch",
          "destroy" => "delete",
        }.freeze

        # @param route [String] the path of the collection, e.g. `/orders`
        # @param schemas [RequestSpecSchemas] the schemas the spec declares
        # @param operations [RequestSpecOperations] the operations the spec documents
        # @param document [String, nil] the rswag metadata that sends the spec to another OpenAPI document
        #   than the first one, as Ruby source (`openapi_spec: "v2/swagger.yaml"`)
        def initialize(route:, schemas:, operations:, document: nil)
          @route = route
          @schemas = schemas
          @operations = operations
          @document = document
        end

        # @param source [String, nil] the spec as it is, or nil when it does not exist
        # @param actions [Array<String>] the actions to document
        # @return [String] the spec with those actions documented
        def call(source, actions)
          chosen = Actions::ALL & actions
          text = add_schemas(RequestSpecText.new([source, skeleton].find(&:itself)), chosen)
          text = add_operations(text, @route, chosen & COLLECTION)
          text = add_operations(text, "#{@route}/{id}", chosen & MEMBER)
          text.to_s.gsub(/\n{3,}/, "\n\n")
        end

        private

        def skeleton
          "# frozen_string_literal: true\n\nrequire \"swagger_helper\"\n\n" \
            "RSpec.describe \"#{@route}\"#{metadata} do\nend\n"
        end

        def metadata
          @document ? ", #{@document}" : ""
        end

        def add_schemas(text, chosen)
          missing = @schemas.needed(chosen).reject { |name| text.declares?(name) }
          return text if missing.empty?

          text.add_schemas("#{missing.map { |name| @schemas.source(name) }.join}\n")
        end

        def add_operations(text, path, actions)
          return text if actions.empty?

          sources = actions.to_h { |action| [VERBS.fetch(action), @operations.source(action)] }
          text.add_operations(path, sources, path_source(path, sources.values))
        end

        def path_source(path, operations)
          parameter = path == @route ? "" : "    #{@operations.id_parameter}\n\n"
          "  path \"#{path}\" do\n#{parameter}#{operations.join("\n")}  end\n"
        end
      end
    end
  end
end
