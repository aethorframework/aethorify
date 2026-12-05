# frozen_string_literal: true

require_relative "directory_apply"
require_relative "file_apply"
require_relative "outcome_helpers"
require_relative "path_outcome"
require_relative "symlink_apply"

module Aethorify
  module Standardize
    # One operation bound to a resolved destination under the app checkout.
    Step = Data.define(:operation, :destination) do
      HANDLERS = {
        file: FileApply,
        symlink: SymlinkApply,
        directory: DirectoryApply
      }.freeze

      # @return [String]
      def relative_path
        operation.relative_path
      end

      # @return [Boolean]
      def skip_existing?
        operation.force_policy == :skip_existing && destination.existing_kind != :missing
      end

      # @param context [ApplyContext]
      # @return [PathOutcome]
      def apply(context)
        return PathOutcome.skipped(relative_path) if skip_existing?

        HANDLERS.fetch(operation.kind, UnknownApply).new(self, context).call
      end
    end

    # Reports failure when an operation kind is not file, symlink, or directory.
    class UnknownApply
      include OutcomeHelpers

      # @param step [Step]
      # @param _context [ApplyContext]
      def initialize(step, _context)
        @step = step
      end

      # @return [PathOutcome]
      def call
        failed(:unknown_kind)
      end

      private

      def relative_path
        @step.relative_path
      end
    end
  end
end
