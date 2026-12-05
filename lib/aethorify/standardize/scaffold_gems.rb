# frozen_string_literal: true

require_relative "contract"
require_relative "gemfile_insert"

module Aethorify
  module Standardize
    # Inserts missing RSpec bootstrap gems into development/test without duplicate groups.
    class ScaffoldGems
      class << self
        # @param body [String]
        # @return [String]
        def apply(body)
          missing = missing_from(body, Contract.scaffold_gems(:development_test))
          return body if missing.empty?

          GemfileInsert.into_group(body, %i[development test], missing)
        end

        private

        def missing_from(body, entries)
          entries.reject { |name, _line| declared?(body, name) }
        end

        def declared?(body, name)
          body.match?(/^\s*gem\s+["']#{Regexp.escape(name)}["']/)
        end
      end
    end
  end
end
