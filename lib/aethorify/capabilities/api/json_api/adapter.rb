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

          # ApplicationController is patched too, so the adapter is not present while it lacks the concern.
          # The copy of the concern is removed before the patches run: in a dry run it is still on disk, so
          # the include it would get is not shown.
          #
          # @return [Hash{String => #apply}]
          def patches
            PATCHES.merge(APPLICATION_CONTROLLER => controller_patch)
          end

          private

          def controller_patch
            app.file?(OWN_CONCERN) ? ApplicationControllerPatch::OwnConcern : ApplicationControllerPatch
          end
        end
      end
    end
  end
end
