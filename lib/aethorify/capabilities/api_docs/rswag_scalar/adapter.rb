# frozen_string_literal: true

require_relative "../../adapter"
require_relative "page_routes_patch"
require_relative "routes_patch"
require_relative "rubocop_patch"
require_relative "test_hosts_patch"

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagScalar
        # The api_docs capability with rswag and aethor-docs-engine: the OpenAPI document the request specs
        # generate (swagger/v1/swagger.yaml), and the engine's page, mounted at the root of the app, that renders it
        # with Scalar.
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          # The named schemas (spec/openapi/) and the rswag request spec that documents the actions.
          ENDPOINT_PARTS = %i[openapi_schemas request_spec].freeze
          ROUTES = "config/routes.rb"
          PATCHES = {
            ".rubocop.yml" => RubocopPatch,
            "config/environments/test.rb" => TestHostsPatch,
          }.freeze

          # @return [Symbol, nil]
          def ready_error
            super || (:missing_routes unless app.file?(ROUTES))
          end

          # @param report [Apply::Report]
          # @return [Array<String>]
          def warnings(report)
            return super unless RoutesPatch.root_occupied?(app.read(ROUTES)) && !page_kept?

            super + ["The app has its own root route, so the API reference is mounted at /docs"]
          end

          # @return [Hash{String => #apply}] the patches, with the routes of the engine, or of the earlier page
          #   `init` keeps
          def patches
            PATCHES.merge(ROUTES => page_kept? ? PageRoutesPatch : RoutesPatch)
          end

          private

          # Whether `init` keeps the page an earlier aethorify wrote, since the app changed it (SupersededGroup).
          def page_kept?
            manifest.superseded_holds(AppFiles.new(file_context)).any?
          end
        end
      end
    end
  end
end
