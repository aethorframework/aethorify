# frozen_string_literal: true

require_relative "outcome_helpers"

module Aethorify
  module Standardize
    # Applies a managed symlink operation for one Step.
    class SymlinkApply
      include OutcomeHelpers

      # @param step [Step]
      # @param context [ApplyContext]
      def initialize(step, context)
        @step = step
        @context = context
      end

      # @return [PathOutcome]
      def call
        return failed(:missing_source) if missing_target?
        return unsafe if destination.nonempty_directory?
        return skipped if destination.same_symlink?(target)

        commit_symlink
      end

      private

      attr_reader :step, :context

      def commit_symlink
        context.persist { destination.write_symlink(target) }
        changed
      end

      def missing_target?
        target.empty? || !File.exist?(target)
      end

      def target
        step.operation.source.to_s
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
