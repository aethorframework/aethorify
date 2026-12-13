# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The schemas a request spec declares as local variables, as Ruby source: which ones each action uses,
      # in what order they are written, and what each looks like. With a +components+ prefix, the document,
      # collection and payload schemas refer to the named schemas of `spec/openapi/` instead.
      class RequestSpecSchemas
        # The local variables of the spec that each action uses.
        USED_BY = {
          "index" => %i[media_type collection_schema],
          "show" => %i[media_type document_schema errors_schema],
          "create" => %i[media_type document_schema errors_schema body_schema],
          "update" => %i[media_type document_schema errors_schema body_schema],
          "destroy" => %i[errors_schema],
        }.freeze
        # The schemas each schema needs.
        DEPENDENCIES = {
          document_schema: %i[resource_schema attributes_schema],
          collection_schema: %i[resource_schema attributes_schema],
          resource_schema: %i[attributes_schema],
          body_schema: %i[attributes_schema],
        }.freeze
        # What each action uses when the schemas are inline: those, and the ones they need.
        INLINE_USED_BY = USED_BY.transform_values do |names|
          names | names.flat_map { |name| DEPENDENCIES.fetch(name, []) }
        end.freeze
        # The schemas a request spec refers to by name, and the suffix of their component.
        REFERENCES = {
          document_schema: "Document",
          collection_schema: "Collection",
          body_schema: "Payload",
        }.freeze
        ORDER = %i[
          media_type
          attributes_schema
          resource_schema
          document_schema
          collection_schema
          errors_schema
          body_schema
        ].freeze

        # @param type [String] the JSON:API type of the resource
        # @param properties [Array<String>] one `name: { type: :string }` per attribute
        # @param components [String, nil] prefix of the named schemas (`Order`), or nil to inline them
        def initialize(type, properties, components)
          @type = type
          @properties = properties
          @components = components
          @used_by = components ? USED_BY : INLINE_USED_BY
        end

        # The schemas the +actions+ use, and the ones those need, in the order they are written.
        def needed(actions)
          ORDER & actions.flat_map { |action| @used_by.fetch(action) }
        end

        # The Ruby source that declares the schema +name+, indented to sit in a `describe` block.
        def source(name)
          (reference(name) || send(:"#{name}_source")).gsub(/^(?=.)/, "  ")
        end

        private

        def reference(name)
          suffix = REFERENCES[name] if @components
          %(#{name} = { "$ref" => "#/components/schemas/#{@components}#{suffix}" }\n) if suffix
        end

        def media_type_source
          %(media_type = "application/vnd.api+json"\n)
        end

        def attributes_schema_source
          lines = @properties.map { |line| "    #{line},\n" }.join
          "attributes_schema = {\n  type: :object,\n  properties: {\n#{lines}  },\n}\n"
        end

        def resource_schema_source
          <<~RUBY
            resource_schema = {
              type: :object,
              properties: {
                id: { type: :string },
                type: { type: :string, enum: %w[#{@type}] },
                attributes: attributes_schema,
              },
              required: %w[id type attributes],
            }
          RUBY
        end

        def document_schema_source
          <<~RUBY
            document_schema = {
              type: :object,
              properties: { data: resource_schema },
              required: %w[data],
            }
          RUBY
        end

        def collection_schema_source
          <<~RUBY
            collection_schema = {
              type: :object,
              properties: { data: { type: :array, items: resource_schema } },
              required: %w[data],
            }
          RUBY
        end

        # The JSON:API errors document is shared by every resource: swagger_helper.rb declares it once.
        def errors_schema_source
          %(errors_schema = { "$ref" => "#/components/schemas/JsonApiErrors" }\n)
        end

        def body_schema_source
          <<~RUBY
            body_schema = {
              type: :object,
              properties: {
                data: {
                  type: :object,
                  properties: { type: { type: :string }, attributes: attributes_schema },
                  required: %w[type attributes],
                },
              },
              required: %w[data],
            }
          RUBY
        end
      end
    end
  end
end
