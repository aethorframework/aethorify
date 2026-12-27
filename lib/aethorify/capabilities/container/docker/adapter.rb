# frozen_string_literal: true

require_relative "../../adapter"

module Aethorify
  module Capabilities
    module Container
      module Docker
        # The container capability with Docker: the development image (Dockerfile.dev) and its entrypoint
        # (bin/entrypoint.dev), and the helpers that run the app and its specs in it. The production
        # Dockerfile is the one Rails generates; the ruby capability pins its Ruby version.
        class Adapter < Capabilities::Adapter
          # The start script of earlier versions, which `init` keeps while a Dockerfile.dev the app changed
          # still starts it (Apply::LegacyCopies).
          EARLIER_SCRIPT = "bin/docker-entrypoint.dev"
          IMAGE = "Dockerfile.dev"
          MANIFEST = Manifest.load(__dir__)

          # @return [Array<String>] also, on every run, the earlier start script `init` keeps and how to let it go
          def standing_warnings
            return super unless keeps_earlier_script?

            super + [
              "Kept #{EARLIER_SCRIPT}: #{IMAGE} still starts it. Point its ENTRYPOINT at " \
              "/rails/bin/entrypoint.dev and run init again to remove it",
            ]
          end

          private

          def keeps_earlier_script?
            app.file?(EARLIER_SCRIPT) && app.read_or_empty(IMAGE).include?(File.basename(EARLIER_SCRIPT))
          end
        end
      end
    end
  end
end
