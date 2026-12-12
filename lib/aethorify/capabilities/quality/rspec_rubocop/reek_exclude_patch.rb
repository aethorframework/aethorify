# frozen_string_literal: true

module Aethorify
  module Capabilities
    module Quality
      module RspecRubocop
        # Ensures noise paths are excluded from app `.reek.yml`.
        #
        # `ruby/setup-ruby` with `bundler-cache: true` installs into `vendor/bundle/`.
        # Without that exclude, `reek .` in CI walks the gem tree (tens of thousands of warnings, multi-hour runs).
        # Prefer `vendor/bundle/` over `vendor/` so `vendor/` code of the app stays scannable.
        # Also exclude common generated dirs, and `lib/generators/`, where `init` installs the Aethor generators.
        class ReekExcludePatch
          PATHS = %w[
            db/
            vendor/bundle/
            tmp/
            log/
            coverage/
            node_modules/
            lib/generators/
          ].freeze
          SECTION = /^exclude_paths:\n(?:  - .*\n)*/

          class << self
            # @param body [String]
            # @return [String]
            def apply(body)
              missing = PATHS.reject { |path| listed?(body, path) }
              return body if missing.empty?

              merge_missing(body, missing)
            end

            private

            def merge_missing(body, missing)
              return append_section(body, PATHS) unless body.match?(SECTION)

              body.sub(SECTION) { |match| "#{match.chomp}\n#{entry_lines(missing)}" }
            end

            def listed?(body, path)
              body.match?(/^  - #{Regexp.escape(path.chomp('/'))}\/?\s*$/)
            end

            def append_section(body, paths)
              suffix = body.end_with?("\n") ? "" : "\n"
              "#{body}#{suffix}exclude_paths:\n#{entry_lines(paths)}"
            end

            def entry_lines(paths)
              paths.map { |path| "  - #{path}\n" }.join
            end
          end
        end
      end
    end
  end
end
