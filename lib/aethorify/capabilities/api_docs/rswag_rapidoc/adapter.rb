# frozen_string_literal: true

require_relative "../../adapter"
require_relative "reek_patch"
require_relative "routes_patch"
require_relative "rubocop_patch"
require_relative "test_hosts_patch"

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagRapidoc
        # The api_docs capability with rswag and RapiDoc: the OpenAPI document the request specs
        # generate (swagger/v1/swagger.yaml), and the page at the root of the app that renders it.
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          # The named schemas (spec/openapi/) and the rswag request spec that documents the actions.
          ENDPOINT_PARTS = %i[openapi_schemas request_spec].freeze
          ROUTES = "config/routes.rb"
          PATCHES = {
            ".reek.yml" => ReekPatch,
            ".rubocop.yml" => RubocopPatch,
            "config/environments/test.rb" => TestHostsPatch,
            ROUTES => RoutesPatch,
          }.freeze

          # @return [Symbol, nil]
          def ready_error
            super || (:missing_routes unless app.file?(ROUTES))
          end

          # @param _report [Apply::Report]
          # @return [Array<String>]
          def warnings(_report)
            return [] unless RoutesPatch.root_occupied?(app.read(ROUTES))

            ["Root route is occupied; docs mount may need manual routes edit"]
          end

          private

          def patches
            PATCHES
          end
        end
      end
    end
  end
end
