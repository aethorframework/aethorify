# frozen_string_literal: true

require_relative "directory_apply"
require_relative "file_apply"
require_relative "outcome_helpers"
require_relative "path_outcome"
require_relative "symlink_apply"
require_relative "template_history"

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

      # A `skip_existing` file the app has is left alone, unless it is an earlier version of the
      # template as `init` wrote it: the app never changed it, so it gets the current one.
      #
      # @param context [ApplyContext]
      # @return [Boolean]
      def skip_existing?(context)
        kind = destination.existing_kind
        return false unless operation.force_policy == :skip_existing && kind != :missing

        body = File.read(File.join(context.root, relative_path)) if kind == :file
        !TemplateHistory.earlier?(operation.source, body, vars: context.vars)
      end

      # @param context [ApplyContext]
      # @return [PathOutcome]
      def apply(context)
        return PathOutcome.skipped(relative_path) if skip_existing?(context)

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
