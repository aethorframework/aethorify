# frozen_string_literal: true

module Aethorify
  module Capabilities
    module ApiDocs
      module RswagRapidoc
        # Appends DocsController UnusedPrivateMethod excludes to an app .reek.yml.
        class ReekPatch
          DETECTOR = /^  UnusedPrivateMethod:\n(?:    .*\n)*/
          ENTRIES = %w[
            DocsController#authenticate_staging_docs
            DocsController#authenticate_staging_docs?
            DocsController#reject_hidden_docs
          ].freeze
          MARKER = "DocsController#reject_hidden_docs"
          BLOCK = [
            "    # Rails callbacks referenced by symbol — Reek cannot see the use.\n",
            "    exclude:\n",
            *ENTRIES.map { |entry| "      - #{entry}\n" }
          ].join.freeze

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              return body if body.include?(MARKER)
              return body unless body.match?(DETECTOR)

              body.match?(exclude_list) ? append_entries(body) : insert_block(body)
            end

            private

            def exclude_list
              /^  UnusedPrivateMethod:\n(?:    .*\n)*    exclude:\n(?:      - .*\n)*/
            end

            def append_entries(body)
              body.sub(exclude_list) { |match| match + entry_lines }
            end

            def insert_block(body)
              body.sub(DETECTOR, "\\0#{BLOCK}")
            end

            def entry_lines
              ENTRIES.map { |entry| "      - #{entry}\n" }.join
            end
          end
        end
      end
    end
  end
end
