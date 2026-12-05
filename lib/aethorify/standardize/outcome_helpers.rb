# frozen_string_literal: true

require_relative "path_outcome"

module Aethorify
  module Standardize
    # Shared PathOutcome constructors for a bound Step.
    module OutcomeHelpers
      private

      def skipped
        PathOutcome.skipped(relative_path)
      end

      def changed
        PathOutcome.changed(relative_path)
      end

      def failed(reason)
        PathOutcome.blocked(relative_path, :failed, reason)
      end

      def unsafe
        PathOutcome.blocked(relative_path, :unsafe, :nonempty_directory)
      end
    end
  end
end
