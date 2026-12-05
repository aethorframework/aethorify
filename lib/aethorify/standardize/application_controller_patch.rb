# frozen_string_literal: true

module Aethorify
  module Standardize
    # Includes the `JsonApi` concern in ApplicationController without overwriting it.
    class ApplicationControllerPatch
      INCLUDED = /^\s*include JsonApi\b/
      CLASS_LINE = /^class ApplicationController\b[^\n]*\n/
      INCLUDE = "  include JsonApi\n"

      class << self
        # @param body [String]
        # @return [String]
        def apply(body)
          return body if body.match?(INCLUDED)

          body.sub(CLASS_LINE) { |line| "#{line}#{INCLUDE}" }
        end
      end
    end
  end
end
