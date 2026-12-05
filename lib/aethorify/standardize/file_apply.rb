# frozen_string_literal: true

require_relative "outcome_helpers"
require_relative "template_body"

module Aethorify
  module Standardize
    # Applies a managed file operation for one Step.
    class FileApply
      include OutcomeHelpers

      # @param step [Step]
      # @param context [ApplyContext]
      def initialize(step, context)
        @step = step
        @context = context
      end

      # @return [PathOutcome]
      def call
        return unsafe if destination.nonempty_directory?

        write_or_skip_body
      end

      private

      attr_reader :step, :context

      def write_or_skip_body
        body = read_body
        return failed(:missing_source) unless body
        return skipped if destination.same_file?(body)

        commit_body(body)
      end

      def commit_body(body)
        context.persist { destination.write_file(body) }
        changed
      end

      def read_body
        TemplateBody.read(
          step.operation.source,
          vars: context.vars,
          templates_root: context.templates_root
        )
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
