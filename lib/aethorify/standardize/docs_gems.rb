# frozen_string_literal: true

require_relative "contract"
require_relative "gemfile_insert"

module Aethorify
  module Standardize
    # Inserts missing RSwag gems into a Gemfile without bumping pins.
    class DocsGems
      class << self
        # @param body [String]
        # @return [String]
        def apply(body)
          missing_default = missing_from(body, Contract.docs_gems(:default))
          missing_dev_test = missing_from(body, Contract.docs_gems(:development_test))
          return body if missing_default.empty? && missing_dev_test.empty?

          result = GemfileInsert.into_default(body, missing_default)
          GemfileInsert.into_group(result, %i[development test], missing_dev_test)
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
