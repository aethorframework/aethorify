# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # Where `aethor:endpoint` writes the files of a resource, relative to the app. What depends on the API
      # version is the controller, the request spec and the route; the blueprint, contracts and operations
      # are shared by every version.
      Layout = Data.define(:class_path, :file_name, :plural_file_name, :api_version) do
        def blueprint
          File.join("app/blueprints", class_path, "#{file_name}_blueprint.rb")
        end

        def contract(action)
          File.join("app/contracts", class_path, "#{action}_#{file_name}_contract.rb")
        end

        def operation(action)
          File.join("app/operations", class_path, plural_file_name, "#{action}.rb")
        end

        def operation_spec(action)
          File.join("spec/operations", class_path, plural_file_name, "#{action}_spec.rb")
        end

        def openapi_schemas
          File.join("spec/openapi", class_path, "#{plural_file_name}.rb")
        end

        def request_spec
          File.join("spec/requests", api_version, class_path, "#{plural_file_name}_spec.rb")
        end

        def factory
          File.join("spec/factories", class_path, "#{plural_file_name}.rb")
        end

        def model
          File.join("app/models", class_path, "#{file_name}.rb")
        end

        def controller
          File.join("app/controllers", api_version, class_path, "#{plural_file_name}_controller.rb")
        end

        # The path of the collection in the API: `/v1/orders`, `/v1/admin/orders`.
        def route_path
          File.join("", api_version, *class_path, plural_file_name)
        end

        # The `namespace` blocks of config/routes.rb the resource goes in, outermost first.
        def namespaces
          [api_version, *class_path]
        end
      end
    end
  end
end
