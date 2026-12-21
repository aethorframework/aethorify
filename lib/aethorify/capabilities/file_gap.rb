# frozen_string_literal: true

module Aethorify
  module Capabilities
    # A file `init` keeps because the app changed it, which lacks names the adapter's other files use
    # (`needs:` in adapter.yml): a spec/swagger_helper.rb without `OpenapiComponents`, often the one an
    # installer wrote (`rails g rswag:specs:install`) and the app edited. `init` says so on every run, since
    # nothing else fails until a generated spec or page does.
    Gap = Data.define(:path, :missing) do
      # @return [Hash] the file for a tool that reads `init --dry-run --json`: its path, and what it lacks
      def to_h
        { path:, missing: }
      end

      # @return [String] what `init` tells the operator
      def message
        "init kept #{path} because the app changed it, but it lacks #{missing.join(", ")}, which the files " \
          "init writes use. To take the current template, delete it and run aethorify init again, or copy " \
          "that part of the template into it by hand."
      end
    end
  end
end
