# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # The version of the API an endpoint belongs to. It is the first segment of the path (`/v1/orders`), the
      # namespace of the controller (`V1::OrdersController`) and the OpenAPI document that describes it
      # (`v1/swagger.yaml`). Only a major version, `v1`, `v2`...: a compatible change does not get a new one.
      module ApiVersion
        # The version a new endpoint gets, and the one `swagger_helper.rb` documents first.
        DEFAULT = "v1"
        FORMAT = /\Av[1-9]\d*\z/
        # The OpenAPI document rswag uses for a spec that names none.
        DEFAULT_DOCUMENT = "#{DEFAULT}/swagger.yaml".freeze

        module_function

        # @param version [String]
        # @return [String, nil] why it is not a version, or nil when it is one
        def problem(version)
          return if version.to_s.match?(FORMAT)

          "unknown API version #{version.inspect}: use v1, v2... (a major version, as in /v1/orders)"
        end

        # @param version [String]
        # @return [String] the OpenAPI document of the version, e.g. `v2/swagger.yaml`
        def document(version)
          "#{version}/swagger.yaml"
        end

        # @param version [String]
        # @return [String, nil] the rswag metadata of a request spec of that version, as Ruby source, or nil
        #   when its document is the first one
        def metadata(version)
          name = document(version)
          %(openapi_spec: "#{name}") unless name == DEFAULT_DOCUMENT
        end
      end
    end
  end
end
