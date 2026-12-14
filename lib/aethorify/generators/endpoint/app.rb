# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The files of the app the generator runs in, which decide what it writes.
      class App
        BASE_OPERATION = "app/operations/application_operation.rb"
        OPENAPI_COMPONENTS = "spec/support/openapi_components.rb"
        ROUTES = "config/routes.rb"
        SWAGGER_HELPER = "spec/swagger_helper.rb"

        def initialize(root)
          @root = root
        end

        def exist?(path)
          File.exist?(File.join(@root, path))
        end

        def write(path, text)
          File.write(File.join(@root, path), text)
        end

        # The text of the file, or nil when there is none.
        def read(path)
          File.read(File.join(@root, path)) if exist?(path)
        end

        # Whether the app has the named schemas: the module, and a swagger_helper.rb that loads them.
        def components?
          exist?(OPENAPI_COMPONENTS) && read(SWAGGER_HELPER).to_s.include?("OpenapiComponents")
        end

        # Whether swagger_helper.rb declares the OpenAPI document +name+ (`v2/swagger.yaml`).
        def documents?(name)
          read(SWAGGER_HELPER).to_s.include?(%("#{name}"))
        end

        def inline_notice
          "#{SWAGGER_HELPER} does not load #{OPENAPI_COMPONENTS}: schemas stay in the request spec"
        end
      end
    end
  end
end
