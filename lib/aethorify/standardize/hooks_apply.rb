# frozen_string_literal: true

require_relative "applicator"
require_relative "body_apply"
require_relative "contract"
require_relative "hooks_reek_exclude_patch"
require_relative "path_outcome"
require_relative "quality_gems"
require_relative "report"

module Aethorify
  module Standardize
    # File + Gemfile mutations for the `hooks` domain of `aethorify init`.
    class HooksApply
      REEK = ".reek.yml"

      def initialize(context)
        @context = context
      end

      # @return [Boolean]
      def gemfile?
        File.file?(gemfile_path)
      end

      # @return [Report]
      def report
        files = Applicator.apply(@context, Contract.operations_for(:hooks))
        Report.new(outcomes: files.outcomes + [gemfile_outcome, reek_outcome])
      end

      # @return [void]
      def chmod_helpers
        @context.persist { Contract.executables.each { |relative| chmod_one(relative) } }
      end

      private

      def gemfile_path
        File.join(@context.root, Contract.gemfile)
      end

      def gemfile_outcome
        rewritten = QualityGems.apply(File.read(gemfile_path))
        BodyApply.call(@context, Contract.gemfile, rewritten)
      end

      def reek_outcome
        full = File.join(@context.root, REEK)
        return PathOutcome.skipped(REEK) unless File.file?(full)

        BodyApply.call(@context, REEK, HooksReekExcludePatch.apply(File.read(full)))
      end

      def chmod_one(relative)
        path = File.join(@context.root, relative)
        File.chmod(0o755, path) if File.file?(path)
      end
    end
  end
end
