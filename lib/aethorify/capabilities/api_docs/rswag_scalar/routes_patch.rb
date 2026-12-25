# frozen_string_literal: true

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagScalar
        # Inserts into config/routes.rb, without overwriting, the mount of rswag-api at /api-docs and the API
        # reference page: aethor-docs-engine, mounted last, at the root, or at /docs when the app has its own root.
        # The root an earlier aethorify gave its own page (`root "docs#index"`) gives way to the engine. An app whose
        # earlier page `init` keeps gets PageRoutesPatch instead.
        class RoutesPatch
          API_MOUNT = '  mount Rswag::Api::Engine => "/api-docs"'
          ENGINE_MOUNT = %(  mount AethorDocs::Engine => "%<at>s")
          DRAW = /^(Rails\.application\.routes\.draw do[ \t]*\n)/
          PAGE_ROOT = /^[ \t]*root[ \t(]+["']docs#index["'][ \t)]*\n/
          PRODUCT_ROOT = /\A\s*root\b(?!.*docs#index)/

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              return body unless body.match?(DRAW)

              insert(without_page_root(body), [api_line(body), engine_line(body)].compact)
            end

            # @param body [String]
            # @return [Boolean] whether the app has a root of its own (not the one of an earlier aethorify's page)
            def root_occupied?(body)
              body.each_line.any? { |line| line.match?(PRODUCT_ROOT) }
            end

            # @param body [String]
            # @return [String, nil] the mount of rswag-api, unless the routes have one
            def api_line(body)
              API_MOUNT unless body.match?(/^\s*mount\s+Rswag::Api::Engine\b/)
            end

            # @param body [String]
            # @return [Boolean] whether the routes have a root, whoever's it is
            def rooted?(body)
              body.each_line.any? { |line| line.match?(/\A\s*root\b/) }
            end

            # @param body [String]
            # @param lines [Array<String>]
            # @return [String] the body with the lines before the `end` of the routes, or at the end of the file
            def insert(body, lines)
              lines.empty? ? body : before_end(body, "#{lines.join("\n")}\n")
            end

            private

            def before_end(body, block)
              rows = body.lines
              index = rows.rindex { |line| line.match?(/^end\s*$/) }
              index ? (rows[0...index] + [block] + rows[index..]).join : "#{body.sub(/\n*\z/, "\n")}#{block}"
            end

            def engine_line(body)
              format(ENGINE_MOUNT, at: root_occupied?(body) ? "/docs" : "/") unless engine_mounted?(body)
            end

            def without_page_root(body)
              engine_mounted?(body) ? body : body.gsub(PAGE_ROOT, "")
            end

            def engine_mounted?(body)
              body.match?(/^\s*mount\s+AethorDocs::Engine\b/)
            end
          end
        end
      end
    end
  end
end
