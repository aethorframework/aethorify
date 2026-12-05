# frozen_string_literal: true

require_relative "apply_context"
require_relative "destination"
require_relative "operation"
require_relative "report"
require_relative "step"

module Aethorify
  module Standardize
    # Applies an allowlist of managed path operations onto one app checkout.
    class Applicator
      class << self
        # @param context [ApplyContext]
        # @param operations [Array<Operation>]
        # @return [Report]
        def apply(context, operations)
          new(context).apply(operations)
        end
      end

      # @param context [ApplyContext]
      def initialize(context)
        @context = context
      end

      # @param operations [Array<Operation>]
      # @return [Report]
      def apply(operations)
        Report.new(outcomes: Array(operations).map { |operation| perform(operation) })
      end

      private

      attr_reader :context

      def perform(operation)
        destination = Destination.parse(context.root, operation.relative_path)
        return destination.failure_outcome unless destination.valid?

        Step.new(operation:, destination:).apply(context)
      end
    end
  end
end
