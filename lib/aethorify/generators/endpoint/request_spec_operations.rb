# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The rswag operations of a request spec, as Ruby source: one per action.
      class RequestSpecOperations
        # @param names [Hash] `:class_name`, `:tag` (plural class name), `:singular`, `:plural` (humanized) and
        #   `:type` (JSON:API type)
        # @param factory [String] the factory, as Ruby source (`:order`)
        # @param valid_attributes [String] Ruby source of attributes that create a valid record
        def initialize(names, factory, valid_attributes)
          @names = names
          @factory = factory
          @valid_attributes = valid_attributes
        end

        # The operation of +action+, indented to sit in a `path` block.
        def source(action)
          send(:"#{action}_operation").gsub(/^(?=.)/, "    ")
        end

        # The `parameter` line of the `path` of a member.
        def id_parameter
          %(parameter name: :id, in: :path, type: :string, description: "#{@names.fetch(:class_name)} id")
        end

        private

        def tag
          @names.fetch(:tag)
        end

        def type
          @names.fetch(:type)
        end

        def singular
          @names.fetch(:singular)
        end

        # A camel-case id unique in the API, which SDK generators turn into a method name:
        # `showOrder`, `showAdminOrder` for `Admin::Order`.
        def operation_id(verb)
          "#{verb}#{@names.fetch(:class_name).delete(":")}"
        end

        # `listOrders`, `listAdminOrders` for `Admin::Order`.
        def list_operation_id
          "list#{tag.delete(":")}"
        end

        def index_operation
          <<~RUBY
            get("List #{@names.fetch(:plural)}") do
              tags "#{tag}"
              operationId "#{list_operation_id}"
              produces media_type

              response(200, "OK") do
                schema collection_schema

                before do
                  create_list(#{@factory}, 2)
                end

                run_test! { |response| expect(JSON.parse(response.body).fetch("data").size).to eq(2) }
              end
            end
          RUBY
        end

        def create_operation
          <<~RUBY
            post("Create #{singular}") do
              tags "#{tag}"
              operationId "#{operation_id("create")}"
              consumes media_type
              produces media_type
              parameter name: :payload, in: :body, schema: body_schema

              response(201, "Created") do
                schema document_schema

                let(:payload) { { data: { type: "#{type}", attributes: #{@valid_attributes} } } }

                run_test!
              end

              response(422, "Unprocessable content") do
                schema errors_schema

                let(:payload) { { data: { type: "#{type}" } } }

                run_test!
              end
            end
          RUBY
        end

        def show_operation
          <<~RUBY
            get("Show #{singular}") do
              tags "#{tag}"
              operationId "#{operation_id("show")}"
              produces media_type

              response(200, "OK") do
                schema document_schema

                let(:id) { create(#{@factory}).id }

                run_test!
              end

              response(404, "Not found") do
                schema errors_schema

                let(:id) { 0 }

                run_test!
              end
            end
          RUBY
        end

        def update_operation
          <<~RUBY
            patch("Update #{singular}") do
              tags "#{tag}"
              operationId "#{operation_id("update")}"
              consumes media_type
              produces media_type
              parameter name: :payload, in: :body, schema: body_schema

              response(200, "OK") do
                schema document_schema

                let(:id) { create(#{@factory}).id }
                let(:payload) { { data: { type: "#{type}", attributes: #{@valid_attributes} } } }

                run_test!
              end

              response(422, "Unprocessable content") do
                schema errors_schema

                let(:id) { create(#{@factory}).id }
                let(:payload) { { data: { attributes: {} } } }

                run_test!
              end

              response(404, "Not found") do
                schema errors_schema

                let(:id) { 0 }
                let(:payload) { { data: { type: "#{type}", attributes: #{@valid_attributes} } } }

                run_test!
              end
            end
          RUBY
        end

        def destroy_operation
          <<~RUBY
            delete("Delete #{singular}") do
              tags "#{tag}"
              operationId "#{operation_id("delete")}"

              response(204, "No content") do
                let(:id) { create(#{@factory}).id }

                run_test!
              end

              response(404, "Not found") do
                schema errors_schema

                let(:id) { 0 }

                run_test!
              end
            end
          RUBY
        end
      end
    end
  end
end
