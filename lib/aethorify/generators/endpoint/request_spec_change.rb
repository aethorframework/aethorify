# frozen_string_literal: true

module Aethorify
  module Generators
    module Endpoint
      # A request spec as it is (+current+, nil when there is none) and as it should be (+updated+).
      RequestSpecChange = Data.define(:path, :current, :updated) do
        def new_file?
          !current
        end

        def file
          [path, updated]
        end

        def report
          [status, path]
        end

        # Writes the updated spec.
        def write_to(app)
          app.write(path, updated)
        end

        def update?
          status == :update
        end

        # :identical when there is nothing to add, else :update.
        def status
          updated == current ? :identical : :update
        end
      end
    end
  end
end
