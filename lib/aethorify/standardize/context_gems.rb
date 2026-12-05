# frozen_string_literal: true

require_relative "contract"
require_relative "gemfile_insert"

module Aethorify
  module Standardize
    # Inserts missing context runtime gems (`dry-operation`) into the Gemfile default section.
    class ContextGems
      class << self
        # @param body [String]
        # @return [String]
        def apply(body)
          missing = missing_from(body, Contract.context_gems(:default))
          return body if missing.empty?

          GemfileInsert.into_default(body, missing)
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
