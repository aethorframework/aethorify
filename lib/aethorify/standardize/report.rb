# frozen_string_literal: true

module Aethorify
  module Standardize
    # Aggregate outcomes for a standardize apply (or dry-run).
    Report = Data.define(:outcomes) do
      # @param outcomes [Array<PathOutcome>]

      # @return [Boolean]
      def success?
        outcomes.none? { |outcome| %i[failed unsafe].include?(outcome.status) }
      end

      # @return [Boolean]
      def unsafe?
        outcomes.any? { |outcome| outcome.status == :unsafe }
      end

      # @return [Boolean]
      def failed?
        outcomes.any? { |outcome| outcome.status == :failed }
      end

      # @return [String] the first failed or unsafe outcome, as `status path: reason`
      def blocked_message
        outcomes.filter_map(&:failure_message).first
      end

      # @return [Array<PathOutcome>]
      def changed
        outcomes.select { |outcome| outcome.status == :changed }
      end
    end
  end
end
