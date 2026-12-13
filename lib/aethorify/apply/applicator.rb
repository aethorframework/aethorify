# frozen_string_literal: true

require_relative "context"
require_relative "destination"
require_relative "file_entry"
require_relative "report"
require_relative "step"

module Aethorify
  module Apply
    # Applies an allowlist of managed path operations onto one app checkout.
    class Applicator
      class << self
        # @param context [Context]
        # @param operations [Array<Operation>]
        # @return [Report]
        def apply(context, operations)
          new(context).apply(operations)
        end
      end

      # @param context [Context]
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
