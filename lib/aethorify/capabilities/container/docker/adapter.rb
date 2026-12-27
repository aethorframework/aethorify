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
          MANIFEST = Manifest.load(__dir__)
        end
      end
    end
  end
end
