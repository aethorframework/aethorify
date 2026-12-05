# frozen_string_literal: true

require_relative "outcome_helpers"

module Aethorify
  module Standardize
    # Applies a managed directory operation for one Step.
    class DirectoryApply
      include OutcomeHelpers

      # @param step [Step]
      # @param context [ApplyContext]
      def initialize(step, context)
        @step = step
        @context = context
      end

      # @return [PathOutcome]
      def call
        return skipped if destination.existing_kind == :directory

        commit_directory
      end

      private

      attr_reader :step, :context

      def commit_directory
        context.persist { destination.ensure_directory }
        changed
      end

      def destination
        step.destination
      end

      def relative_path
        step.relative_path
      end
    end
  end
end
