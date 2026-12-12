# frozen_string_literal: true

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagRapidoc
        # Inserts RSwag API mount and RapiDoc root into config/routes.rb without overwrite.
        # Prefers the Rails scaffold root-comment section for readable placement.
        class RoutesPatch
          API_MOUNT = '  mount Rswag::Api::Engine => "/api-docs"'
          DOCS_ROOT = '  root "docs#index"'
          DRAW = /^(Rails\.application\.routes\.draw do[ \t]*\n)/
          PRODUCT_ROOT = /\A\s*root\b(?!.*docs#index)/
          ROOT_COMMENT = /^([ \t]*# Defines the root path route[^\n]*\n)(?:[ \t]*#\s*root\b[^\n]*\n)?/

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              block = insertion_block(body)
              return body unless block
              return body unless body.match?(DRAW)

              place(body, block)
            end

            # @param body [String]
            # @return [Boolean]
            def root_occupied?(body)
              body.each_line.any? { |line| line.match?(PRODUCT_ROOT) }
            end

            private

            def insertion_block(body)
              lines = pending_insertions(body)
              return if lines.empty?

              "#{lines.join("\n")}\n"
            end

            def place(body, block)
              return body.sub(ROOT_COMMENT, "\\1#{block}") if body.match?(ROOT_COMMENT)

              insert_before_draw_end(body, block)
            end

            def pending_insertions(body)
              lines = []
              lines << API_MOUNT unless api_mounted?(body)
              lines << DOCS_ROOT unless rooted?(body)
              lines
            end

            def api_mounted?(body)
              body.match?(/^\s*mount\s+Rswag::Api::Engine\b/)
            end

            def rooted?(body)
              body.each_line.any? { |line| line.match?(/\A\s*root\b/) }
            end

            def insert_before_draw_end(body, block)
              lines = body.lines
              index = lines.rindex { |line| line.match?(/^end\s*$/) }
              return "#{body.sub(/\n*\z/, "\n")}#{block}" unless index

              (lines[0...index] + [block] + lines[index..]).join
            end
          end
        end
      end
    end
  end
end
