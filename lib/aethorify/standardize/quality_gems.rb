# frozen_string_literal: true

require_relative "contract"
require_relative "gemfile_insert"

module Aethorify
  module Standardize
    # Inserts missing Lefthook quality gems into a Gemfile without bumping pins.
    class QualityGems
      class << self
        # @param body [String]
        # @return [String]
        def apply(body)
          missing_dev = missing_from(body, Contract.gems(:development))
          missing_test = missing_from(body, Contract.gems(:test))
          return body if missing_dev.empty? && missing_test.empty?

          result = GemfileInsert.into_group(body, :development, missing_dev)
          GemfileInsert.into_group(result, :test, missing_test)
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
