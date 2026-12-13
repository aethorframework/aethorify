# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Api
      module JsonApi
        # Includes the Aethorify::JsonApi concern in ApplicationController without overwriting it. An app
        # that still has its own `JsonApi` concern (`app/controllers/concerns/json_api.rb`) keeps including
        # it; once that copy is gone, `include JsonApi` becomes `include Aethorify::JsonApi`.
        class ApplicationControllerPatch
          CLASS_LINE = /^class ApplicationController\b[^\n]*\n/
          INCLUDE = "  include Aethorify::JsonApi\n"
          INCLUDED = /^\s*include (?:Aethorify::)?JsonApi\b/
          LEGACY_INCLUDE = /^(\s*)include JsonApi\b/

          class << self
            # The app uses the gem's concern: an `include JsonApi` left from a removed copy points at it.
            #
            # @param body [String]
            # @return [String]
            def apply(body)
              include_once(body.sub(LEGACY_INCLUDE, '\1include Aethorify::JsonApi'))
            end

            # The app has its own JsonApi concern (`app/controllers/concerns/json_api.rb`): keep including it.
            #
            # @param body [String]
            # @return [String]
            def keep_own_concern(body)
              include_once(body)
            end

            private

            def include_once(body)
              return body if body.match?(INCLUDED)

              body.sub(CLASS_LINE) { |line| "#{line}#{INCLUDE}" }
            end
          end

          # The patch for an app that has its own JsonApi concern: ApplicationControllerPatch.keep_own_concern.
          module OwnConcern
            class << self
              # @param body [String]
              # @return [String]
              def apply(body)
                ApplicationControllerPatch.keep_own_concern(body)
              end
            end
          end
        end
      end
    end
  end
end
