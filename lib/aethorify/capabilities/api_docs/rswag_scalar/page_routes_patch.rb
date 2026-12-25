# frozen_string_literal: true

require_relative "routes_patch"

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagScalar
        # The routes of an app whose earlier API reference page `init` keeps, since the app changed it
        # (SupersededGroup): the mount of rswag-api at /api-docs and the page's own root, under the scaffold's root
        # comment when the app has it. No engine.
        class PageRoutesPatch
          PAGE_ROOT = '  root "docs#index"'
          ROOT_COMMENT = /^([ \t]*# Defines the root path route[^\n]*\n)(?:[ \t]*#\s*root\b[^\n]*\n)?/

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              return body unless body.match?(RoutesPatch::DRAW)

              lines = [RoutesPatch.api_line(body), (PAGE_ROOT unless RoutesPatch.rooted?(body))].compact
              return body if lines.empty?

              place(body, lines)
            end

            private

            def place(body, lines)
              return RoutesPatch.insert(body, lines) unless body.match?(ROOT_COMMENT)

              body.sub(ROOT_COMMENT) { "#{Regexp.last_match(1)}#{lines.join("\n")}\n" }
            end
          end
        end
      end
    end
  end
end
