# frozen_string_literal: true

require_relative "../../adapter"
require_relative "application_controller_patch"
require_relative "autoload_lib_patch"

module Aethorify
  module Capabilities
    module Api
      module JsonApi
        # The api capability with JSON:API: the app's blueprint and contract bases, and the
        # ApplicationController that includes the gem's concern (Aethorify::JsonApi).
        class Adapter < Capabilities::Adapter
          MANIFEST = Manifest.load(__dir__)
          # The blueprint, the contracts, the JSON:API controller and its routes.
          ENDPOINT_PARTS = %i[blueprint contracts controller routes].freeze
          APPLICATION_CONTROLLER = "app/controllers/application_controller.rb"
          # The concern an older aethorify wrote into the app: when the app changed it, it stays and
          # ApplicationController keeps including it.
          OWN_CONCERN = "app/controllers/concerns/json_api.rb"
          PATCHES = { "config/application.rb" => AutoloadLibPatch }.freeze

          private

          def patches
            PATCHES
          end

          def extra_outcomes
            [application_controller_outcome]
          end

          # In a dry run the legacy concern is still on disk, so the include it would get is not shown.
          def application_controller_outcome
            return Apply::PathOutcome.skipped(APPLICATION_CONTROLLER) unless app.file?(APPLICATION_CONTROLLER)

            app.write(APPLICATION_CONTROLLER, patched)
          end

          def patched
            body = app.read(APPLICATION_CONTROLLER)
            if app.file?(OWN_CONCERN)
              ApplicationControllerPatch.keep_own_concern(body)
            else
              ApplicationControllerPatch.apply(body)
            end
          end
        end
      end
    end
  end
end
