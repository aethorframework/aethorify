# frozen_string_literal: true

require_relative "applicator"
require_relative "body_apply"
require_relative "context_gems"
require_relative "contract"
require_relative "report"

module Aethorify
  module Standardize
    # Managed agent-bootstrap files + dry-operation gem for `aethorify init` context domain.
    class ContextApply
      def initialize(context)
        @context = context
      end

      # @return [Symbol, nil]
      def ready_error
        return :missing_gemfile unless File.file?(gemfile_path)

        nil
      end

      # @return [Report]
      def report
        files = Applicator.apply(@context, Contract.operations_for(:context))
        Report.new(outcomes: files.outcomes + [gemfile_outcome])
      end

      private

      def gemfile_path
        File.join(@context.root, Contract.gemfile)
      end

      def gemfile_outcome
        BodyApply.call(@context, Contract.gemfile, ContextGems.apply(File.read(gemfile_path)))
      end
    end
  end
end
